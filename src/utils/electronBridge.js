/**
 * Electron Bridge Utility
 * 
 * Provides helper functions for Electron-specific functionality
 * with graceful fallbacks for standard browser deployment.
 */

/** Returns true if running inside Electron. */
export const isElectron = () => {
  if (typeof window === 'undefined') return false;
  return Boolean(
    window.wavvyElectron ||
    window.process?.versions?.electron ||
    (typeof navigator !== 'undefined' && /electron/i.test(navigator.userAgent || ''))
  );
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
    this.path = filePath;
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
    size: rawTrack.size || file.size || 0,
  };
};

/**
 * Get the audio playback URL for a track.
 * - Electron: uses the custom `wavvy-file://` protocol (streams from disk)
 * - Browser : uses `URL.createObjectURL(file)` (standard blob URL)
 */
export const getTrackAudioUrl = (fileOrTrack) => {
  if (!fileOrTrack) return '';

  // Direct string URL passed
  if (typeof fileOrTrack === 'string') return fileOrTrack;

  // Direct properties on track object
  if (typeof fileOrTrack.url === 'string') return fileOrTrack.url;
  if (typeof fileOrTrack.audioUrl === 'string') return fileOrTrack.audioUrl;
  if (typeof fileOrTrack.streamUrl === 'string') return fileOrTrack.streamUrl;
  if (typeof fileOrTrack.src === 'string') return fileOrTrack.src;

  const file = fileOrTrack.file || fileOrTrack;

  // String URL assigned to file property (Listen Together / Drive streaming)
  if (typeof file === 'string') return file;

  // Electron local file streaming protocol
  if (file?._electronPath) {
    return 'wavvy-file://track/' + encodeURIComponent(file._electronPath);
  }

  // Native Blob / File instance
  if (file instanceof Blob) {
    return URL.createObjectURL(file);
  }

  // Nested URL property on file object
  if (typeof file?.url === 'string') return file.url;
  if (typeof file?.audioUrl === 'string') return file.audioUrl;
  if (typeof file?.src === 'string') return file.src;

  console.warn('getTrackAudioUrl: unrecognized file or track object', fileOrTrack);
  return '';
};
