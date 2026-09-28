import { app, BrowserWindow, globalShortcut, Tray, Menu, nativeImage, protocol, net, shell } from 'electron';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
import { registerIpcHandlers } from './ipc-handlers.js';
import {
  startupMaximized,
  handleMaximize,
  handleUnmaximize,
} from './window-controls.js';
import http from 'http';
import fs from 'fs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const isDev = !!process.env.VITE_DEV_SERVER_URL;

let mainWindow = null;
let tray = null;

// Register App User Model ID for Windows Toast Notifications
if (process.platform === 'win32') {
  app.setAppUserModelId('com.wavvy.music');
}

// ── Single Instance Lock ──────────────────────────────────────────────
const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
  process.exit(0);
}

app.on('second-instance', () => {
  if (mainWindow) {
    if (mainWindow.isMinimized()) mainWindow.restore();
    mainWindow.show();
    mainWindow.focus();
  }
});

// ── Register Custom Protocol (must be before app.ready) ───────────────
protocol.registerSchemesAsPrivileged([
  {
    scheme: 'wavvy-file',
    privileges: {
      standard: true,
      secure: true,
      stream: true,
      bypassCSP: true,
      supportFetchAPI: true,
      corsEnabled: true,
    },
  },
]);

// ── Local HTTP Server (Fixes Firebase file:// block) ──────────────────
function startLocalServer(distPath) {
  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      let urlPath = req.url.split('?')[0];
      let filePath = path.join(distPath, urlPath === '/' ? 'index.html' : urlPath);
      
      if (!fs.existsSync(filePath)) {
        filePath = path.join(distPath, 'index.html');
      }

      const extname = String(path.extname(filePath)).toLowerCase();
      const mimeTypes = {
        '.html': 'text/html',
        '.js': 'text/javascript',
        '.css': 'text/css',
        '.json': 'application/json',
        '.png': 'image/png',
        '.jpg': 'image/jpg',
        '.gif': 'image/gif',
        '.svg': 'image/svg+xml',
        '.wav': 'audio/wav',
        '.mp4': 'video/mp4',
        '.woff': 'application/font-woff',
        '.ttf': 'application/font-ttf',
        '.eot': 'application/vnd.ms-fontobject',
        '.otf': 'application/font-otf',
        '.wasm': 'application/wasm'
      };

      const contentType = mimeTypes[extname] || 'application/octet-stream';

      fs.readFile(filePath, (error, content) => {
        if (error) {
          res.writeHead(500);
          res.end('Error: ' + error.code);
        } else {
          res.writeHead(200, { 'Content-Type': contentType });
          res.end(content, 'utf-8');
        }
      });
    });

    const startPort = 17713;
    const maxRetries = 10;

    const tryListen = (port, attempt) => {
      server.listen(port, 'localhost')
        .on('listening', () => {
          resolve(`http://localhost:${server.address().port}`);
        })
        .on('error', (err) => {
          if (err.code === 'EADDRINUSE' && attempt < maxRetries) {
            console.warn(`Port ${port} in use, trying ${port + 1}...`);
            tryListen(port + 1, attempt + 1);
          } else {
            console.error('Failed to start local server:', err);
            // Fallback to random port if all retries fail
            server.listen(0, 'localhost', () => {
              resolve(`http://localhost:${server.address().port}`);
            });
          }
        });
    };

    tryListen(startPort, 0);
  });
}

// ── Create Main Window ────────────────────────────────────────────────
function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1920,
    height: 1080,
    resizable: false,
    frame: false,
    backgroundColor: '#131313',
    show: false,
    webPreferences: {
      preload: isDev
        ? path.join(__dirname, '../electron/preload.cjs')
        : path.join(__dirname, 'preload.cjs'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: false,
    },
    icon: path.join(__dirname, '../public/wavvy_logo.svg'),
  });

  // Remove default menu for clean frameless look (keep edit menu for copy/paste)
  if (isDev) {
    Menu.setApplicationMenu(
      Menu.buildFromTemplate([{ role: 'editMenu' }, { role: 'viewMenu' }])
    );
  } else {
    Menu.setApplicationMenu(
      Menu.buildFromTemplate([{ role: 'editMenu' }])
    );
  }

  let startupApplied = false;

  const tryStartupMaximize = () => {
    if (startupApplied || !mainWindow || mainWindow.isDestroyed() || !mainWindow.isVisible()) {
      return;
    }
    try {
      startupMaximized(mainWindow);
      startupApplied = true;
    } catch (err) {
      console.error('Failed to start maximized:', err);
    }
  };

  // Show window when ready, then maximize once visible and content is loaded
  mainWindow.once('ready-to-show', () => {
    mainWindow.show();
    tryStartupMaximize();
  });

  // Fallback in case ready-to-show doesn't fire fast enough
  setTimeout(() => {
    if (mainWindow && !mainWindow.isVisible()) {
      mainWindow.show();
      tryStartupMaximize();
    }
  }, 1500);

  mainWindow.webContents.once('did-finish-load', () => {
    tryStartupMaximize();
  });

  // Load app
  if (isDev) {
    mainWindow.loadURL(process.env.VITE_DEV_SERVER_URL);
  } else {
    startLocalServer(path.join(__dirname, '../dist')).then((localUrl) => {
      mainWindow.loadURL(localUrl);
    });
  }

  mainWindow.on('maximize', () => {
    handleMaximize(mainWindow);
  });

  mainWindow.on('unmaximize', () => {
    handleUnmaximize(mainWindow);
  });


  // Minimize to tray instead of closing
  mainWindow.on('close', (e) => {
    if (!app.isQuitting) {
      e.preventDefault();
      mainWindow.hide();
    }
  });

  const isGoogleAuthUrl = (url = '') =>
    url.includes('firebaseapp.com/__/auth') || url.includes('accounts.google.com');
  const isSilentGooglePrompt = (url = '') => /prompt(=|%3D)none/i.test(url);

  // Open external links in default browser, EXCEPT Firebase Auth / Google OAuth popups
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (isGoogleAuthUrl(url)) {
      const silent = isSilentGooglePrompt(url);
      return {
        action: 'allow',
        overrideBrowserWindowOptions: {
          show: !silent,
          frame: true,
          title: 'Wavvy Login',
          autoHideMenuBar: true,
          transparent: false,
          width: silent ? 1 : 460,
          height: silent ? 1 : 560,
          center: true,
          titleBarStyle: 'default',
          backgroundColor: '#ffffff',
          webPreferences: {
            nodeIntegration: false,
            contextIsolation: true,
            sandbox: true,
            preload: undefined // Do not inject our app's preload into the auth popup
          }
        }
      };
    }
    if (url.startsWith('https://') || url.startsWith('http://')) {
      shell.openExternal(url);
      return { action: 'deny' };
    }
    return { action: 'allow' };
  });

  mainWindow.webContents.on('did-create-window', (childWindow, details) => {
    const syncSilentVisibility = (url = '') => {
      if (!childWindow || childWindow.isDestroyed()) return;
      if (isSilentGooglePrompt(url)) {
        childWindow.hide();
      }
    };
    syncSilentVisibility(details?.url || '');
    childWindow.webContents.on('will-navigate', (_event, url) => syncSilentVisibility(url));
    childWindow.webContents.on('did-navigate', (_event, url) => syncSilentVisibility(url));
  });

  // Register IPC handlers
  registerIpcHandlers(mainWindow);
}

// ── System Tray ───────────────────────────────────────────────────────
function createTray() {
  const iconPath = isDev 
    ? path.join(__dirname, '../public/icon.ico') 
    : path.join(__dirname, '../dist/icon.ico');

  let icon;
  try {
    icon = nativeImage.createFromPath(iconPath);
    if (icon.isEmpty()) throw new Error('Empty icon');
  } catch {
    icon = nativeImage.createEmpty();
  }

  tray = new Tray(icon);
  tray.setToolTip('Wavvy Music');

  const contextMenu = Menu.buildFromTemplate([
    {
      label: 'Show Wavvy',
      click: () => {
        mainWindow?.show();
        mainWindow?.focus();
      },
    },
    { type: 'separator' },
    {
      label: 'Play / Pause',
      click: () => mainWindow?.webContents.send('media-key', 'play-pause'),
    },
    {
      label: 'Next Track',
      click: () => mainWindow?.webContents.send('media-key', 'next'),
    },
    {
      label: 'Previous Track',
      click: () => mainWindow?.webContents.send('media-key', 'prev'),
    },
    { type: 'separator' },
    {
      label: 'Quit Wavvy',
      click: () => {
        app.isQuitting = true;
        app.quit();
      },
    },
  ]);

  tray.setContextMenu(contextMenu);

  tray.on('click', () => {
    if (mainWindow?.isVisible()) {
      mainWindow.hide();
    } else {
      mainWindow?.show();
      mainWindow?.focus();
    }
  });
}

// ── App Ready ─────────────────────────────────────────────────────────
app.whenReady().then(() => {
  // Register custom protocol handler for streaming local audio files
  // We use registerFileProtocol instead of handle + net.fetch because it natively
  // supports byte-range requests, which are required for HTML5 <audio> seeking and duration.
  protocol.registerFileProtocol('wavvy-file', (request, callback) => {
    try {
      const marker = 'wavvy-file://track/';
      if (!request.url.startsWith(marker)) {
        return callback({ error: -324 });
      }
      const encoded = request.url.slice(marker.length);
      const filePath = decodeURIComponent(encoded);
      callback({ path: filePath });
    } catch (err) {
      console.error('wavvy-file protocol error:', err);
      callback({ error: -2 }); // ERR_FAILED
    }
  });

  createWindow();
  createTray();

  // Register global media key shortcuts
  try {
    globalShortcut.register('MediaPlayPause', () =>
      mainWindow?.webContents.send('media-key', 'play-pause')
    );
    globalShortcut.register('MediaNextTrack', () =>
      mainWindow?.webContents.send('media-key', 'next')
    );
    globalShortcut.register('MediaPreviousTrack', () =>
      mainWindow?.webContents.send('media-key', 'prev')
    );
    globalShortcut.register('MediaStop', () =>
      mainWindow?.webContents.send('media-key', 'stop')
    );
  } catch (err) {
    console.warn('Could not register global media keys:', err.message);
  }
});

// ── macOS Dock / Activate ─────────────────────────────────────────────
app.on('activate', () => {
  if (BrowserWindow.getAllWindows().length === 0) {
    createWindow();
  } else {
    mainWindow?.show();
  }
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});

// ── Cleanup ───────────────────────────────────────────────────────────
app.on('before-quit', () => {
  app.isQuitting = true;
});

app.on('will-quit', () => {
  globalShortcut.unregisterAll();
});
