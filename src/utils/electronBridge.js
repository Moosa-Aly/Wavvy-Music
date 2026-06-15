/**
 * Electron Bridge Utility
 * 
 * Provides helper functions for Electron-specific functionality
 * with graceful fallbacks for standard browser deployment.
 */

/** Returns true if running inside Electron. */
export const isElectron = () => {
  return typeof window !== 'undefined' && !!window.wavvyElectron;
};

/**
 * A File-like wrapper for Electron tracks.
 * Provides `.name`, `.size`, `.lastModified`, `.type`, and `._electronPath`
 * so existing code that expects File objects works seamlessly.
 *
 * The `.arrayBuffer()` method reads the file from disk via IPC on demand —
 * no large buffers are held in memory.
 */
export class ElectronFile {
  constructor({ name, filePath, size, lastModified }) {
    this.name = name;
    this._electronPath = filePath;
    this.size = size || 0;
    this.lastModified = lastModified || Date.now();
    this.type = ElectronFile._getMimeType(name);
    this.webkitRelativePath = '';
  }

  static _getMimeType(name) {
    const ext = (name || '').split('.').pop()?.toLowerCase();
    const types = {
      mp3: 'audio/mpeg',
      wav: 'audio/wav',
      flac: 'audio/flac',
      ogg: 'audio/ogg',
      m4a: 'audio/mp4',
      aac: 'audio/aac',
      wma: 'audio/x-ms-wma',
      opus: 'audio/opus',
      webm: 'audio/webm',
    };
    return types[ext] || 'audio/mpeg';
  }

  /** Read the full file content from disk via IPC. */
  async arrayBuffer() {
    if (!window.wavvyElectron) {
      throw new Error('ElectronFile.arrayBuffer() called outside Electron');
    }
    return window.wavvyElectron.readFileAsBuffer(this._electronPath);
  }
}

/**
 * Convert a raw track object from the Electron main process
 * into the format expected by AudioContext / FolderBrowser.
 */
export const electronTrackToAppTrack = (rawTrack) => {
  const file = new ElectronFile(rawTrack);
  return {
    file,
    title: rawTrack.title || rawTrack.name?.replace(/\.[^/.]+$/, '') || 'Unknown',
    artist: rawTrack.artist || 'Unknown Artist',
    album: rawTrack.album || '',
    genre: rawTrack.genre || 'Unknown',
    year: rawTrack.year || '',
    duration: rawTrack.duration || 0,
    coverArt: rawTrack.coverArt || null,
    originalName: rawTrack.name,
  };
};

/**
 * Get the audio playback URL for a track.
 * - Electron: uses the custom `wavvy-file://` protocol (streams from disk)
 * - Browser : uses `URL.createObjectURL(file)` (standard blob URL)
 */
export const getTrackAudioUrl = (fileOrTrack) => {
  const file = fileOrTrack?.file || fileOrTrack;
  if (file?._electronPath) {
    return 'wavvy-file://track/' + encodeURIComponent(file._electronPath);
  }
  return URL.createObjectURL(file);
};
