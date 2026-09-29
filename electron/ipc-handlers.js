import fs from 'fs';
import fsp from 'fs/promises';
import path from 'path';
import crypto from 'crypto';
import { fileURLToPath } from 'url';
import { app, dialog, ipcMain, Notification } from 'electron';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
import NodeID3 from 'node-id3';
import {
  isWindowMaximized,
  toggleMaximized,
  enterMiniPlayerMode,
  exitMiniPlayerMode,
} from './window-controls.js';

// Lazy-loaded music-metadata (parsed on first scan to keep startup fast)
let mm = null;

const AUDIO_EXTENSIONS = new Set([
  '.mp3', '.wav', '.flac', '.ogg', '.m4a', '.aac', '.wma', '.opus', '.webm',
]);

// ── Simple JSON Settings Store ────────────────────────────────────────
const storeFile = path.join(app.getPath('userData'), 'wavvy-store.json');

function readStore() {
  try {
    return JSON.parse(fs.readFileSync(storeFile, 'utf-8'));
  } catch {
    return {};
  }
}

function writeStore(patch) {
  const current = readStore();
  fs.writeFileSync(storeFile, JSON.stringify({ ...current, ...patch }, null, 2));
}

// ── Folder Scanning with Metadata Parsing ─────────────────────────────
async function scanFolder(folderPath) {
  // Lazy-load music-metadata on first use
  if (!mm) {
    mm = await import('music-metadata');
  }

  let entries;
  try {
    entries = await fsp.readdir(folderPath, { withFileTypes: true });
  } catch (err) {
    console.error('Failed to read directory:', err.message);
    return [];
  }

  const tracks = [];

  for (const entry of entries) {
    if (!entry.isFile()) continue;
    const ext = path.extname(entry.name).toLowerCase();
    if (!AUDIO_EXTENSIONS.has(ext)) continue;

    const filePath = path.join(folderPath, entry.name);

    let stat;
    try {
      stat = await fsp.stat(filePath);
    } catch {
      continue;
    }

    // Defaults
    let title = entry.name.replace(/\.[^/.]+$/, '');
    let artist = 'Unknown Artist';
    let album = '';
    let genre = 'Unknown';
    let year = '';
    let duration = 0;
    let coverArt = null;

    try {
      const metadata = await mm.parseFile(filePath, { duration: true });
      const c = metadata.common || {};

      if (c.title) title = c.title;
      if (c.artist) artist = c.artist;
      else if (c.albumartist) artist = c.albumartist;
      else if (c.artists && c.artists.length > 0) artist = c.artists[0];
      if (c.album) album = c.album;
      if (c.genre && c.genre.length > 0) genre = c.genre[0];
      if (c.year) year = String(c.year);
      else if (c.date) year = String(c.date).slice(0, 4);
      if (metadata.format?.duration) duration = metadata.format.duration;

      // Extract cover art: cache to userData/album-art/<hash> to eliminate IPC Base64 memory choke
      if (c.picture && c.picture.length > 0) {
        const pic = c.picture[0];
        try {
          const coversDir = path.join(app.getPath('userData'), 'album-art');
          if (!fs.existsSync(coversDir)) {
            await fsp.mkdir(coversDir, { recursive: true });
          }
          const coverHash = crypto.createHash('md5').update(`${filePath}:${pic.data.length}`).digest('hex');
          const ext = (pic.format && pic.format.includes('png')) ? '.png' : '.jpg';
          const coverDiskPath = path.join(coversDir, `${coverHash}${ext}`);
          if (!fs.existsSync(coverDiskPath)) {
            await fsp.writeFile(coverDiskPath, pic.data);
          }
          coverArt = `wavvy-file://track/${encodeURIComponent(coverDiskPath)}`;
        } catch {
          // Fallback to minimal data URL only if disk cache fails
          const base64 = Buffer.from(pic.data).toString('base64');
          coverArt = `data:${pic.format};base64,${base64}`;
        }
      }
    } catch (err) {
      console.warn(`Metadata parse failed for ${entry.name}:`, err.message);
    }

    tracks.push({
      name: entry.name,
      filePath,
      size: stat.size,
      lastModified: stat.mtimeMs,
      title,
      artist,
      album,
      genre,
      year,
      duration,
      coverArt,
    });
  }

  return tracks;
}

// ── Register All IPC Handlers ─────────────────────────────────────────
const IPC_CHANNELS = [
  'dialog:open-folder',
  'store:get-saved-folder',
  'store:rescan-folder',
  'store:get-metadata-overrides',
  'store:set-metadata-overrides',
  'store:is-fresh-install',
  'file:read-buffer',
  'file:write-tags',
  'file:save-download',
  'window:minimize',
  'window:maximize',
  'window:toggle-maximized',
  'window:is-maximized',
  'window:close',
  'window:toggle-mini-player',
];

export function registerIpcHandlers(mainWindow) {
  for (const channel of IPC_CHANNELS) {
    ipcMain.removeHandler(channel);
  }

  // ── Folder Dialog + Scan ──────────────────────────────────────────
  ipcMain.handle('dialog:open-folder', async () => {
    const result = await dialog.showOpenDialog(mainWindow, {
      properties: ['openDirectory'],
      title: 'Select Your Music Folder',
    });

    if (result.canceled || result.filePaths.length === 0) {
      return null;
    }

    const folderPath = result.filePaths[0];
    writeStore({ musicFolderPath: folderPath });

    const tracks = await scanFolder(folderPath);
    return { folderPath, tracks };
  });

  // ── Get Saved Folder Path ─────────────────────────────────────────
  ipcMain.handle('store:get-saved-folder', () => {
    const store = readStore();
    return store.musicFolderPath || null;
  });

  // ── Re-scan Saved Folder ──────────────────────────────────────────
  ipcMain.handle('store:rescan-folder', async (_event, folderPath) => {
    if (!folderPath) return [];
    try {
      return await scanFolder(folderPath);
    } catch (err) {
      console.error('Rescan failed:', err);
      return [];
    }
  });

  // ── Metadata Overrides ────────────────────────────────────────────
  ipcMain.handle('store:get-metadata-overrides', () => {
    const store = readStore();
    return store.metadataOverrides || {};
  });

  ipcMain.handle('store:set-metadata-overrides', (_event, overrides) => {
    writeStore({ metadataOverrides: overrides });
    return true;
  });

  // ── Fresh Install Detection ───────────────────────────────────────
  ipcMain.handle('store:is-fresh-install', () => {
    const store = readStore();
    if (!store.firstRunCompleted) {
      writeStore({ firstRunCompleted: true });
      return true;
    }
    return false;
  });

  // ── Read Single File as Buffer ────────────────────────────────────
  ipcMain.handle('file:read-buffer', async (_event, filePath) => {
    try {
      if (!filePath || typeof filePath !== 'string') return null;
      const resolved = path.resolve(filePath);
      const ext = path.extname(resolved).toLowerCase();
      if (!AUDIO_EXTENSIONS.has(ext)) {
        console.warn('Rejected non-audio file:read-buffer:', resolved);
        return null;
      }
      const buffer = await fsp.readFile(resolved);
      // Return the underlying ArrayBuffer for structured clone
      return buffer.buffer.slice(buffer.byteOffset, buffer.byteOffset + buffer.byteLength);
    } catch (err) {
      console.error('File read failed:', err);
      return null;
    }
  });

  // ── Write ID3 Tags ────────────────────────────────────────────────
  // NodeID3 is an MP3-only (ID3v2) tag writer. Calling it on non-MP3 formats
  // (FLAC, M4A, OGG, WAV, etc.) prepends an ID3 header that corrupts the file.
  // Non-MP3 tag edits are preserved via metadataOverrides in the renderer.
  ipcMain.handle('file:write-tags', async (_event, filePath, tags) => {
    try {
      if (!filePath || typeof filePath !== 'string') return false;
      const resolved = path.resolve(filePath);
      const ext = path.extname(resolved).toLowerCase();
      if (!AUDIO_EXTENSIONS.has(ext) || !fs.existsSync(resolved)) return false;
      if (ext !== '.mp3') {
        console.info(`Tag writing skipped for ${ext} file — NodeID3 only supports MP3. Tags saved as metadata overrides.`);
        return false;
      }
      const success = NodeID3.update(tags, resolved);
      return !!success;
    } catch (err) {
      console.error('Failed to write tags:', err);
      return false;
    }
  });

  // ── Save Downloaded File ──────────────────────────────────────────
  ipcMain.handle('file:save-download', async (_event, fileName, arrayBuffer, customFolder) => {
    try {
      if (!fileName || typeof fileName !== 'string') {
        throw new Error('Invalid file name');
      }
      const cleanFileName = path.basename(fileName);
      const ext = path.extname(cleanFileName).toLowerCase();
      if (!AUDIO_EXTENSIONS.has(ext)) {
        throw new Error(`Forbidden file extension: ${ext}`);
      }

      const defaultDownloadsDir = path.join(app.getPath('music'), 'Downloads');
      const folderPath = (customFolder && typeof customFolder === 'string')
        ? path.resolve(customFolder)
        : defaultDownloadsDir;
      
      await fsp.mkdir(folderPath, { recursive: true });
      const filePath = path.join(folderPath, cleanFileName);
      const buffer = Buffer.from(arrayBuffer);
      await fsp.writeFile(filePath, buffer);
      
      // Rescan and return both the single track data, the full library, and folderPath
      const tracks = await scanFolder(folderPath);
      return {
        folderPath,
        folderName: path.basename(folderPath),
        newTrack: tracks.find(t => t.name === cleanFileName) || null,
        allTracks: tracks
      };
    } catch (err) {
      console.error('Save download failed:', err);
      return null;
    }
  });

  // ── Window Controls ───────────────────────────────────────────────
  ipcMain.handle('window:minimize', () => {
    mainWindow.minimize();
  });

  ipcMain.handle('window:maximize', () => {
    return toggleMaximized(mainWindow);
  });

  ipcMain.handle('window:toggle-maximized', () => {
    return toggleMaximized(mainWindow);
  });

  ipcMain.handle('window:is-maximized', () => {
    return isWindowMaximized(mainWindow);
  });

  ipcMain.handle('window:close', () => {
    mainWindow.hide();
  });

  ipcMain.handle('window:toggle-mini-player', () => {
    const isMini = mainWindow.isAlwaysOnTop();
    if (isMini) {
      mainWindow.setAlwaysOnTop(false);
      exitMiniPlayerMode(mainWindow);
      return false;
    }

    mainWindow.setAlwaysOnTop(true, 'floating');
    enterMiniPlayerMode(mainWindow);
    return true;
  });

  ipcMain.handle('app:show-notification', (_event, { title, body }) => {
    try {
      if (Notification.isSupported()) {
        const iconCandidates = [
          path.join(__dirname, '../public/icon.ico'),
          path.join(__dirname, '../dist/icon.ico'),
          path.join(app.getAppPath(), 'public/icon.ico'),
          path.join(app.getAppPath(), 'dist/icon.ico'),
        ];
        const iconPath = iconCandidates.find((p) => fs.existsSync(p));
        const notif = new Notification({
          title: title || 'Wavvy Music',
          body: body || '',
          icon: iconPath,
          silent: false,
        });
        notif.show();
        return true;
      }
    } catch (err) {
      console.warn('Native notification failed:', err);
    }
    return false;
  });
}
