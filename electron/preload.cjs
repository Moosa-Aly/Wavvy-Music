const { contextBridge, ipcRenderer, webFrame } = require('electron');

// Zoom out to 85% — same effect as Chrome's Ctrl+- zoom
webFrame.setZoomFactor(0.85);

contextBridge.exposeInMainWorld('wavvyElectron', {
  // ── Platform ──────────────────────────────────────────────────────
  platform: process.platform,

  // ── Folder Operations ─────────────────────────────────────────────
  /** Opens a native folder picker, scans for audio files, parses metadata. */
  openMusicFolder: () => ipcRenderer.invoke('dialog:open-folder'),

  /** Returns the last-used music folder path (persisted across restarts). */
  getSavedFolderPath: () => ipcRenderer.invoke('store:get-saved-folder'),

  /** Re-scans a folder at the given path and returns parsed tracks. */
  rescanFolder: (folderPath) => ipcRenderer.invoke('store:rescan-folder', folderPath),
  
  // ── Store Operations ──────────────────────────────────────────────
  getMetadataOverrides: () => ipcRenderer.invoke('store:get-metadata-overrides'),
  setMetadataOverrides: (overrides) => ipcRenderer.invoke('store:set-metadata-overrides', overrides),
  isFreshInstall: () => ipcRenderer.invoke('store:is-fresh-install'),

  // ── File Operations ───────────────────────────────────────────────
  /** Reads a single file as ArrayBuffer (for ad-hoc needs like metadata re-parsing). */
  readFileAsBuffer: (filePath) => ipcRenderer.invoke('file:read-buffer', filePath),

  /** Writes ID3 tags to an audio file */
  writeTags: (filePath, tags) => ipcRenderer.invoke('file:write-tags', filePath, tags),

  /** Saves a downloaded arrayBuffer to the local music folder */
  saveDownload: (fileName, arrayBuffer, targetFolder) => ipcRenderer.invoke('file:save-download', fileName, arrayBuffer, targetFolder),

  /** Shows a native desktop notification */
  showNotification: (options) => ipcRenderer.invoke('app:show-notification', options),

  // ── Window Controls ───────────────────────────────────────────────
  minimize: () => ipcRenderer.invoke('window:minimize'),
  maximize: () => ipcRenderer.invoke('window:maximize'),
  toggleMaximized: () => ipcRenderer.invoke('window:toggle-maximized'),
  isMaximized: () => ipcRenderer.invoke('window:is-maximized'),
  close: () => ipcRenderer.invoke('window:close'),
  toggleMiniPlayer: () => ipcRenderer.invoke('window:toggle-mini-player'),

  // ── Window State Events ───────────────────────────────────────────
  /** Registers a callback for maximize / restore state changes. Returns cleanup function. */
  onMaximizeChange: (callback) => {
    const handler = (_event, isMaximized) => callback(isMaximized);
    ipcRenderer.on('window-state-changed', handler);
    return () => ipcRenderer.removeListener('window-state-changed', handler);
  },

  // ── Media Key Events ──────────────────────────────────────────────
  /** Registers a callback for global media key presses. Returns cleanup function. */
  onMediaKey: (callback) => {
    const handler = (_event, action) => callback(action);
    ipcRenderer.on('media-key', handler);
    return () => ipcRenderer.removeListener('media-key', handler);
  },
});
