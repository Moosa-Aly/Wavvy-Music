import { screen } from 'electron';

// Fixed windowed size (when not maximized)
const WINDOWED_WIDTH = 1100;
const WINDOWED_HEIGHT = 700;

let isMiniPlayerMode = false;

/**
 * Maximize the window to the work area (above taskbar).
 */
export function maximizeWindow(win) {
  if (!win || win.isDestroyed()) return;
  win.setResizable(true);
  win.maximize();
  win.setResizable(false);
  notifyWindowState(win, true);
}

/**
 * Restore to a fixed windowed size, centered on screen.
 */
export function restoreWindowed(win) {
  if (!win || win.isDestroyed()) return;
  win.setResizable(true);
  if (win.isMaximized()) win.unmaximize();
  
  // Center the window on the current display
  const workArea = screen.getDisplayMatching(win.getBounds()).workArea;
  const x = Math.round(workArea.x + (workArea.width - WINDOWED_WIDTH) / 2);
  const y = Math.round(workArea.y + (workArea.height - WINDOWED_HEIGHT) / 2);
  win.setBounds({ x, y, width: WINDOWED_WIDTH, height: WINDOWED_HEIGHT });
  win.setResizable(false);
  notifyWindowState(win, false);
}

/**
 * Toggle between maximized and windowed.
 * Returns true if now maximized, false if windowed.
 */
export function toggleMaximized(win) {
  if (!win || win.isDestroyed()) return false;
  if (win.isMaximized()) {
    restoreWindowed(win);
    return false;
  }
  maximizeWindow(win);
  return true;
}

/**
 * Called on startup — maximize to work area.
 */
export function startupMaximized(win) {
  maximizeWindow(win);
}

/**
 * Handle Electron 'maximize' event.
 */
export function handleMaximize(win) {
  if (!win || win.isDestroyed()) return;
  notifyWindowState(win, true);
}

/**
 * Handle Electron 'unmaximize' event.
 */
export function handleUnmaximize(win) {
  if (!win || win.isDestroyed()) return;
  if (!isMiniPlayerMode) {
    win.setResizable(false);
  }
  notifyWindowState(win, false);
}

/**
 * Send maximize/restore state to renderer.
 */
export function notifyWindowState(win, isMaximized) {
  if (!win || win.isDestroyed()) return;
  win.webContents.send('window-state-changed', isMaximized);
}

/**
 * Check if the window is maximized.
 */
export function isWindowMaximized(win) {
  if (!win || win.isDestroyed()) return false;
  return win.isMaximized();
}

// ── Mini Player ───────────────────────────────────────────────────────

let wasMaximizedBeforeMini = true;

export function enterMiniPlayerMode(win) {
  isMiniPlayerMode = true;
  wasMaximizedBeforeMini = win.isMaximized();
  win.setResizable(true);
  if (win.isMaximized()) win.unmaximize();
  win.setSize(340, 220);
  win.setResizable(false);
}

export function exitMiniPlayerMode(win) {
  isMiniPlayerMode = false;
  if (wasMaximizedBeforeMini) {
    maximizeWindow(win);
  } else {
    restoreWindowed(win);
  }
}
