import { createContext, useState, useRef, useEffect, useContext, useMemo } from 'react';
import { AuthContext } from './AuthContext';
import { useAppSettings } from './AppSettingsContext';
import { supabase } from '../utils/supabase';
import { auth } from '../utils/firebase';

import { get, set as idbSet, del as idbDel, keys as idbKeys, clear as idbClear } from 'idb-keyval';
import { getTrackAudioUrl, isElectron, electronTrackToAppTrack } from '../utils/electronBridge';
import { grantDriveFilePermission, getDriveStreamUrl, uploadFileToDrive, listDriveAudioFiles, updateDriveFileMetadata } from '../utils/googleDrive';

export const AudioContext = createContext();
export const useAudio = () => useContext(AudioContext);

export const PlaybackProgressContext = createContext({ progress: 0, duration: 0 });
export const usePlaybackProgress = () => useContext(PlaybackProgressContext);

export const EQ_PRESETS = {
  flat: { name: 'Flat', vals: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
  bass_boost: { name: 'Bass Boost', vals: [8, 6, 4, 0, -2, -2, 0, 2, 4, 4] },
  acoustic: { name: 'Acoustic', vals: [4, 4, 2, 0, 2, 2, 4, 4, 6, 4] },
  electronic: { name: 'Electronic', vals: [8, 6, 2, -2, -4, -2, 2, 4, 6, 8] },
  vocal: { name: 'Vocal', vals: [-4, -2, 0, 2, 6, 8, 6, 2, 0, -2] },
  lofi: { name: 'Lofi Room', vals: [4, 6, 4, 2, -2, -4, -6, -8, -10, -12] },
  concert: { name: 'Concert Hall', vals: [6, 4, 2, 0, -2, 2, 4, 6, 8, 8] },
  deep_space: { name: 'Deep Space', vals: [10, 8, 4, -4, -8, -4, 4, 8, 10, 12] },
  custom: { name: 'Custom Profile', vals: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] }
};

const LIKED_TRACKS_KEY = 'wavvy_liked_tracks';
const METADATA_OVERRIDES_KEY = 'wavvy_metadata_overrides';
const LIBRARY_CACHE_KEY = 'wavvy_library_cache';
const FOLDERS_KEY_PREFIX = 'wavvy_folder_';
const UPLOADED_FILES_KEY = 'wavvy_drive_uploaded_files';
const LAST_DRIVE_SYNC_KEY = 'wavvy_last_drive_sync';

const getUploadKey = (item) => {
  const file = item?.file || item;
  return `${file?.name || item?.originalName || item?.title || 'track'}:${file?.size || item?.size || 0}:${file?.lastModified || 0}`;
};

const formatSyncBytes = (bytes = 0) => {
  if (!Number.isFinite(bytes) || bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  let size = bytes;
  let unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex += 1;
  }
  const precision = size >= 10 || unitIndex === 0 ? 0 : 1;
  return `${size.toFixed(precision)} ${units[unitIndex]}`;
};

const readUploadedFiles = () => {
  try {
    return new Set(JSON.parse(localStorage.getItem(UPLOADED_FILES_KEY) || '[]'));
  } catch {
    return new Set();
  }
};
const UNKNOWN_ARTIST = 'Unknown Artist';
const UNKNOWN_GENRE = 'Unknown';
const ARTIST_TAG_IDS = [
  'artist',
  'album artist',
  'albumartist',
  'tpe1',
  'tpe2',
  '\u00a9art',
  'aart',
  'iart',
  'author',
  'wm/artist',
  'wm/albumartist',
  'composer',
  'tcom',
];
const TITLE_TAG_IDS = ['title', 'tit2', '\u00a9nam', 'inam'];
const ALBUM_TAG_IDS = ['album', 'talb', '\u00a9alb'];
const GENRE_TAG_IDS = [
  'genre',
  'tcon',
  '\u00a9gen',
  'gnre',
  'ignr',
  'wm/genre',
];

// ID3v1 genre table (common MP3 case: genre stored as a number like "(8)")
// Source list is stable across players; we only need it client-side for display + smart playlists.
const ID3V1_GENRES = [
  'Blues', 'Classic Rock', 'Country', 'Dance', 'Disco', 'Funk', 'Grunge', 'Hip-Hop', 'Jazz', 'Metal',
  'New Age', 'Oldies', 'Other', 'Pop', 'R&B', 'Rap', 'Reggae', 'Rock', 'Techno', 'Industrial',
  'Alternative', 'Ska', 'Death Metal', 'Pranks', 'Soundtrack', 'Euro-Techno', 'Ambient', 'Trip-Hop', 'Vocal', 'Jazz+Funk',
  'Fusion', 'Trance', 'Classical', 'Instrumental', 'Acid', 'House', 'Game', 'Sound Clip', 'Gospel', 'Noise',
  'AlternRock', 'Bass', 'Soul', 'Punk', 'Space', 'Meditative', 'Instrumental Pop', 'Instrumental Rock', 'Ethnic', 'Gothic',
  'Darkwave', 'Techno-Industrial', 'Electronic', 'Pop-Folk', 'Eurodance', 'Dream', 'Southern Rock', 'Comedy', 'Cult', 'Gangsta',
  'Top 40', 'Christian Rap', 'Pop/Funk', 'Jungle', 'Native American', 'Cabaret', 'New Wave', 'Psychadelic', 'Rave', 'Showtunes',
  'Trailer', 'Lo-Fi', 'Tribal', 'Acid Punk', 'Acid Jazz', 'Polka', 'Retro', 'Musical', 'Rock & Roll', 'Hard Rock',
  'Folk', 'Folk-Rock', 'National Folk', 'Swing', 'Fast Fusion', 'Bebob', 'Latin', 'Revival', 'Celtic', 'Bluegrass',
  'Avantgarde', 'Gothic Rock', 'Progressive Rock', 'Psychedelic Rock', 'Symphonic Rock', 'Slow Rock', 'Big Band', 'Chorus', 'Easy Listening', 'Acoustic',
  'Humour', 'Speech', 'Chanson', 'Opera', 'Chamber Music', 'Sonata', 'Symphony', 'Booty Bass', 'Primus', 'Porn Groove',
  'Satire', 'Slow Jam', 'Club', 'Tango', 'Samba', 'Folklore', 'Ballad', 'Power Ballad', 'Rhythmic Soul', 'Freestyle',
  'Duet', 'Punk Rock', 'Drum Solo', 'A capella', 'Euro-House', 'Dance Hall',
];

const decodeId3Genre = (value) => {
  const raw = String(value || '').trim();
  if (!raw) return '';
  const match = raw.match(/^\(?\s*(\d{1,3})\s*\)?$/);
  if (!match) return '';
  const idx = Number(match[1]);
  if (!Number.isFinite(idx) || idx < 0 || idx >= ID3V1_GENRES.length) return '';
  return ID3V1_GENRES[idx];
};

const expandId3GenreCodes = (value) => {
  const raw = String(value || '').replace(/\0/g, ' ').trim();
  if (!raw) return '';

  // Handles formats like "(8)", "(8)Jazz", "(8)(17)", "8"
  let expanded = raw.replace(/\((\d{1,3})\)/g, (_, n) => {
    const idx = Number(n);
    return Number.isFinite(idx) && idx >= 0 && idx < ID3V1_GENRES.length ? ID3V1_GENRES[idx] : '';
  });

  expanded = expanded
    .split(/\s+/)
    .map((token) => decodeId3Genre(token) || token)
    .join(' ')
    .replace(/\s+/g, ' ')
    .trim();

  return expanded;
};

const normalizeGenreLabel = (value) => {
  const raw = String(value || '').trim();
  if (!raw) return UNKNOWN_GENRE;

  const decoded = decodeId3Genre(raw);
  const expanded = expandId3GenreCodes(raw);
  const resolvedRaw = decoded || expanded || raw;

  // Many taggers store multiple genres as "Jazz; Blues" or "Jazz / Swing".
  const primary = resolvedRaw.split(/[;,/|]/)[0]?.trim() || resolvedRaw;
  if (!primary) return UNKNOWN_GENRE;

  return primary
    .replace(/\s+/g, ' ')
    .toLowerCase()
    .replace(/\b\w/g, (m) => m.toUpperCase());
};

const metadataValueToText = (value) => {
  if (Array.isArray(value)) {
    return value.map(metadataValueToText).filter(Boolean).join(', ').trim();
  }

  if (value == null) return '';
  if (typeof value === 'object') {
    return firstTextValue(value.text, value.name, value.value, value.data);
  }

  return String(value).trim();
};

const firstTextValue = (...values) => {
  for (const value of values) {
    const text = metadataValueToText(value);
    if (text) return text;
  }
  return '';
};

const findNativeTextValue = (native = {}, tagIds = []) => {
  const wanted = new Set(tagIds.map((id) => id.toLowerCase()));

  for (const tags of Object.values(native || {})) {
    if (!Array.isArray(tags)) continue;

    for (const tag of tags) {
      const id = String(tag?.id || '').toLowerCase();
      if (!wanted.has(id)) continue;

      const text = metadataValueToText(tag.value);
      if (text) return text;
    }
  }

  return '';
};

const loadLikedTracks = () => {
  try {
    const saved = JSON.parse(localStorage.getItem(LIKED_TRACKS_KEY) || '[]');
    return new Set(Array.isArray(saved) ? saved : []);
  } catch {
    return new Set();
  }
};

const loadMetadataOverrides = () => {
  try {
    const saved = JSON.parse(localStorage.getItem(METADATA_OVERRIDES_KEY) || '{}');
    return saved && typeof saved === 'object' ? saved : {};
  } catch {
    return {};
  }
};

export const AudioProvider = ({ children }) => {
  const { user, getDriveToken } = useContext(AuthContext);
  const { settings, updateSetting } = useAppSettings();
  const [currentTrack, setCurrentTrack] = useState(null);
  const [currentContextName, setCurrentContextName] = useState("Local File");
  const [currentContextId, setCurrentContextId] = useState(null);
  const [recentTracks, setRecentTracks] = useState([]);
  const [isPlaying, setIsPlaying] = useState(false);
  const [volume, setVolume] = useState(1);
  const [progress, setProgress] = useState(0);
  const [duration, setDuration] = useState(0);
  const [activePreset, setActivePreset] = useState('flat');
  const [eqVals, setEqVals] = useState(EQ_PRESETS.flat);
  
  // Categorized local library
  const [categorizedLibrary, setCategorizedLibrary] = useState({
    all: [],
    genres: {},
    artists: {}
  });
  const [isParsingLibrary, setIsParsingLibrary] = useState(false);
  const [metadataScanStatus, setMetadataScanStatus] = useState('');

  // Multi-folder library state
  const [folders, setFolders] = useState([]);
  // folders: [{ id, name, dirHandle, files: File[], needsPermission: bool }]

  // Backward-compatible derived state
  const localAudioFiles = folders.flatMap(f => f.files || []);
  const localDirHandle = folders.length > 0 ? folders[0].dirHandle : null;

  // Setters for backward compat (used by FolderBrowser)
  const setLocalAudioFiles = (files) => {
    // Legacy: set files on the first folder or create an anonymous one
    setFolders(prev => {
      if (prev.length === 0) return prev;
      const updated = [...prev];
      updated[0] = { ...updated[0], files };
      return updated;
    });
  };
  const setLocalDirHandle = (handle) => {
    // Legacy: update the first folder's handle
    setFolders(prev => {
      if (prev.length === 0) return [{ id: Date.now().toString(), name: handle?.name || 'Music', dirHandle: handle, files: [], needsPermission: false }];
      const updated = [...prev];
      updated[0] = { ...updated[0], dirHandle: handle, name: handle?.name || updated[0].name };
      return updated;
    });
  };

  const [playQueue, setPlayQueue] = useState([]);
  const [queueIndex, setQueueIndex] = useState(-1);
  const [isQueueOpen, setIsQueueOpen] = useState(false);
  const [playlistRunId, setPlaylistRunId] = useState(0);
  const crossfadeEnabled = settings.crossfadeEnabled ?? true;
  const crossfadeDuration = settings.crossfadeDuration ?? 5;
  const setCrossfadeEnabled = (val) => updateSetting('crossfadeEnabled', val);
  const setCrossfadeDuration = (val) => updateSetting('crossfadeDuration', val);
  const [isShuffle, setIsShuffle] = useState(false);
  const [repeatMode, setRepeatMode] = useState('off'); // 'off', 'all', 'one'

  // Listen Together
  const [roomCode, setRoomCode] = useState(null);
  const [isHosting, setIsHosting] = useState(false);
  const [roomSettings, setRoomSettings] = useState({
    permission: 'code',
    allowQueueControl: true,
    showNowPlaying: true,
  });
  const roomUnsub = useRef(null);

  // Play counts (in-memory for smart playlists)
  const [playCounts, setPlayCounts] = useState({});

  const [likedTracks, setLikedTracks] = useState(loadLikedTracks);
  const [metadataOverrides, setMetadataOverrides] = useState(loadMetadataOverrides);

  const primaryAudioRef = useRef(new Audio());
  const secondaryAudioRef = useRef(new Audio());
  const audioRef = useRef(primaryAudioRef.current);
  const activeAudioSlotRef = useRef('primary');
  const audioCtxRef = useRef(null);
  const filtersRef = useRef([]);
  const primarySourceRef = useRef(null);
  const secondarySourceRef = useRef(null);
  const primaryGainRef = useRef(null);
  const secondaryGainRef = useRef(null);
  const masterGainRef = useRef(null);
  const qualityLowShelfRef = useRef(null);
  const qualityHighShelfRef = useRef(null);
  const qualityLowPassRef = useRef(null);
  const normalizationCompressorRef = useRef(null);
  const normalizationGainRef = useRef(null);
  const monoNodeRef = useRef(null);
  const analyserRef = useRef(null);
  const crossfadeFrameRef = useRef(null);
  const isTransitioningRef = useRef(false);
  const transitionRef = useRef(null);
  const preloadedTrackUrlRef = useRef(null);
  const notifiedTrackRef = useRef('');
  const pendingPlayCountsRef = useRef({});

  const getAudioBySlot = (slot) => (slot === 'primary' ? primaryAudioRef.current : secondaryAudioRef.current);
  const getActiveAudio = () => audioRef.current;
  const getIdleSlot = () => (activeAudioSlotRef.current === 'primary' ? 'secondary' : 'primary');
  const getIdleAudio = () => getAudioBySlot(getIdleSlot());
  const getSlotGain = (slot) => (slot === 'primary' ? primaryGainRef.current : secondaryGainRef.current);

  const setSlotGain = (slot, gainValue, rampSeconds = 0.02) => {
    const gainNode = getSlotGain(slot);
    const audio = getAudioBySlot(slot);

    if (gainNode && audioCtxRef.current) {
      const now = audioCtxRef.current.currentTime;
      gainNode.gain.cancelScheduledValues(now);
      gainNode.gain.setValueAtTime(gainNode.gain.value, now);
      if (rampSeconds <= 0.005) {
        gainNode.gain.setValueAtTime(gainValue, now);
      } else {
        gainNode.gain.setTargetAtTime(gainValue, now, rampSeconds);
      }
      audio.volume = 1;
      return;
    }

    audio.volume = Math.max(0, Math.min(1, gainValue * volume));
  };

  const setActiveAudioSlot = (slot) => {
    activeAudioSlotRef.current = slot;
    audioRef.current = getAudioBySlot(slot);
  };

  const setDefaultSlotMix = () => {
    const activeSlot = activeAudioSlotRef.current;
    const idleSlot = getIdleSlot();
    setSlotGain(activeSlot, 1);
    setSlotGain(idleSlot, 0);
  };

  const recordTrackCompletion = (track) => {
    if (!track) return;
    const title = track.title || track.name;
    if (!title) return;

    setPlayCounts(prev => ({
      ...prev,
      [title]: (prev[title] || 0) + 1
    }));

    if (user) {
      if (!pendingPlayCountsRef.current[title]) {
        pendingPlayCountsRef.current[title] = {
          count: 0,
          artist: track.artist || 'Unknown Artist'
        };
      }
      pendingPlayCountsRef.current[title].count += 1;
    }
  };

  const recordRecentTrack = (track) => {
    if (!track) return;
    const file = track?.file || track;
    const trackName = file?.name || track?.title || track?.name;
    if (trackName) {
      setRecentTracks(prev => {
        const filtered = prev.filter(t => (t?.name || t?.title) !== trackName);
        return [file, ...filtered].slice(0, 10);
      });
    }
  };

  const notifyTrack = (track) => {
    if (!track || !settings.desktopNotifications) return;
    const trackName = track.name || track.title;
    if (!trackName || notifiedTrackRef.current === trackName) return;

    notifiedTrackRef.current = trackName;
    const title = 'Now playing on Wavvy';
    const body = [track.title, track.artist].filter(Boolean).join(' - ');

    // 1. Try Electron native notification (async, best experience on Windows)
    if (window.wavvyElectron?.showNotification) {
      try {
        window.wavvyElectron.showNotification({ title, body });
        return; // Native path succeeded dispatch
      } catch (e) {
        console.warn('Electron notification dispatch failed, falling through to web:', e);
      }
    }

    // 2. Web Notification API fallback (works in Electron Chromium)
    if ('Notification' in window && Notification.permission === 'granted') {
      try {
        const notification = new Notification(title, {
          body,
          icon: '/icon.ico',
        });
        window.setTimeout(() => notification.close(), 4200);
      } catch (e) {
        console.warn('Web notification error:', e);
      }
    }
  };

  const buildTrackState = (track) => {
    const file = track?.file || track;
    const fallbackTitle = typeof file?.name === 'string' ? file.name.replace(/\.[^/.]+$/, "") : (track?.title || track?.name || "Unknown Track");
    const trackName = file?.name || track?.name || track?.title || "Unknown Track";

    return {
      title: track?.title || fallbackTitle,
      name: trackName,
      artist: track?.artist || UNKNOWN_ARTIST,
      album: track?.album || '',
      year: track?.year || '',
      genre: track?.genre || UNKNOWN_GENRE,
      musicBrainzId: track?.musicBrainzId || '',
      metadataConfidence: track?.metadataConfidence || 0,
      metadataSource: track?.metadataSource || '',
      coverArt: track?.coverArt || null,
      file
    };
  };

  const cancelQueuedTransition = (finalizeToNew = false) => {
    if (crossfadeFrameRef.current) {
      window.cancelAnimationFrame(crossfadeFrameRef.current);
      crossfadeFrameRef.current = null;
    }

    const trans = transitionRef.current;
    transitionRef.current = null;
    isTransitioningRef.current = false;
    preloadedTrackUrlRef.current = null;

    if (!trans) {
      getIdleAudio().pause();
      setDefaultSlotMix();
      return;
    }

    const { oldSlot, newSlot, oldAudio, newAudio, outgoingTrack, incomingTrack, outgoingQueueIndex } = trans;

    if (finalizeToNew) {
      oldAudio.pause();
      oldAudio.currentTime = 0;
      oldAudio.removeAttribute('src');

      setActiveAudioSlot(newSlot);
      setSlotGain(newSlot, 1, 0.005);
      setSlotGain(oldSlot, 0, 0.005);
      setProgress(newAudio.currentTime || 0);
      setDuration(newAudio.duration || 0);

      recordTrackCompletion(outgoingTrack);
      recordRecentTrack(incomingTrack);
      notifyTrack(incomingTrack);
    } else {
      newAudio.pause();
      newAudio.currentTime = 0;
      newAudio.removeAttribute('src');

      setActiveAudioSlot(oldSlot);
      setSlotGain(oldSlot, 1, 0.005);
      setSlotGain(newSlot, 0, 0.005);

      if (outgoingTrack) {
        setCurrentTrack(buildTrackState(outgoingTrack));
        setQueueIndex(outgoingQueueIndex);
      }
      setProgress(oldAudio.currentTime || 0);
      setDuration(oldAudio.duration || 0);
    }
  };

  const syncRoomTrack = async (track, playing = true, progressTime = 0) => {
    if (!isHosting || !roomCode) return;

    const file = track?.file || track;
    const trackName = file?.name || track?.title || track?.name || '';
    try {
      await supabase.from('rooms').update({
        track_name: settings.showNowPlaying ? trackName : '',
        is_playing: playing,
        progress_ms: progressTime * 1000,
        allow_queue_control: settings.allowRoomQueueControl,
        show_now_playing: settings.showNowPlaying,
        last_update: new Date().toISOString()
      }).eq('code', roomCode);
    } catch (e) {
      console.error(e);
    }
  };

  const canControlPlayback = () => !roomCode || isHosting || roomSettings.allowQueueControl;

  const applyAudioProcessingSettings = () => {
    const ctx = audioCtxRef.current;
    if (!ctx) return;

    const qualityProfiles = {
      original: { lowShelf: 0, highShelf: 0, lowPass: 22000 },
      studio: { lowShelf: 0.8, highShelf: 1.7, lowPass: 22000 },
      warm: { lowShelf: 1.6, highShelf: -0.7, lowPass: 19000 },
      soft: { lowShelf: 0, highShelf: -1.2, lowPass: 15000 },
    };
    const profile = qualityProfiles[settings.audioQuality] || qualityProfiles.original;
    const now = ctx.currentTime;

    if (qualityLowShelfRef.current) {
      qualityLowShelfRef.current.gain.setTargetAtTime(profile.lowShelf, now, 0.08);
    }
    if (qualityHighShelfRef.current) {
      qualityHighShelfRef.current.gain.setTargetAtTime(profile.highShelf, now, 0.08);
    }
    if (qualityLowPassRef.current) {
      qualityLowPassRef.current.frequency.setTargetAtTime(profile.lowPass, now, 0.08);
    }
    if (normalizationCompressorRef.current && normalizationGainRef.current) {
      const compressor = normalizationCompressorRef.current;
      compressor.threshold.setTargetAtTime(settings.volumeNormalization ? -22 : 0, now, 0.08);
      compressor.knee.setTargetAtTime(settings.volumeNormalization ? 24 : 0, now, 0.08);
      compressor.ratio.setTargetAtTime(settings.volumeNormalization ? 3.2 : 1, now, 0.08);
      compressor.attack.setTargetAtTime(0.012, now, 0.08);
      compressor.release.setTargetAtTime(settings.volumeNormalization ? 0.22 : 0.05, now, 0.08);
      normalizationGainRef.current.gain.setTargetAtTime(settings.volumeNormalization ? 1.08 : 1, now, 0.08);
    }
    if (monoNodeRef.current) {
      monoNodeRef.current.channelCountMode = 'explicit';
      monoNodeRef.current.channelInterpretation = 'speakers';
      monoNodeRef.current.channelCount = settings.monoAudio ? 1 : 2;
    }
    if (masterGainRef.current) {
      masterGainRef.current.gain.setTargetAtTime(volume, now, 0.02);
    }
  };

  const resolveNextQueueIndex = () => {
    if (playQueue.length === 0) return -1;

    if (isShuffle) {
      return Math.floor(Math.random() * playQueue.length);
    }

    const nextIdx = queueIndex + 1;
    if (nextIdx < playQueue.length) return nextIdx;
    return repeatMode === 'all' ? 0 : -1;
  };

  const preloadNextTrack = (nextIdx) => {
    if (nextIdx < 0 || !playQueue[nextIdx] || isTransitioningRef.current) return;
    const nextTrack = playQueue[nextIdx];
    const nextUrl = getTrackAudioUrl(nextTrack);
    if (!nextUrl || preloadedTrackUrlRef.current === nextUrl) return;

    const idleAudio = getIdleAudio();
    const idleSlot = getIdleSlot();

    setSlotGain(idleSlot, 0, 0.001);
    idleAudio.pause();
    idleAudio.src = nextUrl;
    idleAudio.preload = 'auto';
    idleAudio.currentTime = 0;
    idleAudio.load();
    preloadedTrackUrlRef.current = nextUrl;
  };

  const startQueueTransition = async (nextIdx, fadeSeconds) => {
    if (nextIdx < 0 || !playQueue[nextIdx] || isTransitioningRef.current) return;

    const oldSlot = activeAudioSlotRef.current;
    const oldAudio = getActiveAudio();
    const newSlot = getIdleSlot();
    const newAudio = getIdleAudio();
    const outgoingTrack = playQueue[queueIndex] || currentTrack;
    const nextTrack = playQueue[nextIdx];
    const nextUrl = getTrackAudioUrl(nextTrack);

    isTransitioningRef.current = true;

    // Use preloaded audio if already buffered for true 0ms latency
    if (preloadedTrackUrlRef.current !== nextUrl || newAudio.src !== nextUrl) {
      newAudio.pause();
      newAudio.src = nextUrl;
      newAudio.currentTime = 0;
      newAudio.load();
    } else {
      newAudio.currentTime = 0;
    }
    preloadedTrackUrlRef.current = null;
    setSlotGain(newSlot, 0, 0.001);

    const outgoingQueueIndex = queueIndex;
    const nextTrackState = buildTrackState(nextTrack);

    transitionRef.current = {
      oldSlot,
      newSlot,
      oldAudio,
      newAudio,
      outgoingTrack,
      incomingTrack: nextTrack,
      outgoingQueueIndex,
      incomingQueueIndex: nextIdx,
      startTime: 0,
      fadeSeconds,
      isPaused: false,
      elapsedBeforePause: 0,
    };

    try {
      await newAudio.play();
    } catch (error) {
      console.error("Queued playback failed", error);
      newAudio.pause();
      newAudio.removeAttribute('src');
      setSlotGain(newSlot, 0, 0.005);
      setSlotGain(oldSlot, 1, 0.005);
      isTransitioningRef.current = false;
      transitionRef.current = null;
      return;
    }

    if (!isTransitioningRef.current || !transitionRef.current) {
      newAudio.pause();
      newAudio.removeAttribute('src');
      return;
    }

    setQueueIndex(nextIdx);
    setCurrentTrack(nextTrackState);
    setCurrentContextName(currentContextName);
    setCurrentContextId(currentContextId);
    await syncRoomTrack(nextTrack, true, 0);

    // Clamp fade duration to the actual remaining time on old audio to prevent abrupt cutoffs
    const remainingOldTime = oldAudio.duration ? Math.max(0.1, oldAudio.duration - oldAudio.currentTime) : fadeSeconds;
    const safeFadeSeconds = Math.max(0.08, Math.min(fadeSeconds, remainingOldTime));

    const startTime = performance.now();
    transitionRef.current.startTime = startTime;
    transitionRef.current.fadeSeconds = safeFadeSeconds;

    const fade = (timestamp) => {
      if (!isTransitioningRef.current || !transitionRef.current) return;

      const trans = transitionRef.current;
      if (trans.isPaused) return;

      const elapsed = (timestamp - trans.startTime) / 1000;
      const t = Math.min(1, Math.max(0, elapsed / safeFadeSeconds));

      // EQUAL-POWER CROSSFADE:
      // cos(t * pi/2) for outgoing, sin(t * pi/2) for incoming
      // cos^2 + sin^2 = 1.0 (constant 0 dB acoustic power, NO volume dip!)
      const angle = t * 0.5 * Math.PI;
      const gainOld = Math.cos(angle);
      const gainNew = Math.sin(angle);

      setSlotGain(oldSlot, gainOld, 0.001);
      setSlotGain(newSlot, gainNew, 0.001);

      if (t < 1) {
        crossfadeFrameRef.current = window.requestAnimationFrame(fade);
        return;
      }

      // --- Fade complete ---
      oldAudio.pause();
      oldAudio.currentTime = 0;
      oldAudio.removeAttribute('src');

      setActiveAudioSlot(newSlot);
      setSlotGain(newSlot, 1, 0.005);
      setSlotGain(oldSlot, 0, 0.005);
      setProgress(newAudio.currentTime || 0);
      setDuration(newAudio.duration || 0);

      isTransitioningRef.current = false;
      crossfadeFrameRef.current = null;
      transitionRef.current = null;

      recordTrackCompletion(outgoingTrack);
      recordRecentTrack(nextTrack);
      notifyTrack(nextTrack);
    };

    crossfadeFrameRef.current = window.requestAnimationFrame(fade);
  };

  useEffect(() => {
    const primaryAudio = primaryAudioRef.current;
    const secondaryAudio = secondaryAudioRef.current;
    primaryAudio.preload = 'auto';
    secondaryAudio.preload = 'auto';

    const initWebAudio = () => {
      if (audioCtxRef.current) return;

      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      const ctx = new AudioContextClass({
        latencyHint: settings.audioQuality === 'soft' ? 'interactive' : 'playback',
      });
      audioCtxRef.current = ctx;

      const primarySource = ctx.createMediaElementSource(primaryAudio);
      const secondarySource = ctx.createMediaElementSource(secondaryAudio);
      const primaryGain = ctx.createGain();
      const secondaryGain = ctx.createGain();
      const inputGain = ctx.createGain();
      const qualityLowShelf = ctx.createBiquadFilter();
      const qualityHighShelf = ctx.createBiquadFilter();
      const qualityLowPass = ctx.createBiquadFilter();
      const normalizationCompressor = ctx.createDynamicsCompressor();
      const normalizationGain = ctx.createGain();
      const monoNode = ctx.createGain();
      const masterGain = ctx.createGain();
      masterGain.channelCount = 2;
      masterGain.channelCountMode = 'explicit';
      masterGain.channelInterpretation = 'speakers';
      const analyser = ctx.createAnalyser();

      qualityLowShelf.type = 'lowshelf';
      qualityLowShelf.frequency.value = 120;
      qualityHighShelf.type = 'highshelf';
      qualityHighShelf.frequency.value = 6500;
      qualityLowPass.type = 'lowpass';
      qualityLowPass.frequency.value = 22000;
      analyser.fftSize = 256;

      const frequencies = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000];
      const filters = frequencies.map((freq, i) => {
        const filter = ctx.createBiquadFilter();
        if (i === 0) filter.type = 'lowshelf';
        else if (i === frequencies.length - 1) filter.type = 'highshelf';
        else filter.type = 'peaking';
        filter.frequency.value = freq;
        if (filter.type === 'peaking') filter.Q.value = 1.0;
        return filter;
      });

      primarySource.connect(primaryGain);
      secondarySource.connect(secondaryGain);
      primaryGain.connect(inputGain);
      secondaryGain.connect(inputGain);
      inputGain.connect(qualityLowShelf);
      qualityLowShelf.connect(qualityHighShelf);
      qualityHighShelf.connect(qualityLowPass);
      qualityLowPass.connect(filters[0]);
      for (let i = 0; i < filters.length - 1; i++) {
        filters[i].connect(filters[i + 1]);
      }
      filters[filters.length - 1].connect(normalizationCompressor);
      normalizationCompressor.connect(normalizationGain);
      normalizationGain.connect(monoNode);
      monoNode.connect(analyser);
      analyser.connect(masterGain);
      masterGain.connect(ctx.destination);

      primarySourceRef.current = primarySource;
      secondarySourceRef.current = secondarySource;
      primaryGainRef.current = primaryGain;
      secondaryGainRef.current = secondaryGain;
      qualityLowShelfRef.current = qualityLowShelf;
      qualityHighShelfRef.current = qualityHighShelf;
      qualityLowPassRef.current = qualityLowPass;
      normalizationCompressorRef.current = normalizationCompressor;
      normalizationGainRef.current = normalizationGain;
      monoNodeRef.current = monoNode;
      masterGainRef.current = masterGain;
      analyserRef.current = analyser;
      filtersRef.current = filters;

      primaryAudio.volume = 1;
      secondaryAudio.volume = 1;
      setDefaultSlotMix();
      applyEqValues(eqVals.vals);
      applyAudioProcessingSettings();
    };

    primaryAudio.addEventListener('play', initWebAudio);
    secondaryAudio.addEventListener('play', initWebAudio);

    return () => {
      primaryAudio.removeEventListener('play', initWebAudio);
      secondaryAudio.removeEventListener('play', initWebAudio);
    };
  }, [settings.audioQuality, settings.monoAudio, settings.volumeNormalization, volume, eqVals]);

  useEffect(() => {
    applyAudioProcessingSettings();
  }, [settings.audioQuality, settings.monoAudio, settings.volumeNormalization, volume]);

  useEffect(() => {
    const handleTimeUpdate = (e) => {
      const audio = e.target;

      if (isTransitioningRef.current && transitionRef.current) {
        // During transition, report the progress of incoming audio so UI moves forward smoothly from 0
        if (audio === transitionRef.current.newAudio) {
          setProgress(audio.currentTime || 0);
          if (audio.duration && !isNaN(audio.duration)) {
            setDuration(audio.duration);
          }
        }
        return;
      }

      if (audio !== getActiveAudio()) return;

      setProgress(audio.currentTime || 0);
      if (!audio.duration || repeatMode === 'one' || isTransitioningRef.current) return;

      const nextIdx = resolveNextQueueIndex();
      if (nextIdx < 0) return;

      const remaining = audio.duration - audio.currentTime;

      // 1. Pre-load next track into idle audio element in advance
      // This buffers the audio stream so gapless transitions or crossfades start with 0ms latency!
      const preloadThreshold = Math.max(8, (crossfadeEnabled ? crossfadeDuration : 0) + 4);
      if (remaining <= preloadThreshold && !isTransitioningRef.current && (crossfadeEnabled || settings.gaplessPlayback)) {
        preloadNextTrack(nextIdx);
      }

      // 2. Crossfade trigger (when crossfade is active and duration > 0)
      if (crossfadeEnabled && crossfadeDuration > 0 && audio.currentTime > 1 && remaining <= crossfadeDuration && remaining > 0.08) {
        const targetFade = Math.min(crossfadeDuration, Math.max(0.2, remaining), audio.duration * 0.5);
        startQueueTransition(nextIdx, targetFade);
        return;
      }

      // 3. Gapless playback trigger (when crossfade is disabled or 0, but gapless is enabled)
      // Uses a 0.04s (40ms) micro anti-click transition with pre-buffered audio for true seamless 0ms gap
      if ((!crossfadeEnabled || crossfadeDuration === 0) && settings.gaplessPlayback && remaining <= 0.20 && remaining > 0) {
        startQueueTransition(nextIdx, 0.04);
      }
    };

    const handleLoadedMetadata = (e) => {
      const audio = e.target;
      if (audio === getActiveAudio() && !isTransitioningRef.current) {
        setDuration(audio.duration || 0);
      }
    };

    const primaryAudio = primaryAudioRef.current;
    const secondaryAudio = secondaryAudioRef.current;

    primaryAudio.addEventListener('timeupdate', handleTimeUpdate);
    primaryAudio.addEventListener('loadedmetadata', handleLoadedMetadata);
    secondaryAudio.addEventListener('timeupdate', handleTimeUpdate);
    secondaryAudio.addEventListener('loadedmetadata', handleLoadedMetadata);

    return () => {
      primaryAudio.removeEventListener('timeupdate', handleTimeUpdate);
      primaryAudio.removeEventListener('loadedmetadata', handleLoadedMetadata);
      secondaryAudio.removeEventListener('timeupdate', handleTimeUpdate);
      secondaryAudio.removeEventListener('loadedmetadata', handleLoadedMetadata);
    };
  }, [
    currentTrack,
    playQueue,
    queueIndex,
    repeatMode,
    isShuffle,
    crossfadeEnabled,
    crossfadeDuration,
    settings.gaplessPlayback,
  ]);

  useEffect(() => {
    const handleEnded = (e) => {
      const audio = e.target;
      if (audio !== getActiveAudio() || isTransitioningRef.current) return;

      if (currentTrack) {
        recordTrackCompletion(currentTrack);
      }

      if (repeatMode === 'one') {
        audio.currentTime = 0;
        audio.play().catch(e => console.error(e));
      } else {
        const nextIdx = resolveNextQueueIndex();
        // If gapless is enabled and next track was preloaded, transition instantly with 0ms gap!
        if (settings.gaplessPlayback && nextIdx >= 0 && preloadedTrackUrlRef.current) {
          startQueueTransition(nextIdx, 0.04);
        } else {
          skipNext();
        }
      }
    };

    const primaryAudio = primaryAudioRef.current;
    const secondaryAudio = secondaryAudioRef.current;

    primaryAudio.addEventListener('ended', handleEnded);
    secondaryAudio.addEventListener('ended', handleEnded);
    
    return () => {
      primaryAudio.removeEventListener('ended', handleEnded);
      secondaryAudio.removeEventListener('ended', handleEnded);
    };
  }, [currentTrack, repeatMode, queueIndex, playQueue, isShuffle, user?.uid]);

  // Sync pending play counts to Firebase periodically
  useEffect(() => {
    const syncPlayCounts = async () => {
      if (!user || Object.keys(pendingPlayCountsRef.current).length === 0) return;

      try {
        const updates = { ...pendingPlayCountsRef.current };
        pendingPlayCountsRef.current = {}; // clear pending

        const promises = Object.entries(updates).map(async ([title, data]) => {
          const { data: existing } = await supabase
            .from('play_counts')
            .select('id, count')
            .eq('user_uid', user.uid)
            .eq('song_title', title)
            .maybeSingle();
            
          if (existing) {
            return supabase.from('play_counts').update({
              count: existing.count + data.count,
              last_played: new Date().toISOString(),
              artist: data.artist
            }).eq('id', existing.id);
          } else {
            return supabase.from('play_counts').insert({
              user_uid: user.uid,
              song_title: title,
              count: data.count,
              last_played: new Date().toISOString(),
              artist: data.artist
            });
          }
        });

        await Promise.all(promises);
        console.log('Synced batched play counts to Supabase');
      } catch (error) {
        console.error('Error syncing play counts batch:', error);
      }
    };

    const intervalId = setInterval(syncPlayCounts, 5 * 60 * 1000); // 5 minutes
    
    const handleUnload = () => {
      syncPlayCounts();
    };
    window.addEventListener('beforeunload', handleUnload);

    return () => {
      clearInterval(intervalId);
      window.removeEventListener('beforeunload', handleUnload);
      syncPlayCounts();
    };
  }, [user]);

  // Persist parsed library cache to IndexedDB after categorization
  const saveCachedLibrary = async (library) => {
    try {
      const cacheable = library.all.map(t => ({
        title: t.title, artist: t.artist, genre: t.genre,
        album: t.album, year: t.year, originalName: t.originalName,
        folderId: t.folderId || null,
      }));
      await idbSet(LIBRARY_CACHE_KEY, cacheable);
    } catch (e) { console.warn('Failed to cache library:', e); }
  };

  // Add a new folder to the library
  const addFolder = async (dirHandle, files) => {
    const id = Date.now().toString();
    
    // Tag all files/tracks with this folder's ID
    if (files && files.length > 0) {
      files.forEach(f => {
        f.folderId = id;
      });
    }

    const folder = { id, name: dirHandle.name || 'Music', dirHandle, files, needsPermission: false };
    setFolders(prev => {
      // Prevent adding duplicate folder by name
      if (prev.some(f => f.name === folder.name)) {
        // Replace existing folder with same name
        return prev.map(f => f.name === folder.name ? folder : f);
      }
      return [...prev, folder];
    });
    // Persist handle to IndexedDB
    await idbSet(FOLDERS_KEY_PREFIX + id, { id, name: dirHandle.name, dirHandle });
    return folder;
  };

  // Remove a folder from the library
  const removeFolder = async (folderId) => {
    setFolders(prev => prev.filter(f => f.id !== folderId));
    await idbDel(FOLDERS_KEY_PREFIX + folderId);
  };

  // Persistent Library Auto-loader (multi-folder)
  useEffect(() => {
    const loadPersistentLibrary = async () => {
      try {
        if (isElectron()) {
          // Check for fresh install to completely wipe old data
          const fresh = await window.wavvyElectron.isFreshInstall();
          if (fresh) {
            // 1. Wipe IndexedDB (playlists, library cache, etc.)
            await idbClear();
            
            // 2. Wipe LocalStorage (skip auth flag, metadata overrides, etc.)
            localStorage.clear();
            
            // 3. Force sign out from Firebase unconditionally
            try {
              await auth.signOut();
            } catch (e) {
              console.error('Sign out failed', e);
            }
            
            // Force page reload to reset all React state
            window.location.reload();
            return;
          } else {
            // Load metadata overrides from native store
            const nativeOverrides = await window.wavvyElectron.getMetadataOverrides();
            if (nativeOverrides && Object.keys(nativeOverrides).length > 0) {
              setMetadataOverrides((prev) => {
                const merged = { ...prev, ...nativeOverrides };
                localStorage.setItem(METADATA_OVERRIDES_KEY, JSON.stringify(merged));
                return merged;
              });
            }
          }
        }

        // 1. Load cached library immediately for instant display
        const cached = await get(LIBRARY_CACHE_KEY);
        if (cached && cached.length > 0) {
          // Build a display-only library from cache (no File objects yet)
          setCategorizedLibrary(buildLibrary(cached.map(t => applyMetadataOverride(t))));
        }

        // 2. Restore all saved folder handles from IndexedDB
        const allKeys = await idbKeys();
        const folderKeys = allKeys.filter(k => typeof k === 'string' && k.startsWith(FOLDERS_KEY_PREFIX));
        const restoredFolders = [];
        let allAppTracks = []; // For Electron

        for (const key of folderKeys) {
          const saved = await get(key);
          if (!saved?.dirHandle) continue;
          const handle = saved.dirHandle;
          let files = [];
          let needsPermission = true;

          if (isElectron()) {
            needsPermission = false;
            try {
              const rawTracks = await window.wavvyElectron.rescanFolder(handle.path);
              if (rawTracks && rawTracks.length > 0) {
                const appTracks = rawTracks.map(electronTrackToAppTrack);
                appTracks.forEach(t => t.folderId = saved.id);
                files = appTracks; // Electron stores appTracks in folder.files
                allAppTracks.push(...appTracks);
              }
            } catch (e) {
              console.warn(`Could not restore Electron folder "${saved.name}":`, e);
            }
          } else {
            try {
              const permission = await handle.queryPermission({ mode: 'read' });
              if (permission === 'granted') {
                needsPermission = false;
                for await (const entry of handle.values()) {
                  if (entry.kind === 'file' && /\.(mp3|wav|flac|ogg|m4a|aac|wma)$/i.test(entry.name)) {
                    const file = await entry.getFile();
                    file.folderId = saved.id;
                    files.push(file);
                  }
                }
              }
            } catch (e) {
              console.warn(`Could not restore folder "${saved.name}":`, e);
            }
          }

          restoredFolders.push({ id: saved.id, name: saved.name, dirHandle: handle, files, needsPermission });
        }

        // Legacy: also check for old single-folder handle
        if (restoredFolders.length === 0) {
          if (isElectron()) {
            const savedPath = await window.wavvyElectron.getSavedFolderPath();
            if (savedPath) {
              const handle = { name: savedPath, path: savedPath };
              const id = 'legacy-' + Date.now();
              const rawTracks = await window.wavvyElectron.rescanFolder(savedPath);
              const appTracks = rawTracks ? rawTracks.map(electronTrackToAppTrack) : [];
              restoredFolders.push({ id, name: savedPath, dirHandle: handle, files: appTracks, needsPermission: false });
              allAppTracks.push(...appTracks);
              await idbSet(FOLDERS_KEY_PREFIX + id, { id, name: savedPath, dirHandle: handle });
            }
          } else {
            const legacyHandle = await get('wavvyDirHandle');
            if (legacyHandle) {
              let files = [];
              let needsPermission = true;
              try {
                const permission = await legacyHandle.queryPermission({ mode: 'read' });
                if (permission === 'granted') {
                  needsPermission = false;
                  for await (const entry of legacyHandle.values()) {
                    if (entry.kind === 'file' && /\.(mp3|wav|flac|ogg|m4a|aac|wma)$/i.test(entry.name)) {
                      const file = await entry.getFile();
                      files.push(file);
                    }
                  }
                }
              } catch (e) { console.warn('Legacy folder restore failed:', e); }
              const legacyId = 'legacy-' + Date.now();
              restoredFolders.push({ id: legacyId, name: legacyHandle.name, dirHandle: legacyHandle, files, needsPermission });
              // Migrate to new format
              await idbSet(FOLDERS_KEY_PREFIX + legacyId, { id: legacyId, name: legacyHandle.name, dirHandle: legacyHandle });
            }
          }
        }

        if (restoredFolders.length > 0) {
          setFolders(restoredFolders);
          if (isElectron()) {
            if (allAppTracks.length > 0) {
              setElectronLibraryDirect(allAppTracks);
            }
          } else {
            // Parse files from all granted folders
            const allFiles = restoredFolders.flatMap(f => f.files);
            if (allFiles.length > 0) {
              parseAndCategorizeFiles(allFiles);
            }
          }
        }
      } catch (err) {
        console.warn('Persistent library load failed:', err);
      }
    };
    loadPersistentLibrary();
  }, []);

  useEffect(() => {
    if (masterGainRef.current && audioCtxRef.current) {
      masterGainRef.current.gain.setTargetAtTime(volume, audioCtxRef.current.currentTime, 0.02);
      return;
    }

    getActiveAudio().volume = volume;
    if (!isTransitioningRef.current) {
      getIdleAudio().volume = 0;
    }
  }, [volume]);

  useEffect(() => {
    if (isPlaying) {
      audioCtxRef.current?.resume?.().catch(console.error);
      getActiveAudio().play().catch(e => console.error("Playback failed", e));

      if (isTransitioningRef.current && transitionRef.current) {
        const trans = transitionRef.current;
        getIdleAudio().play().catch(e => console.error("Idle audio resume failed", e));

        if (trans.isPaused) {
          trans.isPaused = false;
          trans.startTime = performance.now() - trans.elapsedBeforePause;

          const safeFadeSeconds = trans.fadeSeconds;
          const oldSlot = trans.oldSlot;
          const newSlot = trans.newSlot;
          const oldAudio = trans.oldAudio;
          const newAudio = trans.newAudio;
          const outgoingTrack = trans.outgoingTrack;
          const nextTrack = trans.incomingTrack;

          const resumeFade = (timestamp) => {
            if (!isTransitioningRef.current || !transitionRef.current) return;
            const currentTrans = transitionRef.current;
            if (currentTrans.isPaused) return;

            const elapsed = (timestamp - currentTrans.startTime) / 1000;
            const t = Math.min(1, Math.max(0, elapsed / safeFadeSeconds));

            const angle = t * 0.5 * Math.PI;
            setSlotGain(oldSlot, Math.cos(angle), 0.001);
            setSlotGain(newSlot, Math.sin(angle), 0.001);

            if (t < 1) {
              crossfadeFrameRef.current = window.requestAnimationFrame(resumeFade);
              return;
            }

            oldAudio.pause();
            oldAudio.currentTime = 0;
            oldAudio.removeAttribute('src');

            setActiveAudioSlot(newSlot);
            setSlotGain(newSlot, 1, 0.005);
            setSlotGain(oldSlot, 0, 0.005);
            setProgress(newAudio.currentTime || 0);
            setDuration(newAudio.duration || 0);

            isTransitioningRef.current = false;
            crossfadeFrameRef.current = null;
            transitionRef.current = null;

            recordTrackCompletion(outgoingTrack);
            recordRecentTrack(nextTrack);
            notifyTrack(nextTrack);
          };

          crossfadeFrameRef.current = window.requestAnimationFrame(resumeFade);
        }
      }
    } else {
      primaryAudioRef.current.pause();
      secondaryAudioRef.current.pause();

      if (isTransitioningRef.current && transitionRef.current) {
        if (crossfadeFrameRef.current) {
          window.cancelAnimationFrame(crossfadeFrameRef.current);
          crossfadeFrameRef.current = null;
        }
        transitionRef.current.isPaused = true;
        transitionRef.current.elapsedBeforePause = performance.now() - transitionRef.current.startTime;
      }
    }
  }, [isPlaying]);

  // Fetch saved preset from Supabase when user logs in
  useEffect(() => {
    const fetchSettings = async () => {
      if (!user) return;
      try {
        const { data } = await supabase.from('profiles').select('eq_preset, custom_eq').eq('id', user.uid).maybeSingle();
        if (data && data.eq_preset) {
          const savedPreset = data.eq_preset;
          setActivePreset(savedPreset);
          const vals = savedPreset === 'custom' && data.custom_eq ? data.custom_eq : (EQ_PRESETS[savedPreset] || EQ_PRESETS.flat);
          setEqVals(vals);
          applyEqValues(vals.vals ? vals.vals : vals);
        }
      } catch (err) {
        console.error("Error fetching settings:", err);
      }
    };
    fetchSettings();
  }, [user]);

  const applyEqValues = (valsArray) => {
    const filters = filtersRef.current;
    if (Array.isArray(filters) && Array.isArray(valsArray)) {
      filters.forEach((filter, i) => {
        if (valsArray[i] !== undefined) {
          filter.gain.value = valsArray[i];
        }
      });
    }
  };

  const changePreset = async (presetKey) => {
    setActivePreset(presetKey);
    const preset = EQ_PRESETS[presetKey];
    setEqVals(preset);
    applyEqValues(preset.vals);

    // Save to Supabase if logged in
    if (user) {
      try {
        await supabase.from('profiles').update({ eq_preset: presetKey }).eq('id', user.uid);
      } catch (err) {
        console.error("Error saving preset:", err);
      }
    }
  };

  const updateCustomEq = async (newValsArray) => {
    setActivePreset('custom');
    const newEqObj = { name: 'Custom Profile', vals: newValsArray };
    setEqVals(newEqObj);
    applyEqValues(newValsArray);

    // Save to Supabase if logged in
    if (user) {
      try {
        await supabase.from('profiles').update({ eq_preset: 'custom', custom_eq: newEqObj }).eq('id', user.uid);
      } catch (err) {
        console.error("Error saving custom EQ:", err);
      }
    }
  };

  const buildLibrary = (tracks) => {
    const library = {
      all: [],
      rawAll: tracks, // Complete list of all physical files across all folders
      genres: {},
      artists: {}
    };

    // Sort so primary folders come before Downloads folder, ensuring primary file paths are kept in .all
    const sortedTracks = [...tracks].sort((a, b) => {
      const aIsDownload = (a.filePath || a.file?.path || a.file?._electronPath || '').toLowerCase().includes('downloads');
      const bIsDownload = (b.filePath || b.file?.path || b.file?._electronPath || '').toLowerCase().includes('downloads');
      if (aIsDownload && !bIsDownload) return 1;
      if (!aIsDownload && bIsDownload) return -1;
      return 0;
    });

    const seenTrackKeys = new Set();

    sortedTracks.forEach((track) => {
      const cleanTitle = (track.title || track.name || '').trim().toLowerCase();
      const cleanArtist = (track.artist || UNKNOWN_ARTIST).trim().toLowerCase();
      
      const dedupKey = cleanTitle && cleanArtist && cleanArtist !== UNKNOWN_ARTIST.toLowerCase()
        ? `${cleanArtist}:::${cleanTitle}`
        : `${track.size || 0}:::${cleanTitle || track.originalName || track.name}`;

      if (seenTrackKeys.has(dedupKey)) {
        return;
      }
      seenTrackKeys.add(dedupKey);

      library.all.push(track);

      const genre = normalizeGenreLabel(track.genre);
      if (!library.genres[genre]) library.genres[genre] = [];
      library.genres[genre].push(track);

      const artist = track.artist || UNKNOWN_ARTIST;
      if (!library.artists[artist]) library.artists[artist] = [];
      library.artists[artist].push(track);
    });

    return library;
  };

  const applyMetadataOverride = (track) => {
    const key = track.originalName || track.file?.name || track.name;
    const override = key ? metadataOverrides[key] : null;
    if (!override) return track;
    return {
      ...track,
      title: firstTextValue(override.title, track.title),
      genre: normalizeGenreLabel(override.genre || track.genre),
      artist: firstTextValue(override.artist, track.artist, UNKNOWN_ARTIST),
    };
  };

  const parseAndCategorizeFiles = async (files) => {
    setIsParsingLibrary(true);
    setMetadataScanStatus('Reading local audio tags...');

    try {
      const parsedTracks = [];
      let musicMetadata = null;

      for (const item of files) {
        if (!item) continue;

        // If it is already a parsed appTrack with audio file, keep it with any overrides!
        if (item.file && item.title && (item.artist !== undefined || item.genre !== undefined)) {
          parsedTracks.push(applyMetadataOverride(item));
          continue;
        }

        const file = item?.file || item;
        const fileName = file?.name || item?.originalName || item?.name || item?.title || 'Unknown Track';
        let genre = UNKNOWN_GENRE;
        let artist = UNKNOWN_ARTIST;
        let title = fileName.replace(/\.[^/.]+$/, '');
        let album = '';
        let year = '';
        let duration = 0;
        let coverArt = null;

        try {
          if (!musicMetadata) {
            musicMetadata = await import('music-metadata-browser');
          }

          let metadata = null;
          if (file instanceof Blob) {
            metadata = await musicMetadata.parseBlob(file);
          } else if (typeof file?.arrayBuffer === 'function') {
            try {
              const arrayBuffer = await file.arrayBuffer();
              metadata = await musicMetadata.parseBuffer(
                new Uint8Array(arrayBuffer),
                {
                  mimeType: file.type || 'audio/mpeg',
                  size: file.size,
                  path: fileName,
                },
                { duration: false }
              );
            } catch (bufErr) {
              console.warn(`parseBuffer failed for ${fileName}`, bufErr);
            }
          }

          if (metadata) {
            duration = metadata.format?.duration || 0;
            const nativeTags = metadata.native || {};
            genre = firstTextValue(
              metadata.common?.genre && metadata.common.genre.length > 0 ? metadata.common.genre[0] : '',
              findNativeTextValue(nativeTags, GENRE_TAG_IDS),
              genre
            );
            genre = normalizeGenreLabel(genre);
            artist = firstTextValue(
              metadata.common?.artist,
              metadata.common?.artists,
              metadata.common?.albumartist,
              metadata.common?.albumArtist,
              metadata.common?.composer,
              findNativeTextValue(nativeTags, ARTIST_TAG_IDS),
              artist
            );
            title = firstTextValue(metadata.common?.title, findNativeTextValue(nativeTags, TITLE_TAG_IDS), title);
            album = firstTextValue(metadata.common?.album, findNativeTextValue(nativeTags, ALBUM_TAG_IDS), album);
            if (metadata.common?.year) {
              year = String(metadata.common.year);
            } else if (metadata.common?.date) {
              year = String(metadata.common.date).slice(0, 4);
            }
            if (metadata.common?.picture && metadata.common.picture.length > 0) {
              const picture = metadata.common.picture[0];
              const blob = new Blob([picture.data], { type: picture.format });
              coverArt = URL.createObjectURL(blob);
            }
          }
        } catch (err) {
          console.warn(`Could not parse metadata for ${fileName}`, err);
        }

        const parsedTrack = {
          file,
          title,
          genre,
          artist,
          album,
          year,
          duration,
          originalName: fileName,
          coverArt,
          folderId: item?.folderId || file?.folderId,
          size: file?.size || item?.size || 0,
        };
        parsedTracks.push(applyMetadataOverride(parsedTrack));
      }

      const library = buildLibrary(parsedTracks);
      setCategorizedLibrary(library);
      saveCachedLibrary(library);
    } catch (err) {
      console.error('Error during parseAndCategorizeFiles:', err);
    } finally {
      setMetadataScanStatus('');
      setIsParsingLibrary(false);
    }
  };

  const setTrackMetadataOverride = async (trackName, patch = {}) => {
    if (!trackName) return;
    const cleanedGenre = patch.genre == null ? undefined : normalizeGenreLabel(patch.genre);
    const cleanedArtist = patch.artist == null ? undefined : String(patch.artist || '').trim();
    const cleanedTitle = patch.title == null ? undefined : String(patch.title || '').trim();

    if (isElectron()) {
      const track = categorizedLibrary.all.find(t => (t.originalName || t.file?.name) === trackName);
      const targetPath = track?.filePath || track?.file?.path || track?.file?._electronPath;
      if (targetPath) {
        try {
          await window.wavvyElectron.writeTags(targetPath, {
            ...(cleanedTitle !== undefined ? { title: cleanedTitle } : {}),
            ...(cleanedArtist !== undefined ? { artist: cleanedArtist } : {}),
            ...(cleanedGenre !== undefined ? { genre: cleanedGenre } : {})
          });
        } catch (err) {
          console.error("Failed to write physical tags:", err);
        }
      }
    }

    setMetadataOverrides((prev) => {
      const next = { ...prev };
      const existing = next[trackName] || {};
      const merged = {
        ...existing,
        ...(cleanedGenre !== undefined ? { genre: cleanedGenre } : {}),
        ...(cleanedArtist !== undefined ? { artist: cleanedArtist || UNKNOWN_ARTIST } : {}),
        ...(cleanedTitle !== undefined ? { title: cleanedTitle } : {}),
      };

      if (!merged.genre && !merged.artist && !merged.title) {
        delete next[trackName];
      } else {
        next[trackName] = merged;
      }

      localStorage.setItem(METADATA_OVERRIDES_KEY, JSON.stringify(next));
      if (isElectron()) {
        window.wavvyElectron.setMetadataOverrides(next).catch(console.error);
      }
      return next;
    });

    setCategorizedLibrary((prev) => {
      const baseTracks = prev.rawAll || prev.all;
      const updatedTracks = baseTracks.map((track) => {
        if ((track.originalName || track.file?.name) !== trackName) return track;
        return {
          ...track,
          ...(cleanedGenre !== undefined ? { genre: cleanedGenre } : {}),
          ...(cleanedArtist !== undefined ? { artist: cleanedArtist || UNKNOWN_ARTIST } : {}),
          ...(cleanedTitle !== undefined ? { title: cleanedTitle || track.title } : {}),
        };
      });
      return buildLibrary(updatedTracks);
    });

    // Live Sync metadata changes to Google Drive if track exists on Drive
    if (user) {
      (async () => {
        try {
          const token = await getDriveToken(false, false);
          if (!token) return;

          const existingDriveFiles = await listDriveAudioFiles(token);
          if (!existingDriveFiles || existingDriveFiles.length === 0) return;

          const track = categorizedLibrary?.all?.find(t => (t.originalName || t.file?.name) === trackName);
          const extMatch = (trackName || '').match(/\.[^/.]+$/);
          const ext = extMatch ? extMatch[0] : '.mp3';

          const finalTitle = cleanedTitle !== undefined ? cleanedTitle : (track?.title || trackName.replace(/\.[^/.]+$/, ''));
          const finalArtist = cleanedArtist !== undefined ? cleanedArtist : (track?.artist || '');
          const finalGenre = cleanedGenre !== undefined ? cleanedGenre : (track?.genre || '');

          const cleanTrackName = trackName.replace(/\.[^/.]+$/, '').toLowerCase();
          const targetDriveFile = existingDriveFiles.find(df => {
            const dfName = (df.name || '').toLowerCase();
            const dfClean = dfName.replace(/\.[^/.]+$/, '');
            const dfOrig = (df.appProperties?.originalName || '').toLowerCase();
            const dfOrigClean = dfOrig.replace(/\.[^/.]+$/, '');
            const dfTitle = (df.appProperties?.title || '').toLowerCase();

            if (dfName === trackName.toLowerCase() || dfClean === cleanTrackName) return true;
            if (dfOrig && (dfOrig === trackName.toLowerCase() || dfOrigClean === cleanTrackName)) return true;
            if (track?.title && dfTitle === track.title.toLowerCase()) return true;
            return false;
          });

          if (targetDriveFile) {
            let newDriveName = null;
            if (finalTitle) {
              if (finalArtist && finalArtist !== UNKNOWN_ARTIST) {
                newDriveName = `${finalArtist} - ${finalTitle}${ext}`;
              } else {
                newDriveName = `${finalTitle}${ext}`;
              }
            }

            const appProperties = {
              ...(targetDriveFile.appProperties || {}),
              originalName: targetDriveFile.appProperties?.originalName || trackName,
              ...(finalTitle ? { title: finalTitle } : {}),
              ...(finalArtist && finalArtist !== UNKNOWN_ARTIST ? { artist: finalArtist } : {}),
              ...(finalGenre && finalGenre !== 'Unknown' ? { genre: finalGenre } : {}),
            };

            await updateDriveFileMetadata(targetDriveFile.id, token, {
              name: newDriveName || targetDriveFile.name,
              appProperties,
            });

            console.log(`[Drive Live Sync] Updated metadata on Drive for "${targetDriveFile.name}" -> "${newDriveName}"`);
            window.dispatchEvent(new CustomEvent('wavvy:drive-sync-complete'));
          }
        } catch (err) {
          console.warn('[Drive Live Sync] Background metadata sync to Drive failed:', err);
        }
      })();
    }
  };

  // Direct library setter for Electron (skips metadata parsing since IPC already did it)
  const setElectronLibraryDirect = (appTracks) => {
    const withOverrides = appTracks.map(applyMetadataOverride);
    // Do NOT call setLocalAudioFiles here — that would overwrite folders[0].files
    // with ALL tracks, breaking per-folder track counts.
    const library = buildLibrary(withOverrides);
    setCategorizedLibrary(library);
    saveCachedLibrary(library);
  };

  const setElectronLibrary = (appTracks) => {
    setElectronLibraryDirect(appTracks);
  };

  const rescanLibrary = async () => {
    if (!folders || folders.length === 0) {
      return { success: false, count: 0, message: 'Add a library folder first' };
    }

    setIsParsingLibrary(true);
    setMetadataScanStatus('Scanning library folders...');

    try {
      if (isElectron()) {
        const updatedFolders = [];
        const allAppTracks = [];

        for (const folder of folders) {
          const folderPath = folder.dirHandle?.path || folder.name;
          if (!folderPath) {
            updatedFolders.push(folder);
            allAppTracks.push(...(folder.files || []));
            continue;
          }

          try {
            const rawTracks = await window.wavvyElectron.rescanFolder(folderPath);
            const appTracks = (rawTracks || []).map(electronTrackToAppTrack);
            appTracks.forEach((t) => {
              t.folderId = folder.id;
            });
            updatedFolders.push({
              ...folder,
              files: appTracks,
              needsPermission: false,
            });
            allAppTracks.push(...appTracks);
          } catch (err) {
            console.error(`Failed to rescan folder "${folderPath}":`, err);
            updatedFolders.push(folder);
            allAppTracks.push(...(folder.files || []));
          }
        }

        setFolders(updatedFolders);
        setElectronLibraryDirect(allAppTracks);
        setIsParsingLibrary(false);
        setMetadataScanStatus('');
        return {
          success: true,
          count: allAppTracks.length,
          message: `Re-scanned ${allAppTracks.length} track${allAppTracks.length === 1 ? '' : 's'}`,
        };
      } else {
        // Web / File System Access API
        const updatedFolders = [];
        const allFiles = [];

        for (const folder of folders) {
          if (!folder.dirHandle) {
            updatedFolders.push(folder);
            allFiles.push(...(folder.files || []));
            continue;
          }

          let files = [];
          let needsPermission = folder.needsPermission;

          try {
            const permission = await folder.dirHandle.queryPermission?.({ mode: 'read' });
            if (permission === 'granted') {
              needsPermission = false;
              for await (const entry of folder.dirHandle.values()) {
                if (entry.kind === 'file' && /\.(mp3|wav|flac|ogg|m4a|aac|wma|opus|webm)$/i.test(entry.name)) {
                  const file = await entry.getFile();
                  file.folderId = folder.id;
                  files.push(file);
                }
              }
            } else {
              files = folder.files || [];
            }
          } catch (err) {
            console.warn(`Rescan failed for web folder ${folder.name}:`, err);
            files = folder.files || [];
          }

          updatedFolders.push({ ...folder, files, needsPermission });
          allFiles.push(...files);
        }

        setFolders(updatedFolders);
        if (allFiles.length > 0) {
          await parseAndCategorizeFiles(allFiles);
        } else {
          const emptyLib = buildLibrary([]);
          setCategorizedLibrary(emptyLib);
          saveCachedLibrary(emptyLib);
        }
        setIsParsingLibrary(false);
        setMetadataScanStatus('');
        return {
          success: true,
          count: allFiles.length,
          message: `Re-scanned ${allFiles.length} track${allFiles.length === 1 ? '' : 's'}`,
        };
      }
    } catch (err) {
      console.error('Rescan library error:', err);
      return { success: false, count: 0, message: 'Re-scan failed' };
    } finally {
      setIsParsingLibrary(false);
      setMetadataScanStatus('');
    }
  };

  const clearAppCache = async () => {
    try {
      // 1. Clear relevant localStorage keys
      const keysToRemove = [];
      for (let i = 0; i < localStorage.length; i++) {
        const key = localStorage.key(i);
        if (
          key &&
          (key.startsWith('wavvy_metadata_lookup_') ||
            key.startsWith('wavvy_cache_') ||
            key === 'wavvy_drive_quota')
        ) {
          keysToRemove.push(key);
        }
      }
      keysToRemove.forEach((k) => localStorage.removeItem(k));

      // 2. Clear IndexedDB library cache & artwork cache
      await idbDel(LIBRARY_CACHE_KEY);

      try {
        const allKeys = await idbKeys();
        for (const k of allKeys) {
          if (
            typeof k === 'string' &&
            (k.startsWith('wavvy_art_') ||
              k.startsWith('wavvy_cache_') ||
              k === 'wavvy_album_art_cache')
          ) {
            await idbDel(k);
          }
        }
      } catch (idbErr) {
        console.warn('idb error clearing cache:', idbErr);
      }

      // 3. Clear CacheStorage
      if (typeof window !== 'undefined' && 'caches' in window) {
        try {
          const cacheKeys = await window.caches.keys();
          await Promise.all(cacheKeys.map((k) => window.caches.delete(k)));
        } catch (cacheErr) {
          console.warn('CacheStorage deletion error:', cacheErr);
        }
      }

      return true;
    } catch (e) {
      console.warn('Failed to clear app cache:', e);
      return false;
    }
  };

  const [isSyncingDrive, setIsSyncingDrive] = useState(false);
  const [driveSyncStatus, setDriveSyncStatus] = useState('');
  const autoSyncSignatureRef = useRef('');

  const syncToDrive = async ({ automatic = false, files = null } = {}) => {
    if (!user) {
      if (!automatic) console.warn('Google Drive sync: please log in first');
      return { success: false, message: 'Please log in first' };
    }
    let candidateFiles = files && files.length > 0 ? files : localAudioFiles;
    if (!candidateFiles || candidateFiles.length === 0) {
      return { success: false, message: 'No local audio files to sync' };
    }

    // Never auto-upload files from the dedicated Downloads folder (they originated from Drive)
    if (automatic) {
      const downloadsFolder = folders.find(f => {
        const name = (f.name || '').toLowerCase();
        const folderBase = name.split(/[/\\]/).pop().toLowerCase();
        return folderBase === 'downloads' || name === 'downloads';
      });
      const downloadsFolderId = downloadsFolder?.id;
      const downloadsPath = downloadsFolder?.dirHandle?.path?.toLowerCase();

      candidateFiles = candidateFiles.filter(item => {
        const file = item.file || item;
        const folderId = item.folderId || file.folderId;
        if (downloadsFolderId && folderId === downloadsFolderId) return false;
        const filePath = (file.path || file._electronPath || item.filePath || '').toLowerCase();
        if (downloadsPath && filePath.startsWith(downloadsPath)) return false;
        if (filePath.includes('\\downloads\\') || filePath.includes('/downloads/')) return false;
        return true;
      });

      if (candidateFiles.length === 0) {
        return { success: true, count: 0, message: 'All candidate files are from Downloads folder' };
      }
    }

    if (isSyncingDrive) return { success: false, message: 'Sync already in progress' };

    setIsSyncingDrive(true);
    if (!automatic) {
      setDriveSyncStatus('Syncing new tracks...');
    }

    try {
      let token = await getDriveToken(false, !automatic);
      if (!token) {
        if (automatic) {
          console.log('Drive sync: token unavailable or requires user action. Auto-sync deferred.');
          setIsSyncingDrive(false);
          return { success: false, message: 'Drive token unavailable' };
        }
        throw new Error('Could not get Google Drive access');
      }

      // Fetch the actual current list of files on Google Drive for 100% reliable duplicate detection
      let existingDriveFiles = [];
      try {
        existingDriveFiles = await listDriveAudioFiles(token);
      } catch (listErr) {
        console.warn('Could not pre-fetch drive files before sync:', listErr);
      }

      // Check if a track already exists on Drive (by preferredName, originalName, or title & artist)
      const isAlreadyOnDrive = (item) => {
        const file = item.file || item;
        const trackMeta = categorizedLibrary?.all?.find((t) => (
          (t.originalName && (t.originalName === file.name || t.originalName === item.originalName)) ||
          (t.file?.name && (t.file.name === file.name || t.file.name === item.originalName))
        )) || item;

        const extMatch = (file.name || item.originalName || '').match(/\.[^/.]+$/);
        const ext = extMatch ? extMatch[0] : '.mp3';

        let preferredName = null;
        if (trackMeta.title && trackMeta.title !== (file.name || item.originalName)) {
          if (trackMeta.artist && trackMeta.artist !== UNKNOWN_ARTIST) {
            preferredName = `${trackMeta.artist} - ${trackMeta.title}${ext}`;
          } else {
            preferredName = `${trackMeta.title}${ext}`;
          }
        }

        const candidateName = (file.name || item.originalName || '').toLowerCase();
        const candidateCleanName = candidateName.replace(/\.[^/.]+$/, '');
        const candidatePrefName = (preferredName || '').toLowerCase();
        const candidateTitle = (trackMeta.title || '').toLowerCase();
        const candidateArtist = (trackMeta.artist || '').toLowerCase();

        return existingDriveFiles.some(df => {
          const dfName = (df.name || '').toLowerCase();
          const dfCleanName = dfName.replace(/\.[^/.]+$/, '');
          const dfOrig = (df.appProperties?.originalName || '').toLowerCase();
          const dfOrigClean = dfOrig.replace(/\.[^/.]+$/, '');
          const dfTitle = (df.appProperties?.title || '').toLowerCase();
          const dfArtist = (df.appProperties?.artist || '').toLowerCase();

          // 1. Match by preferred name or original file name
          if (candidatePrefName && dfName === candidatePrefName) return true;
          if (candidateName && (dfName === candidateName || dfOrig === candidateName || dfOrigClean === candidateCleanName)) return true;

          // 2. Title & Artist match
          if (candidateTitle && candidateTitle !== candidateName && dfTitle === candidateTitle) {
            if (!candidateArtist || candidateArtist === 'unknown artist' || dfArtist === candidateArtist) {
              return true;
            }
          }

          // 3. Clean Name contains title
          if (candidateTitle && candidateTitle.length > 3 && dfCleanName.includes(candidateTitle)) return true;

          return false;
        });
      };

      let skippedDuplicates = 0;
      const filesToUpload = candidateFiles.filter((item) => {
        if (isAlreadyOnDrive(item)) {
          skippedDuplicates += 1;
          return false;
        }
        return true;
      });

      if (filesToUpload.length === 0) {
        const msg = skippedDuplicates > 0 
          ? `Drive already up to date (${skippedDuplicates} already synced)` 
          : 'Drive already up to date';
        if (!automatic) {
          setDriveSyncStatus(msg);
          window.setTimeout(() => setDriveSyncStatus(''), 2500);
        }
        setIsSyncingDrive(false);
        return { success: true, count: 0, message: msg };
      }

      if (automatic) {
        setDriveSyncStatus(`Auto-uploading ${filesToUpload.length} new track${filesToUpload.length === 1 ? '' : 's'}...`);
      }

      const totalBytes = filesToUpload.reduce((sum, item) => {
        const f = item.file || item;
        return sum + (f.size || item.size || 0);
      }, 0);
      let uploadedBytes = 0;
      let skippedCount = 0;
      const uploadedFiles = readUploadedFiles();

      for (let fileIndex = 0; fileIndex < filesToUpload.length; fileIndex += 1) {
        const item = filesToUpload[fileIndex];
        const file = item.file || item;
        const trackMeta = categorizedLibrary?.all?.find((t) => (t.originalName === file.name || t.file?.name === file.name)) || item;

        const extMatch = (file.name || '').match(/\.[^/.]+$/);
        const ext = extMatch ? extMatch[0] : '.mp3';
        let preferredName = null;
        if (trackMeta.title && trackMeta.title !== file.name) {
          if (trackMeta.artist && trackMeta.artist !== UNKNOWN_ARTIST) {
            preferredName = `${trackMeta.artist} - ${trackMeta.title}${ext}`;
          } else {
            preferredName = `${trackMeta.title}${ext}`;
          }
        }

        const appProperties = {};
        if (trackMeta.title) appProperties.title = String(trackMeta.title);
        if (trackMeta.artist) appProperties.artist = String(trackMeta.artist);
        if (trackMeta.genre) appProperties.genre = String(trackMeta.genre);
        if (trackMeta.album) appProperties.album = String(trackMeta.album);
        appProperties.originalName = String(file.name || '');

        let previousLoaded = 0;
        let result;
        try {
          result = await uploadFileToDrive(
            file,
            token,
            ({ loadedBytes }) => {
              const delta = Math.max(0, loadedBytes - previousLoaded);
              previousLoaded = loadedBytes;
              uploadedBytes += delta;
              const progressPercent = totalBytes > 0 ? Math.min(100, (uploadedBytes / totalBytes) * 100) : 100;
              setDriveSyncStatus(
                `Syncing ${fileIndex + 1}/${filesToUpload.length} (${progressPercent.toFixed(1)}%) • ` +
                `${formatSyncBytes(uploadedBytes)} / ${formatSyncBytes(totalBytes)}`
              );
            },
            Object.keys(appProperties).length > 0 ? appProperties : null,
            preferredName
          );
        } catch (uploadErr) {
          // If token expired during long batch upload, attempt refresh once
          if (uploadErr.message && (uploadErr.message.includes('401') || uploadErr.message.includes('UNAUTHENTICATED'))) {
            const freshToken = await getDriveToken(true, !automatic);
            if (freshToken) {
              token = freshToken;
              result = await uploadFileToDrive(
                file,
                token,
                () => {},
                Object.keys(appProperties).length > 0 ? appProperties : null,
                preferredName
              );
            } else {
              throw uploadErr;
            }
          } else {
            throw uploadErr;
          }
        }

        if (result?.skipped) {
          skippedCount += 1;
        }
        uploadedBytes = Math.max(
          uploadedBytes,
          filesToUpload.slice(0, fileIndex + 1).reduce((sum, it) => {
            const f = it.file || it;
            return sum + (f.size || it.size || 0);
          }, 0)
        );
        const progressPercent = totalBytes > 0 ? Math.min(100, (uploadedBytes / totalBytes) * 100) : 100;
        setDriveSyncStatus(
          `Syncing ${fileIndex + 1}/${filesToUpload.length} (${progressPercent.toFixed(1)}%) • ` +
          `${formatSyncBytes(uploadedBytes)} / ${formatSyncBytes(totalBytes)}`
        );
        uploadedFiles.add(getUploadKey(item));
        // Persist incrementally after each file so progress is never lost on interruption
        localStorage.setItem(UPLOADED_FILES_KEY, JSON.stringify([...uploadedFiles]));
        localStorage.setItem(LAST_DRIVE_SYNC_KEY, String(Date.now()));
      }
      const uploadedCount = filesToUpload.length - skippedCount;
      const skippedMsg = skippedCount > 0 ? ` (${skippedCount} duplicate${skippedCount === 1 ? '' : 's'} skipped)` : '';
      const finalMsg = automatic
        ? `Auto-uploaded ${uploadedCount} new track${uploadedCount === 1 ? '' : 's'}`
        : `${uploadedCount} track${uploadedCount === 1 ? '' : 's'} synced to Drive${skippedMsg}`;
      if (!automatic || uploadedCount > 0) {
        setDriveSyncStatus(finalMsg);
        window.setTimeout(() => setDriveSyncStatus(''), 3000);
      }
      // Signal FolderBrowser to invalidate its Drive files cache
      window.dispatchEvent(new CustomEvent('wavvy:drive-sync-complete'));
      return { success: true, count: uploadedCount, message: finalMsg };
    } catch (err) {
      console.error('Drive sync error:', err);
      if (err.message && (err.message.includes('401') || err.message.includes('UNAUTHENTICATED'))) {
        localStorage.removeItem('wavvy_drive_token');
        localStorage.removeItem('wavvy_drive_token_expires_at');
        setDriveSyncStatus('Session expired. Please reconnect in settings.');
        window.setTimeout(() => setDriveSyncStatus(''), 5000);
      } else if (!automatic) {
        setDriveSyncStatus('Drive sync failed');
        window.setTimeout(() => setDriveSyncStatus(''), 5000);
      }
      return { success: false, message: err.message };
    } finally {
      setIsSyncingDrive(false);
    }
  };

  // Background Auto-Upload Engine (Real-time with 60s buffer and 12-hour schedules)
  useEffect(() => {
    if (
      !settings.autoUpload ||
      settings.syncFrequency === 'manual' ||
      !user ||
      !localAudioFiles ||
      localAudioFiles.length === 0
    ) {
      return;
    }

    const checkAndRunSync = () => {
      const now = Date.now();
      const lastSync = Number(localStorage.getItem(LAST_DRIVE_SYNC_KEY) || 0);

      if (settings.syncFrequency === '12h') {
        const twelveHoursMs = 12 * 60 * 60 * 1000;
        if (now - lastSync < twelveHoursMs) {
          return;
        }
      }

      // Exclude Downloads folder from auto-upload candidates
      const downloadsFolder = folders.find(f => {
        const name = (f.name || '').toLowerCase();
        const folderBase = name.split(/[/\\]/).pop().toLowerCase();
        return folderBase === 'downloads' || name === 'downloads';
      });
      const downloadsFolderId = downloadsFolder?.id;
      const downloadsPath = downloadsFolder?.dirHandle?.path?.toLowerCase();

      const autoUploadCandidates = localAudioFiles.filter(item => {
        const file = item.file || item;
        const folderId = item.folderId || file.folderId;
        if (downloadsFolderId && folderId === downloadsFolderId) return false;
        const filePath = (file.path || file._electronPath || item.filePath || '').toLowerCase();
        if (downloadsPath && filePath.startsWith(downloadsPath)) return false;
        if (filePath.includes('\\downloads\\') || filePath.includes('/downloads/')) return false;
        return true;
      });

      if (autoUploadCandidates.length === 0) return;

      // Check if there are any un-uploaded local files
      const uploadedFiles = readUploadedFiles();
      const hasUnuploaded = autoUploadCandidates.some((f) => !uploadedFiles.has(getUploadKey(f)));
      if (!hasUnuploaded) return;

      const signature = `${settings.syncFrequency}:${autoUploadCandidates.map(getUploadKey).join('|')}`;
      if (autoSyncSignatureRef.current === signature) return;
      autoSyncSignatureRef.current = signature;

      syncToDrive({ automatic: true });
    };

    // 60-second quiet buffer for Real-time sync, giving users time to edit details
    const bufferDelayMs = settings.syncFrequency === 'realtime' ? 60000 : 15000;
    const timer = setTimeout(checkAndRunSync, bufferDelayMs);

    // If 12h frequency, run a background heartbeat every 15 minutes to check if 12h elapsed
    let interval = null;
    if (settings.syncFrequency === '12h') {
      interval = setInterval(checkAndRunSync, 15 * 60 * 1000);
    }

    return () => {
      clearTimeout(timer);
      if (interval) clearInterval(interval);
    };
  }, [settings.autoUpload, settings.syncFrequency, user, localAudioFiles, folders, metadataOverrides]);

  const playTrack = async (track, contextName = "Local File", contextId = null) => {
    // track could be a raw File (from legacy code) or a parsed trackObj
    const url = getTrackAudioUrl(track);
    cancelQueuedTransition(false);
    const activeAudio = getActiveAudio();
    const idleAudio = getIdleAudio();
    idleAudio.pause();
    idleAudio.currentTime = 0;
    idleAudio.removeAttribute('src');
    setDefaultSlotMix();
    activeAudio.src = url;
    activeAudio.load();
    setProgress(0);
    setDuration(0);
    setCurrentTrack(buildTrackState(track));
    setCurrentContextName(contextName);
    setCurrentContextId(contextId);
    const wasAlreadyPlaying = isPlaying;
    setIsPlaying(true);
    
    // Avoid duplicate play() calls on fresh starts (can cause jitter at 0s).
    // If we were already playing, kick the new source immediately.
    if (wasAlreadyPlaying) {
      activeAudio.play().catch(e => console.error("Playback failed", e));
    }
    
    recordRecentTrack(track);

    // Sync to room if hosting
    await syncRoomTrack(track, true, 0);
  };

  // --- Queue Management ---
  const addToQueue = (file) => {
    setPlayQueue(prev => [...prev, file]);
  };

  const playQueueFromIndex = (files, startIndex = 0, contextName = "Queue", contextId = null) => {
    setPlayQueue(files);
    setQueueIndex(startIndex);
    if (contextId) {
      setPlaylistRunId(prev => prev + 1);
    }
    if (files[startIndex]) {
      playTrack(files[startIndex], contextName, contextId);
    }
  };

  const removeFromQueue = (indexToRemove) => {
    // Determine the actual index in the playQueue based on the displayed upcoming list
    // The displayed list starts after queueIndex
    const actualIndex = queueIndex + 1 + indexToRemove;
    
    setPlayQueue(prev => {
      const newQueue = [...prev];
      newQueue.splice(actualIndex, 1);
      return newQueue;
    });
  };

  const reorderQueue = (oldDisplayIndex, newDisplayIndex) => {
    const actualOldIndex = queueIndex + 1 + oldDisplayIndex;
    const actualNewIndex = queueIndex + 1 + newDisplayIndex;

    setPlayQueue(prev => {
      const newQueue = [...prev];
      const [movedItem] = newQueue.splice(actualOldIndex, 1);
      newQueue.splice(actualNewIndex, 0, movedItem);
      return newQueue;
    });
  };

  const skipNext = () => {
    if (!canControlPlayback()) return;
    if (playQueue.length === 0) return;

    if (isTransitioningRef.current) {
      cancelQueuedTransition(true);
    }

    const nextIdx = resolveNextQueueIndex();

    if (nextIdx < 0) {
      setIsPlaying(false);
      return;
    }

    setQueueIndex(nextIdx);
    playTrack(playQueue[nextIdx], currentContextName, currentContextId);
  };

  const skipPrev = () => {
    if (!canControlPlayback()) return;
    if (playQueue.length === 0) return;

    if (isTransitioningRef.current) {
      cancelQueuedTransition(false);
      const active = getActiveAudio();
      active.currentTime = 0;
      setProgress(0);
      if (isPlaying) {
        active.play().catch(console.error);
      }
      return;
    }

    const activeAudio = getActiveAudio();

    if (activeAudio.currentTime > 3) {
      // If we are more than 3 seconds in, just restart track
      activeAudio.currentTime = 0;
      setProgress(0);
      return;
    }

    let prevIdx = queueIndex - 1;
    if (prevIdx < 0) {
      if (repeatMode === 'all') {
        prevIdx = playQueue.length - 1;
      } else {
        activeAudio.currentTime = 0;
        setProgress(0);
        return;
      }
    }
    
    setQueueIndex(prevIdx);
    playTrack(playQueue[prevIdx], currentContextName, currentContextId);
  };

  const togglePlayPause = () => {
    if (!canControlPlayback()) return;
    if (currentTrack) {
      setIsPlaying(!isPlaying);
      // Sync to room
      if (isHosting && roomCode) {
        supabase.from('rooms').update({ 
          is_playing: !isPlaying, 
          progress_ms: Math.floor(getActiveAudio().currentTime * 1000),
          last_update: new Date().toISOString()
        }).eq('code', roomCode).catch(console.error);
      }
    }
  };

  const seek = (time) => {
    if (!canControlPlayback()) return;
    if (isTransitioningRef.current) {
      cancelQueuedTransition(true);
    }
    getActiveAudio().currentTime = time;
    setProgress(time);
    if (isHosting && roomCode) {
      supabase.from('rooms').update({ 
        progress_ms: Math.floor(time * 1000),
        last_update: new Date().toISOString()
      }).eq('code', roomCode).catch(console.error);
    }
  };

  const toggleLike = (trackName) => {
    setLikedTracks(prev => {
      const newSet = new Set(prev);
      if (newSet.has(trackName)) newSet.delete(trackName);
      else newSet.add(trackName);
      localStorage.setItem(LIKED_TRACKS_KEY, JSON.stringify([...newSet]));
      return newSet;
    });
  };

  // --- Listen Together ---

  const serializeQueue = () => {
    return playQueue.map(track => {
      const driveFileId = track.file?.id || track.driveFileId;
      return {
        id: track.musicBrainzId || track.name,
        title: track.title,
        artist: track.artist,
        driveFileId: driveFileId || null,
        duration: track.duration || 0,
      };
    });
  };

  const hostRoom = async () => {
    const code = String(Math.floor(1000 + Math.random() * 9000));
    
    // Grant Drive permissions for current track if it's a Drive file
    const driveFileId = currentTrack?.file?.id || currentTrack?.driveFileId;
    if (driveFileId) {
      const token = await getDriveToken();
      if (token) await grantDriveFilePermission(driveFileId, token);
    }

    const { error } = await supabase.from('rooms').insert({
      code: code,
      host_uid: user?.uid || 'anon',
      queue: serializeQueue(),
      current_track_index: queueIndex >= 0 ? queueIndex : 0,
      is_playing: isPlaying,
      progress_ms: Math.floor(getActiveAudio().currentTime * 1000),
      listeners: user?.uid ? [user.uid] : [],
      created_at: new Date().toISOString(),
      last_update: new Date().toISOString()
    });

    if (error) {
      console.error("Error creating room in Supabase:", error);
      throw new Error(error.message);
    }

    setRoomSettings({
      permission: settings.roomPermission,
      allowQueueControl: settings.allowRoomQueueControl,
      showNowPlaying: settings.showNowPlaying,
    });
    setRoomCode(code);
    setIsHosting(true);
    return code;
  };

  const joinRoom = async (code) => {
    const { data: roomData } = await supabase.from('rooms').select().eq('code', code).maybeSingle();
    if (!roomData) {
      throw new Error('Room not found');
    }

    setRoomCode(code);
    setIsHosting(false);

    // Initial load from room data
    if (roomData.queue && Array.isArray(roomData.queue)) {
      setPlayQueue(roomData.queue);
      setQueueIndex(roomData.current_track_index || 0);
      
      const trackObj = roomData.queue[roomData.current_track_index || 0];
      if (trackObj && trackObj.driveFileId) {
        const token = await getDriveToken();
        if (token) {
          const streamUrl = getDriveStreamUrl(trackObj.driveFileId, token);
          trackObj.file = streamUrl; // mock file as url
          playTrack(trackObj, "Listen Together", code);
        }
      }
      
      setIsPlaying(roomData.is_playing);
      if (roomData.progress_ms) {
        const sec = roomData.progress_ms / 1000;
        getActiveAudio().currentTime = sec;
        setProgress(sec);
      }
    }

    if (roomUnsub.current) roomUnsub.current();
    
    const channel = supabase.channel(`room-${code}`).on('postgres_changes', {
      event: '*',
      schema: 'public',
      table: 'rooms',
      filter: `code=eq.${code}`
    }, async (payload) => {
      // If the host deleted the room, the payload will have eventType 'DELETE'
      if (payload.eventType === 'DELETE') {
        leaveRoom();
        return;
      }

      const data = payload.new;
      if (!data) return;
      
      setIsPlaying(data.is_playing);
      
      // Update queue and track if host changed it
      let latestQueue = playQueue;
      if (data.queue) {
        setPlayQueue(data.queue);
        latestQueue = data.queue;
      }
      
      if (data.current_track_index !== undefined && data.current_track_index !== queueIndex) {
        setQueueIndex(data.current_track_index);
        
        // Play the new track
        const trackObj = latestQueue[data.current_track_index];
        if (trackObj) {
          if (trackObj.driveFileId) {
            const token = await getDriveToken();
            if (token) {
              const streamUrl = getDriveStreamUrl(trackObj.driveFileId, token);
              trackObj.file = streamUrl;
              playTrack(trackObj, "Listen Together", code);
            }
          } else {
            playTrack(trackObj, "Listen Together", code);
          }
        }
      }

      // If progress drift > 2s, resync
      if (data.progress_ms !== undefined) {
        const targetSec = data.progress_ms / 1000;
        if (Math.abs(getActiveAudio().currentTime - targetSec) > 2) {
          getActiveAudio().currentTime = targetSec;
          setProgress(targetSec);
        }
      }
    }).subscribe();
    
    roomUnsub.current = () => supabase.removeChannel(channel);
  };

  const leaveRoom = async () => {
    if (roomUnsub.current) roomUnsub.current();
    if (isHosting && roomCode) {
      try {
        await supabase.from('rooms').delete().eq('code', roomCode);
      } catch (err) {
        console.error("Error deleting room:", err);
      }
    }
    // Always clean up state to ensure UI updates, even if delete fails
    setRoomCode(null);
    setIsHosting(false);
  };

  // Host heartbeat: Push progress and queue changes
  useEffect(() => {
    if (!isHosting || !roomCode) return;

    // We do an immediate update when queue or track changes
    const updateRoomState = async () => {
      const driveFileId = currentTrack?.file?.id || currentTrack?.driveFileId;
      if (driveFileId) {
        const token = await getDriveToken();
        if (token) await grantDriveFilePermission(driveFileId, token);
      }

      supabase.from('rooms').update({
        queue: serializeQueue(),
        current_track_index: queueIndex,
        is_playing: isPlaying,
        progress_ms: Math.floor(getActiveAudio().currentTime * 1000),
        last_update: new Date().toISOString()
      }).eq('code', roomCode).catch(console.error);
    };

    updateRoomState();

    // Periodic heartbeat for progress (every 5 seconds)
    const interval = setInterval(() => {
      if (isPlaying) {
        supabase.from('rooms').update({
          progress_ms: Math.floor(getActiveAudio().currentTime * 1000),
          last_update: new Date().toISOString()
        }).eq('code', roomCode).catch(console.error);
      }
    }, 5000);

    return () => clearInterval(interval);
  }, [isHosting, roomCode, queueIndex, playQueue, isPlaying, currentTrack]);

  useEffect(() => {
    if (isTransitioningRef.current) return;
    if (!currentTrack) return;
    notifyTrack(currentTrack);
  }, [currentTrack, settings.desktopNotifications]);

  // Electron: wire global media key events to playback controls
  useEffect(() => {
    if (!isElectron()) return;
    const cleanup = window.wavvyElectron.onMediaKey((action) => {
      switch (action) {
        case 'play-pause': togglePlayPause(); break;
        case 'next': skipNext(); break;
        case 'prev': skipPrev(); break;
        case 'stop': setIsPlaying(false); break;
      }
    });
    return cleanup;
  });

  // Update user activity in Supabase for friends to see
  useEffect(() => {
    if (!user?.uid || !settings.showNowPlaying) return;

    const updateActivity = async () => {
      try {
        await supabase.from('profiles').update({
          current_track: currentTrack ? `${currentTrack.title} - ${currentTrack.artist}` : null,
          is_listening: !!currentTrack && isPlaying,
          last_updated: new Date().toISOString()
        }).eq('id', user.uid);
      } catch (error) {
        console.error('Error updating user activity:', error);
      }
    };

    updateActivity();

    // Re-sync every 15 seconds while playing
    let intervalId;
    if (isPlaying && currentTrack) {
      intervalId = window.setInterval(updateActivity, 15000);
    }
    
    return () => {
      if (intervalId) window.clearInterval(intervalId);
    };
  }, [user?.uid, currentTrack, isPlaying, settings.showNowPlaying]);

  useEffect(() => {
    const handleUserLogout = () => {
      cancelQueuedTransition(false);
      if (!audioCtxRef.current || !getActiveAudio()) {
        setIsPlaying(false);
        return;
      }
      const activeSlot = activeAudioSlotRef.current;
      setSlotGain(activeSlot, 0, 2.0); // 2 second fade out
      setTimeout(() => {
        setIsPlaying(false);
        setSlotGain(activeSlot, 1, 0.001); // restore volume for next play
      }, 2000);
    };
    window.addEventListener('user-logout', handleUserLogout);
    return () => window.removeEventListener('user-logout', handleUserLogout);
  }, []);

  const progressValue = useMemo(() => ({
    progress,
    duration,
  }), [progress, duration]);

  return (
    <AudioContext.Provider value={{
      currentTrack,
      currentContextName,
      currentContextId,
      playlistRunId,
      recentTracks,
      isPlaying,
      volume,
      setVolume,
      activePreset,
      eqVals,
      changePreset,
      updateCustomEq,
      setActivePreset,
      categorizedLibrary,
      isParsingLibrary,
      metadataScanStatus,
      parseAndCategorizeFiles,
      analyserRef,
      playTrack,
      togglePlayPause,
      seek,
      playQueue,
      queueIndex,
      addToQueue,
      playQueueFromIndex,
      removeFromQueue,
      reorderQueue,
      isQueueOpen,
      setIsQueueOpen,
      skipNext,
      skipPrev,
      crossfadeEnabled,
      setCrossfadeEnabled,
      crossfadeDuration,
      setCrossfadeDuration,
      playCounts,
      roomCode,
      isHosting,
      roomSettings,
      hostRoom,
      joinRoom,
      leaveRoom,
      localAudioFiles,
      setLocalAudioFiles,
      localDirHandle,
      setLocalDirHandle,
      folders,
      setFolders,
      addFolder,
      removeFolder,
      isShuffle,
      setIsShuffle,
      repeatMode,
      setRepeatMode,
      likedTracks,
      toggleLike,
      setTrackMetadataOverride,
      setElectronLibrary,
      rescanLibrary,
      clearAppCache,
      isSyncingDrive,
      driveSyncStatus,
      syncToDrive,
    }}>
      <PlaybackProgressContext.Provider value={progressValue}>
        {children}
      </PlaybackProgressContext.Provider>
    </AudioContext.Provider>
  );
};
