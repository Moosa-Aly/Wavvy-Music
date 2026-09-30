import { app, BrowserWindow, globalShortcut, Tray, Menu, nativeImage, protocol, net, shell } from 'electron';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';
import { registerIpcHandlers } from './ipc-handlers.js';
import { registerOAuthHandlers } from './oauth-handler.js';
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

// Register custom deep link protocol (wavvy://) for browser OAuth redirect
if (process.defaultApp) {
  if (process.argv.length >= 2) {
    app.setAsDefaultProtocolClient('wavvy', process.execPath, [path.resolve(process.argv[1])]);
  }
} else {
  app.setAsDefaultProtocolClient('wavvy');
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

// ── Local HTTP Server (Hardened Path Containment) ─────────────────────
function startLocalServer(distPath) {
  const normalizedDist = path.resolve(distPath);

  return new Promise((resolve) => {
    const server = http.createServer((req, res) => {
      // Security: Only allow safe HTTP methods
      if (req.method !== 'GET' && req.method !== 'HEAD') {
        res.writeHead(405, { 'Content-Type': 'text/plain' });
        res.end('Method Not Allowed');
        return;
      }

      let urlPath = req.url.split('?')[0];
      try {
        urlPath = decodeURIComponent(urlPath);
      } catch {
        res.writeHead(400, { 'Content-Type': 'text/plain' });
        res.end('Bad Request');
        return;
      }

      // Security: Null-byte injection prevention
      if (urlPath.indexOf('\0') !== -1) {
        res.writeHead(400, { 'Content-Type': 'text/plain' });
        res.end('Bad Request');
        return;
      }

      // Security: Directory traversal boundary check
      let safePath = path.resolve(normalizedDist, '.' + path.normalize(urlPath === '/' ? '/index.html' : urlPath));
      if (!safePath.startsWith(normalizedDist)) {
        res.writeHead(403, { 'Content-Type': 'text/plain' });
        res.end('Access Denied');
        return;
      }

      // SPA fallback to index.html if file doesn't exist
      try {
        if (!fs.existsSync(safePath) || fs.statSync(safePath).isDirectory()) {
          safePath = path.join(normalizedDist, 'index.html');
        }
      } catch {
        safePath = path.join(normalizedDist, 'index.html');
      }

      const extname = String(path.extname(safePath)).toLowerCase();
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
        '.woff2': 'font/woff2',
        '.ttf': 'application/font-ttf',
        '.eot': 'application/vnd.ms-fontobject',
        '.otf': 'application/font-otf',
        '.wasm': 'application/wasm'
      };

      const contentType = mimeTypes[extname] || 'application/octet-stream';

      fs.readFile(safePath, (error, content) => {
        if (error) {
          res.writeHead(500);
          res.end('Error: ' + error.code);
        } else {
          res.writeHead(200, {
            'Content-Type': contentType,
            'X-Content-Type-Options': 'nosniff',
            'X-Frame-Options': 'DENY'
          });
          if (req.method === 'HEAD') {
            res.end();
          } else {
            res.end(content);
          }
        }
      });
    });

    const startPort = 17713;
    const maxRetries = 10;

    const tryListen = (port, attempt) => {
      server.listen(port, '127.0.0.1')
        .on('listening', () => {
          resolve(`http://127.0.0.1:${server.address().port}`);
        })
        .on('error', (err) => {
          if (err.code === 'EADDRINUSE' && attempt < maxRetries) {
            console.warn(`Port ${port} in use, trying ${port + 1}...`);
            tryListen(port + 1, attempt + 1);
          } else {
            console.error('Failed to start local server:', err);
            server.listen(0, '127.0.0.1', () => {
              resolve(`http://127.0.0.1:${server.address().port}`);
            });
          }
        });
    };

    tryListen(startPort, 0);
  });
}

function getAppIconPath() {
  const candidates = [
    path.join(__dirname, '../dist/icon.ico'),
    path.join(__dirname, '../build/icon.ico'),
    path.join(__dirname, '../public/icon.ico'),
  ];
  for (const candidate of candidates) {
    if (fs.existsSync(candidate)) return candidate;
  }
  return path.join(__dirname, '../build/icon.ico');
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
    icon: getAppIconPath(),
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

  // Security: Deny creation of unhardened child windows; open external links in default OS browser
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith('https://') || url.startsWith('http://')) {
      shell.openExternal(url);
    }
    return { action: 'deny' };
  });

  // Security: Navigation guardrail to prevent in-app redirection to untrusted origins
  mainWindow.webContents.on('will-navigate', (event, url) => {
    if (isDev && process.env.VITE_DEV_SERVER_URL && url.startsWith(process.env.VITE_DEV_SERVER_URL)) {
      return;
    }
    if (url.startsWith('http://127.0.0.1:') || url.startsWith('http://localhost:')) {
      return;
    }
    event.preventDefault();
    if (url.startsWith('https://') || url.startsWith('http://')) {
      shell.openExternal(url);
    }
  });

  // Register IPC & OAuth handlers
  registerIpcHandlers(mainWindow);
  registerOAuthHandlers(mainWindow);
}

// ── System Tray ───────────────────────────────────────────────────────
function createTray() {
  const iconPath = getAppIconPath();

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
  // Register custom protocol handler for streaming local audio files and cached art
  // protocol.handle + net.fetch natively supports byte-range requests for seeking and duration.
  protocol.handle('wavvy-file', (request) => {
    try {
      const marker = 'wavvy-file://track/';
      if (!request.url.startsWith(marker)) {
        return new Response('Not found', { status: 404 });
      }
      const encoded = request.url.slice(marker.length);
      const filePath = decodeURIComponent(encoded);
      const fileUrl = pathToFileURL(filePath).toString();
      return net.fetch(fileUrl);
    } catch (err) {
      console.error('wavvy-file protocol error:', err);
      return new Response('Internal error', { status: 500 });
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
