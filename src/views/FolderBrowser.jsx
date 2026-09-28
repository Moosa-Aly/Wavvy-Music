import { useState, useContext, useEffect, useRef } from 'react';
import { AudioContext } from '../store/AudioContext';
import { AuthContext } from '../store/AuthContext';
import { useAppSettings } from '../store/AppSettingsContext';
import { listDriveAudioFiles, downloadFileFromDrive } from '../utils/googleDrive';
import { set } from 'idb-keyval';
import { FolderOpen, LockOpen, Trash2 } from 'lucide-react';
import { electronTrackToAppTrack, isElectron } from '../utils/electronBridge';
import ConfirmModal from '../components/ConfirmModal';
import './FolderBrowser.css';

// Cache drive files so they survive tab switches & app restarts
let driveFilesCache = [];

const DRIVE_FILES_CACHE_PREFIX = 'wavvy_drive_files_cache_';

const getStoredDriveFiles = (uid) => {
  if (!uid) return [];
  try {
    const raw = localStorage.getItem(`${DRIVE_FILES_CACHE_PREFIX}${uid}`);
    return raw ? JSON.parse(raw) : [];
  } catch {
    return [];
  }
};

const saveStoredDriveFiles = (uid, files) => {
  if (!uid) return;
  try {
    localStorage.setItem(`${DRIVE_FILES_CACHE_PREFIX}${uid}`, JSON.stringify(files || []));
  } catch (e) {
    console.warn('Failed to cache drive files:', e);
  }
};
// Legacy key cleanup: remove stale cross-account downloaded tracks cache
try {
  localStorage.removeItem('wavvy_downloaded_drive_tracks');
} catch {
  /* ignore */
}


const FolderBrowser = () => {
  const { user, getDriveToken } = useContext(AuthContext);
  const [driveFiles, setDriveFiles] = useState(() => (user?.uid ? getStoredDriveFiles(user.uid) : driveFilesCache));
  const [driveSessionExpired, setDriveSessionExpired] = useState(false);
  const [activeTab, setActiveTab] = useState('local');
  const [isLoadingDrive, setIsLoadingDrive] = useState(false);
  const [activeFolder, setActiveFolder] = useState(null);
  const [confirmRemove, setConfirmRemove] = useState(null);
  
  const {
    togglePlayPause,
    playTrack,
    playQueueFromIndex,
    currentTrack,
    isPlaying,
    parseAndCategorizeFiles,
    categorizedLibrary,
    localAudioFiles,
    setLocalAudioFiles,
    localDirHandle,
    setLocalDirHandle,
    isParsingLibrary,
    metadataScanStatus,
    setTrackMetadataOverride,
    setElectronLibrary,
    folders,
    setFolders,
    addFolder,
    removeFolder,
    isSyncingDrive,
    driveSyncStatus,
    syncToDrive,
  } = useContext(AudioContext);

  const isSyncing = isSyncingDrive;
  const syncStatus = driveSyncStatus;
  const { settings } = useAppSettings();
  const [openTrackMenu, setOpenTrackMenu] = useState(null);
  const [editTrack, setEditTrack] = useState(null);
  const [editDraft, setEditDraft] = useState({ title: '', artist: '', genre: '' });
  const [downloadStatus, setDownloadStatus] = useState('');
  const [isSyncModalOpen, setIsSyncModalOpen] = useState(false);
  const [selectedFolderIds, setSelectedFolderIds] = useState(new Set());
  const [selectedTrackKeys, setSelectedTrackKeys] = useState(new Set());
  const [expandedFolderIds, setExpandedFolderIds] = useState(new Set());
  const [showAllDriveFiles, setShowAllDriveFiles] = useState(false);
  const [sessionDownloadedIds, setSessionDownloadedIds] = useState(() => new Set());

  const markSessionTrackDownloaded = (trackId) => {
    if (!trackId) return;
    setSessionDownloadedIds(prev => new Set([...prev, trackId]));
  };

  useEffect(() => {
    if (!openTrackMenu) return undefined;
    const handle = () => setOpenTrackMenu(null);
    window.addEventListener('click', handle);
    return () => window.removeEventListener('click', handle);
  }, [openTrackMenu]);

  const refreshDriveFiles = async () => {
    if (!user) return;
    try {
      const token = await getDriveToken(false, false);
      if (token) {
        setDriveSessionExpired(false);
        const files = await listDriveAudioFiles(token);
        driveFilesCache = files || [];
        if (user.uid) saveStoredDriveFiles(user.uid, driveFilesCache);
        setDriveFiles(driveFilesCache);
      } else {
        setDriveSessionExpired(true);
      }
    } catch (e) {
      console.warn('Background drive fetch error:', e);
      if (e.message?.includes('401') || e.message?.includes('UNAUTHENTICATED')) {
        setDriveSessionExpired(true);
      }
    }
  };

  useEffect(() => {
    if (user?.uid) {
      const cached = getStoredDriveFiles(user.uid);
      if (cached.length > 0) {
        driveFilesCache = cached;
        setDriveFiles(cached);
      }
    }
    refreshDriveFiles();
  }, [user]);

  // Invalidate Drive files cache and re-fetch when a sync upload completes
  useEffect(() => {
    const handleSyncComplete = () => {
      driveFilesCache = [];
      refreshDriveFiles();
    };
    window.addEventListener('wavvy:drive-sync-complete', handleSyncComplete);
    return () => window.removeEventListener('wavvy:drive-sync-complete', handleSyncComplete);
  }, [user]);

  const getFolderTracks = (folder) => {
    if (!folder) return [];
    const list = categorizedLibrary?.rawAll || categorizedLibrary?.all || [];
    const enriched = list.filter(t => t.folderId === folder.id);
    if (enriched.length > 0) return enriched;

    return (folder.files || []).map(f => {
      const match = list.find(t => (t.originalName || t.file?.name) === f.name);
      return match || f;
    });
  };

  const isTrackOnDrive = (track) => {
    if (!driveFiles || driveFiles.length === 0) return false;

    const tOriginal = (track.originalName || track.file?.name || '').toLowerCase();
    const tOriginalClean = tOriginal.replace(/\.[^/.]+$/, '');
    const tTitle = (track.title || '').toLowerCase();
    const tArtist = (track.artist || '').toLowerCase();

    return driveFiles.some(df => {
      const dfName = (df.name || '').toLowerCase();
      const dfCleanName = dfName.replace(/\.[^/.]+$/, '');
      const dfTitle = (df.appProperties?.title || '').toLowerCase();
      const dfArtist = (df.appProperties?.artist || '').toLowerCase();
      const dfOrig = (df.appProperties?.originalName || '').toLowerCase();
      const dfOrigClean = dfOrig.replace(/\.[^/.]+$/, '');

      // 1. Matches originalName stored in appProperties or file name
      if (dfOrig && (dfOrig === tOriginal || dfOrigClean === tOriginalClean)) return true;
      if (dfName === tOriginal || dfCleanName === tOriginalClean) return true;

      // 2. Matches updated title & artist
      if (dfTitle && tTitle && dfTitle === tTitle) {
        if (!tArtist || tArtist === 'unknown artist' || !dfArtist || dfArtist === 'unknown artist' || dfArtist === tArtist) {
          return true;
        }
      }

      // 3. Name contains Title
      if (tTitle && tTitle.length > 3 && dfCleanName.includes(tTitle)) return true;

      return false;
    });
  };

  const openEditDetails = (trackObj) => {
    setEditTrack(trackObj);
    setEditDraft({
      title: trackObj.title || '',
      artist: trackObj.artist === 'Unknown Artist' ? '' : (trackObj.artist || ''),
      genre: trackObj.genre === 'Unknown' ? '' : (trackObj.genre || ''),
    });
    setOpenTrackMenu(null);
  };

  const saveEditDetails = () => {
    if (!editTrack) return;
    const key = editTrack.originalName || editTrack.file?.name;
    setTrackMetadataOverride(key, {
      title: editDraft.title.trim(),
      artist: editDraft.artist.trim(),
      genre: editDraft.genre.trim(),
    });
    setEditTrack(null);
  };

  const openDirectory = async () => {
    try {
      if (isElectron()) {
        const result = await window.wavvyElectron.openMusicFolder();
        if (!result) return;
        const { folderPath, tracks } = result;
        const appTracks = tracks.map(electronTrackToAppTrack);
        
        const folderHandle = { name: folderPath, path: folderPath };
        const folder = await addFolder(folderHandle, appTracks);
        
        // Remove any existing tracks that belong to a replaced folder (same name → same id after addFolder),
        // then append the new tracks. folderId ensures perfect separation.
        const existingTracks = (categorizedLibrary?.rawAll || categorizedLibrary?.all || []).filter(t => t.folderId !== folder.id);
        setElectronLibrary([...existingTracks, ...appTracks]);
        
        setActiveTab('local');
        setActiveFolder(folder);
        return;
      }

      const dirHandle = await window.showDirectoryPicker({ mode: 'read' });
      const files = [];
      for await (const entry of dirHandle.values()) {
        if (entry.kind === 'file' && /\.(mp3|wav|flac|ogg|m4a|aac|wma)$/i.test(entry.name)) {
          const file = await entry.getFile();
          files.push(file);
        }
      }
      const folder = await addFolder(dirHandle, files);
      setActiveTab('local');
      // Re-parse all files from all folders
      const otherFiles = localAudioFiles.filter(f => !files.some(nf => nf.name === f.name));
      parseAndCategorizeFiles([...otherFiles, ...files]);
      setActiveFolder(folder);
    } catch (err) {
      console.error(err);
    }
  };

  const requestFolderPermission = async (folder) => {
    if (!folder?.dirHandle) return;
    try {
      if (isElectron()) {
        if (folder.dirHandle.path) {
          const tracks = await window.wavvyElectron.rescanFolder(folder.dirHandle.path);
          const appTracks = (tracks || []).map(electronTrackToAppTrack);
          appTracks.forEach((t) => {
            t.folderId = folder.id;
          });
          const existingTracks = (categorizedLibrary?.rawAll || categorizedLibrary?.all || []).filter((t) => t.folderId !== folder.id);
          setElectronLibrary([...existingTracks, ...appTracks]);
        }
        return;
      }

      const permission = await folder.dirHandle.requestPermission({ mode: 'read' });
      if (permission === 'granted') {
        const files = [];
        for await (const entry of folder.dirHandle.values()) {
          if (entry.kind === 'file' && /\.(mp3|wav|flac|ogg|m4a|aac|wma)$/i.test(entry.name)) {
            const file = await entry.getFile();
            files.push(file);
          }
        }
        await addFolder(folder.dirHandle, files);
        const otherFiles = localAudioFiles.filter(f => !files.some(nf => nf.name === f.name));
        parseAndCategorizeFiles([...otherFiles, ...files]);
      }
    } catch (err) {
      console.error("Permission request failed", err);
    }
  };

  const handleRemoveFolder = async (folderId) => {
    const remainingFiles = folders.filter(f => f.id !== folderId).flatMap(f => f.files || []);
    await removeFolder(folderId);
    setConfirmRemove(null);
    if (activeFolder?.id === folderId) setActiveFolder(null);
    
    if (isElectron()) {
      setElectronLibrary(remainingFiles);
    } else {
      parseAndCategorizeFiles(remainingFiles);
    }
  };

  const fetchDriveFiles = async (interactive = false) => {
    if (!user) return alert("Please log in first!");
    setActiveTab('drive');

    // 1. Interactive flow: user explicitly clicked "Reconnect"
    if (interactive) {
      setIsLoadingDrive(true);
      try {
        const token = await getDriveToken(true, true);
        if (!token) return;
        setDriveSessionExpired(false);
        const files = await listDriveAudioFiles(token);
        driveFilesCache = files || [];
        if (user.uid) saveStoredDriveFiles(user.uid, driveFilesCache);
        setDriveFiles(driveFilesCache);
      } catch (err) {
        console.error("Interactive Google Drive connect failed:", err);
      } finally {
        setIsLoadingDrive(false);
      }
      return;
    }

    // 2. Non-interactive tab switch:
    // Load from cache first so user immediately sees their tracks without flash
    const cached = driveFiles.length > 0 ? driveFiles : (user.uid ? getStoredDriveFiles(user.uid) : []);
    if (cached.length > 0) {
      driveFilesCache = cached;
      setDriveFiles(cached);
    }

    // Silent check (allowPopup = false). NEVER popup on tab navigation!
    try {
      const token = await getDriveToken(false, false);
      if (!token) {
        setDriveSessionExpired(true);
        return;
      }
      setDriveSessionExpired(false);
      if (cached.length === 0) setIsLoadingDrive(true);
      const files = await listDriveAudioFiles(token);
      driveFilesCache = files || [];
      if (user.uid) saveStoredDriveFiles(user.uid, driveFilesCache);
      setDriveFiles(driveFilesCache);
    } catch (err) {
      console.warn("Background Drive fetch error:", err);
      if (err.message?.includes('401') || err.message?.includes('UNAUTHENTICATED')) {
        setDriveSessionExpired(true);
      }
    } finally {
      setIsLoadingDrive(false);
    }
  };

  const [downloadingTrackId, setDownloadingTrackId] = useState(null);

  const playDriveTrack = async (driveFile) => {
    try {
      setDownloadingTrackId(driveFile.id);
      const token = await getDriveToken();
      if (!token) { setDownloadingTrackId(null); return; }
      setDriveSessionExpired(false);
      const file = await downloadFileFromDrive(driveFile.id, driveFile.name, driveFile.mimeType, token);
      playTrack(file, "Google Drive");
    } catch (err) {
      console.error("Failed to download and play track:", err);
    } finally {
      setDownloadingTrackId(null);
    }
  };

  const isDriveTrackDownloaded = (driveFile) => {
    if (!driveFile) return false;

    // 1. In-memory session check (e.g. freshly downloaded in browser mode)
    if (sessionDownloadedIds.has(driveFile.id)) return true;

    // 2. Strict Downloads folder comparison on disk
    const downloadsFolder = folders.find(f => {
      const name = (f.name || '').toLowerCase();
      const folderBase = name.split(/[/\\]/).pop().toLowerCase();
      return folderBase === 'downloads' || name === 'downloads';
    });

    const downloadFiles = downloadsFolder?.files || [];
    if (downloadFiles.length === 0) return false;

    const driveName = (driveFile.name || '').toLowerCase().trim();
    const driveCleanName = driveName.replace(/\.[^/.]+$/, '').trim();
    const driveTitle = (driveFile.appProperties?.title || '').toLowerCase().trim();
    const driveArtist = (driveFile.appProperties?.artist || '').toLowerCase().trim();
    const driveOrig = (driveFile.appProperties?.originalName || '').toLowerCase().trim();
    const driveOrigClean = driveOrig.replace(/\.[^/.]+$/, '').trim();

    return downloadFiles.some(t => {
      const tOriginal = (t.originalName || '').toLowerCase().trim();
      const tOriginalClean = tOriginal.replace(/\.[^/.]+$/, '').trim();
      const tFileName = (t.file?.name || '').toLowerCase().trim();
      const tFileNameClean = tFileName.replace(/\.[^/.]+$/, '').trim();
      const tTitle = (t.title || '').toLowerCase().trim();
      const tArtist = (t.artist || '').toLowerCase().trim();

      // Tier 1: Original file name or raw name match
      if (tOriginal && (tOriginal === driveName || tOriginalClean === driveCleanName)) return true;
      if (tFileName && (tFileName === driveName || tFileNameClean === driveCleanName)) return true;
      if (driveOrig && (driveOrig === tOriginal || driveOrigClean === tOriginalClean || driveOrig === tFileName || driveOrigClean === tFileNameClean)) return true;

      // Tier 2: Title & Artist match
      if (driveTitle && tTitle && driveTitle !== 'unknown' && driveTitle === tTitle) {
        const isDriveArtistKnown = driveArtist && driveArtist !== 'unknown artist' && driveArtist !== 'google drive';
        const isLocalArtistKnown = tArtist && tArtist !== 'unknown artist';
        if (isDriveArtistKnown && isLocalArtistKnown) {
          if (driveArtist === tArtist) return true;
        } else {
          return true;
        }
      }

      // Tier 3: Substring match only for specific, unambiguous titles (> 3 chars)
      if (driveTitle && driveTitle.length > 3 && driveTitle !== 'unknown') {
        if (tFileNameClean.includes(driveTitle) || tOriginalClean.includes(driveTitle)) {
          return true;
        }
      }
      if (tTitle && tTitle.length > 3 && tTitle !== 'unknown') {
        if (driveCleanName.includes(tTitle) || driveOrigClean.includes(tTitle)) {
          return true;
        }
      }

      return false;
    });
  };

  const handleOpenSyncModal = (defaultFolder = null) => {
    if (!user) {
      alert("Please log in to your Google Drive account first!");
      return;
    }

    refreshDriveFiles();

    if (defaultFolder) {
      setSelectedFolderIds(new Set([defaultFolder.id]));
      const folderTracks = getFolderTracks(defaultFolder);
      // Pre-select ONLY tracks that are NOT already uploaded!
      const unUploadedKeys = new Set(
        folderTracks.filter(t => !isTrackOnDrive(t)).map(t => t.originalName || t.file?.name || t.title)
      );
      setSelectedTrackKeys(unUploadedKeys);
      setExpandedFolderIds(new Set([defaultFolder.id]));
    } else {
      const allFolderIds = new Set(folders.map(f => f.id));
      setSelectedFolderIds(allFolderIds);

      const unUploadedKeys = new Set();
      folders.forEach(f => {
        const folderTracks = getFolderTracks(f);
        folderTracks.forEach(t => {
          if (!isTrackOnDrive(t)) {
            unUploadedKeys.add(t.originalName || t.file?.name || t.title);
          }
        });
      });
      setSelectedTrackKeys(unUploadedKeys);
      if (folders.length > 0) {
        setExpandedFolderIds(new Set([folders[0].id]));
      }
    }
    setIsSyncModalOpen(true);
  };

  const toggleFolderSelect = (folder) => {
    const nextFolderIds = new Set(selectedFolderIds);
    const nextTrackKeys = new Set(selectedTrackKeys);
    const folderTracks = getFolderTracks(folder);

    if (nextFolderIds.has(folder.id)) {
      nextFolderIds.delete(folder.id);
      folderTracks.forEach(t => {
        nextTrackKeys.delete(t.originalName || t.file?.name || t.title);
      });
    } else {
      nextFolderIds.add(folder.id);
      folderTracks.forEach(t => {
        nextTrackKeys.add(t.originalName || t.file?.name || t.title);
      });
    }

    setSelectedFolderIds(nextFolderIds);
    setSelectedTrackKeys(nextTrackKeys);
  };

  const toggleTrackSelect = (track, folder) => {
    const nextTrackKeys = new Set(selectedTrackKeys);
    const key = track.originalName || track.file?.name || track.title;

    if (nextTrackKeys.has(key)) {
      nextTrackKeys.delete(key);
    } else {
      nextTrackKeys.add(key);
    }

    const nextFolderIds = new Set(selectedFolderIds);
    const folderTracks = getFolderTracks(folder);
    const anySelected = folderTracks.some(t => nextTrackKeys.has(t.originalName || t.file?.name || t.title));
    if (anySelected) {
      nextFolderIds.add(folder.id);
    } else {
      nextFolderIds.delete(folder.id);
    }

    setSelectedTrackKeys(nextTrackKeys);
    setSelectedFolderIds(nextFolderIds);
  };

  const toggleFolderExpand = (folderId) => {
    setExpandedFolderIds(prev => {
      const next = new Set(prev);
      if (next.has(folderId)) next.delete(folderId);
      else next.add(folderId);
      return next;
    });
  };

  const handleStartSync = async () => {
    const selectedTracksToUpload = [];
    folders.forEach(f => {
      const folderTracks = getFolderTracks(f);
      folderTracks.forEach(t => {
        const key = t.originalName || t.file?.name || t.title;
        if (selectedTrackKeys.has(key)) {
          selectedTracksToUpload.push(t);
        }
      });
    });

    if (selectedTracksToUpload.length === 0) {
      alert("Please select at least one track to upload.");
      return;
    }

    setIsSyncModalOpen(false);
    await syncToDrive({ files: selectedTracksToUpload });
  };

  const downloadAndSaveDriveTrack = async (driveFile) => {
    try {
      setDownloadingTrackId(driveFile.id);
      const trackTitle = driveFile.appProperties?.title || driveFile.name;
      setDownloadStatus(`Downloading ${trackTitle}...`);
      const token = await getDriveToken();
      if (!token) throw new Error("No Drive token");
      const file = await downloadFileFromDrive(driveFile.id, driveFile.name, driveFile.mimeType, token);
      if (isElectron()) {
        const arrayBuffer = await file.arrayBuffer();
        
        // Find existing "Downloads" folder path if user already has one
        const existingDownloadsFolder = folders.find(f => f.name.toLowerCase() === 'downloads');
        const targetFolderPath = existingDownloadsFolder?.dirHandle?.path || null;
        
        const result = await window.wavvyElectron.saveDownload(driveFile.name, arrayBuffer, targetFolderPath);
        if (result && result.allTracks) {
          const appTracks = result.allTracks.map(electronTrackToAppTrack);
          
          let downloadFolder = folders.find(f => f.name.toLowerCase() === 'downloads' || f.dirHandle?.path === result.folderPath);
          let targetFolderId;
          
          if (downloadFolder) {
            targetFolderId = downloadFolder.id;
            appTracks.forEach(t => { t.folderId = targetFolderId; });
            const updatedFolder = { ...downloadFolder, files: appTracks };
            setFolders(prev => prev.map(f => f.id === targetFolderId ? updatedFolder : f));
          } else {
            const folderHandle = { name: 'Downloads', path: result.folderPath };
            const newFolder = await addFolder(folderHandle, appTracks);
            targetFolderId = newFolder.id;
            appTracks.forEach(t => { t.folderId = targetFolderId; });
          }

          // Merge tracks into electron library
          const otherTracks = (categorizedLibrary?.rawAll || categorizedLibrary?.all || []).filter(t => t.folderId !== targetFolderId);
          setElectronLibrary([...otherTracks, ...appTracks]);

          // Track is now on disk in Downloads folder, so isDriveTrackDownloaded() matches it automatically.
          markSessionTrackDownloaded(driveFile.id);

          setDownloadStatus(`Saved to Downloads folder!`);
        } else {
          throw new Error("Save failed or local folder inaccessible.");
        }
      } else {
        const url = URL.createObjectURL(file);
        const a = document.createElement('a');
        a.href = url;
        a.download = driveFile.name;
        a.click();
        URL.revokeObjectURL(url);
        // Mark downloaded in session state
        markSessionTrackDownloaded(driveFile.id);
        setDownloadStatus(`Download complete`);
      }
      setTimeout(() => setDownloadStatus(''), 3500);
    } catch (err) {
      console.error(err);
      setDownloadStatus("Download failed");
      setTimeout(() => setDownloadStatus(''), 3000);
    } finally {
      setDownloadingTrackId(null);
    }
  };

  // Get tracks for the active folder
  const getActiveFolderTracks = () => {
    if (!activeFolder) return [];
    // Use rawAll (un-deduped) so per-folder view shows every physical file in that folder
    const list = categorizedLibrary?.rawAll || categorizedLibrary?.all || [];
    return list.filter(t => t.folderId === activeFolder.id);
  };

  const renderFolderList = () => (
    <div key="folder-list" className="folder-grid fade-in-section">
      {folders.map(folder => (
        <div key={folder.id} className="folder-card" onClick={() => {
          if (folder.needsPermission) {
            requestFolderPermission(folder);
          } else {
            setActiveFolder(folder);
          }
        }}>
          <div className="folder-card-icon-wrapper">
            {folder.needsPermission ? (
              <LockOpen className="folder-card-lock" aria-hidden="true" />
            ) : (
              <span className="material-symbols-outlined folder-card-icon" style={{ fontVariationSettings: "'FILL' 1" }}>folder</span>
            )}
          </div>
          <div className="folder-card-info">
            <h3 className="folder-card-name" title={folder.name}>
              {folder.name.split(/[/\\]/).pop()}
            </h3>
            <span className="folder-card-count">
              {folder.needsPermission ? 'Tap to restore access' : `${(folder.files || []).length} tracks`}
            </span>
          </div>
          <button
            className="folder-card-remove"
            onClick={(e) => { e.stopPropagation(); setConfirmRemove(folder.id); }}
            aria-label="Remove folder"
          >
            <span className="material-symbols-outlined">delete</span>
          </button>
        </div>
      ))}
    </div>
  );

  const renderFolderTracks = () => {
    const tracks = getActiveFolderTracks();
    return (
      <div key={`folder-${activeFolder.id}`} className="fade-in-section" style={{ display: 'flex', flexDirection: 'column' }}>
        <div className="folder-detail-header-minimal" style={{ display: 'flex', flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
          <div>
            <h2 className="folder-detail-name">{activeFolder.name.split(/[/\\]/).pop()}</h2>
            <span className="folder-detail-count">{tracks.length} tracks</span>
          </div>
          {tracks.length > 0 && (
            <button
              className="primary-btn glow-effect"
              onClick={() => handleOpenSyncModal(activeFolder)}
              disabled={isSyncing}
            >
              <span className="material-symbols-outlined">cloud_upload</span>
              <span>Sync This Folder</span>
            </button>
          )}
        </div>
        <div className="track-list-premium">
          {tracks.length === 0 ? (
            <div className="empty-state-library">
              <span className="material-symbols-outlined text-4xl text-tertiary">music_off</span>
              <p>No tracks found in this folder.</p>
            </div>
          ) : (
            tracks.map((trackObj, index) => {
              const isActive = currentTrack?.name === trackObj.file?.name || currentTrack?.name === trackObj.originalName;
              return (
                <div 
                  key={index} 
                  className={`track-row group glow-hover ${isActive ? 'active' : ''}`}
                  draggable
                  onDragStart={(e) => {
                    const trackData = {
                      title: trackObj.title, artist: trackObj.artist, genre: trackObj.genre,
                      originalName: trackObj.originalName, coverArt: trackObj.coverArt,
                      album: trackObj.album, year: trackObj.year,
                    };
                    e.dataTransfer.setData('application/json', JSON.stringify(trackData));
                    e.dataTransfer.effectAllowed = 'copy';
                  }}
                  onClick={() => {
                    if (isActive) { togglePlayPause(); }
                    else { playQueueFromIndex(tracks, index, activeFolder.name); }
                  }}
                >
                  <div className="track-row-bg"></div>
                  <div className="track-icon-wrapper shadow-lg" style={{ overflow: 'hidden' }}>
                    {isActive && isPlaying ? (
                      <div className="eq-bars"><span></span><span></span><span></span></div>
                    ) : trackObj.coverArt ? (
                      <img src={trackObj.coverArt} alt="Cover" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : (
                      <span className="material-symbols-outlined text-on-primary-container text-3xl" style={{ fontVariationSettings: "'FILL' 1" }}>music_note</span>
                    )}
                  </div>
                  <div className="track-info">
                    <h3 className="track-title truncate">{trackObj.title}</h3>
                    <div className="track-meta-row">
                      <p className="track-meta truncate">{[trackObj.artist, trackObj.genre].filter(Boolean).join(' - ')}</p>
                      {trackObj.file?.size && (
                        <span className="track-size-chip" aria-label="File size">{(trackObj.file.size / (1024 * 1024)).toFixed(2)} MB</span>
                      )}
                    </div>
                  </div>
                  <button 
                    className="track-play-btn shadow-[0_0_20px_rgba(255,95,31,0.3)]"
                    onClick={(e) => {
                      e.stopPropagation();
                      if (isActive) { togglePlayPause(); }
                      else { playQueueFromIndex(tracks, index, activeFolder.name); }
                    }}
                  >
                    <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>{isActive && isPlaying ? 'pause' : 'play_arrow'}</span>
                  </button>
                  <div className="track-more-shell" onClick={(e) => e.stopPropagation()}>
                    <button type="button" className="track-more-btn" aria-label="Track options"
                      onClick={() => setOpenTrackMenu((current) => (current === trackObj.originalName ? null : trackObj.originalName))}
                    >
                      <span className="material-symbols-outlined">more_horiz</span>
                    </button>
                    {openTrackMenu === trackObj.originalName && (
                      <div className="track-more-menu" role="menu">
                        <button type="button" role="menuitem" onClick={() => openEditDetails(trackObj)}>
                          <span className="material-symbols-outlined">edit</span>
                          Edit details
                        </button>
                      </div>
                    )}
                  </div>
                </div>
              );
            })
          )}
        </div>
      </div>
    );
  };

  return (
    <div className="view-container library-view" style={{ display: 'flex', flexDirection: 'column', height: '100%', overflow: 'hidden' }}>
      <header className="library-header sticky-header">
        <div className="header-content" style={{ justifyContent: activeFolder ? 'flex-start' : 'space-between' }}>
          {activeFolder ? (
            <button className="folder-back-btn" onClick={() => setActiveFolder(null)}>
              <span className="material-symbols-outlined">arrow_back</span>
              <span>All Folders</span>
            </button>
          ) : (
            <>
              <h2 className="font-headline-md tracking-tight text-primary">Local Files</h2>
              <button className="primary-btn glow-effect" onClick={openDirectory}>
                <span className="material-symbols-outlined">create_new_folder</span>
                <span>Add Folder</span>
              </button>
            </>
          )}
        </div>
      </header>

      {!activeFolder && (
        <div className="library-title-section" style={{ padding: '0 64px', maxWidth: '1280px', margin: '0 auto', width: '100%', flexShrink: 0 }}>
          <h1 className="font-display-lg tracking-tighter">Your Library</h1>
          <div className="library-tabs-row">
            <div className="library-tabs">
              <button className={`library-tab ${activeTab === 'local' ? 'active' : ''}`} onClick={() => { setActiveTab('local'); setActiveFolder(null); }}>Local Tracks</button>
              <button className={`library-tab ${activeTab === 'drive' ? 'active' : ''}`} onClick={() => fetchDriveFiles(false)}>Google Drive</button>
            </div>
            {activeTab === 'local' && localAudioFiles.length > 0 && (
              <button className="primary-btn glow-effect sync-drive-btn" onClick={() => handleOpenSyncModal()} disabled={isSyncing}>
                <span className="material-symbols-outlined">cloud_upload</span>
                <span>{isSyncing ? 'Syncing...' : 'Sync to Drive'}</span>
              </button>
            )}
          </div>
        </div>
      )}

      <div className="library-scrollable" style={{ flex: 1, overflowY: 'auto', padding: '16px 64px 64px', maxWidth: '1280px', width: '100%', margin: '0 auto' }}>
        {isParsingLibrary && (
          <div className="metadata-scan-banner">
            <span className="material-symbols-outlined animate-spin">sync</span>
            <span>{metadataScanStatus || 'Scanning local files for metadata...'}</span>
          </div>
        )}
        {syncStatus && (
          <div className="metadata-scan-banner">
            <span className={`material-symbols-outlined ${isSyncing ? 'animate-spin' : ''}`}>{isSyncing ? 'sync' : 'cloud_done'}</span>
            <span>{syncStatus}</span>
          </div>
        )}
        {downloadStatus && (
          <div className="metadata-scan-banner">
            <span className={`material-symbols-outlined ${downloadingTrackId ? 'animate-spin' : ''}`}>{downloadingTrackId ? 'sync' : 'cloud_done'}</span>
            <span>{downloadStatus}</span>
          </div>
        )}

        {activeTab === 'local' && (
          <>
            {activeFolder ? renderFolderTracks() : (
              folders.length === 0 ? (
                <div className="empty-state-library">
                  <span className="material-symbols-outlined text-4xl text-tertiary">library_music</span>
                  <p>No local files loaded.</p>
                  <p className="hint">Click "Add Folder" to browse your local music.</p>
                </div>
              ) : renderFolderList()
            )}
          </>
        )}

        {/* Remove Folder Confirmation */}
        <ConfirmModal
          isOpen={!!confirmRemove}
          onClose={() => setConfirmRemove(null)}
          onConfirm={() => handleRemoveFolder(confirmRemove)}
          title="Remove Folder"
          message="This will remove the folder from your library. Your files on disk won't be affected."
          confirmText="Remove"
          cancelText="Cancel"
        />

        {editTrack && (
          <div className="track-edit-overlay" role="dialog" aria-modal="true">
            <div className="track-edit-modal">
              <div className="track-edit-head">
                <div>
                  <h3>Edit details</h3>
                  <p>{editTrack.originalName}</p>
                </div>
                <button type="button" className="track-edit-close" onClick={() => setEditTrack(null)} aria-label="Close">
                  <span className="material-symbols-outlined">close</span>
                </button>
              </div>
              <div className="track-edit-grid">
                <label>
                  <span>Title</span>
                  <input value={editDraft.title} onChange={(e) => setEditDraft((d) => ({ ...d, title: e.target.value }))} />
                </label>
                <label>
                  <span>Artist</span>
                  <input value={editDraft.artist} onChange={(e) => setEditDraft((d) => ({ ...d, artist: e.target.value }))} />
                </label>
                <label>
                  <span>Genre</span>
                  <input value={editDraft.genre} onChange={(e) => setEditDraft((d) => ({ ...d, genre: e.target.value }))} placeholder="e.g. Jazz" />
                </label>
              </div>
              <div className="track-edit-actions">
                <button type="button" className="track-edit-secondary" onClick={() => setEditTrack(null)}>Cancel</button>
                <button type="button" className="track-edit-primary" onClick={saveEditDetails}>Save</button>
              </div>
            </div>
          </div>
        )}

        {/* Sync to Google Drive Selection Modal */}
        {isSyncModalOpen && (
          <div className="track-edit-overlay" role="dialog" aria-modal="true" onClick={() => setIsSyncModalOpen(false)}>
            <div className="sync-modal-container" onClick={(e) => e.stopPropagation()}>
              <div className="sync-modal-header">
                <div className="sync-modal-title-wrap">
                  <div className="sync-modal-icon">
                    <span className="material-symbols-outlined">cloud_upload</span>
                  </div>
                  <div>
                    <h3>Sync to Google Drive</h3>
                    <p>Select folders or individual tracks to upload</p>
                  </div>
                </div>
                <button type="button" className="track-edit-close" onClick={() => setIsSyncModalOpen(false)} aria-label="Close">
                  <span className="material-symbols-outlined">close</span>
                </button>
              </div>

              <div className="sync-modal-toolbar">
                <button
                  type="button"
                  className="sync-toolbar-btn"
                  onClick={() => {
                    const allFolderIds = new Set(folders.map(f => f.id));
                    const allKeys = new Set(folders.flatMap(f => getFolderTracks(f).map(t => t.originalName || t.file?.name || t.title)));
                    setSelectedFolderIds(allFolderIds);
                    setSelectedTrackKeys(allKeys);
                  }}
                >
                  Select All
                </button>
                <button
                  type="button"
                  className="sync-toolbar-btn"
                  onClick={() => {
                    setSelectedFolderIds(new Set());
                    setSelectedTrackKeys(new Set());
                  }}
                >
                  Deselect All
                </button>
                <span className="sync-toolbar-count">
                  {selectedTrackKeys.size} track{selectedTrackKeys.size === 1 ? '' : 's'} selected
                </span>
              </div>

              <div className="sync-modal-list">
                {folders.map(folder => {
                  const folderTracks = getFolderTracks(folder);
                  const isFolderExpanded = expandedFolderIds.has(folder.id);
                  const selectedInFolder = folderTracks.filter(t => selectedTrackKeys.has(t.originalName || t.file?.name || t.title));
                  const isFullySelected = folderTracks.length > 0 && selectedInFolder.length === folderTracks.length;
                  const isPartiallySelected = selectedInFolder.length > 0 && selectedInFolder.length < folderTracks.length;
                  const folderTotalBytes = folderTracks.reduce((sum, t) => sum + (t.size || t.file?.size || 0), 0);

                  return (
                    <div key={folder.id} className="sync-folder-group">
                      <div className="sync-folder-row" onClick={() => toggleFolderSelect(folder)}>
                        <input
                          type="checkbox"
                          className="sync-checkbox"
                          checked={isFullySelected}
                          ref={el => { if (el) el.indeterminate = isPartiallySelected; }}
                          onChange={() => toggleFolderSelect(folder)}
                          onClick={(e) => e.stopPropagation()}
                        />
                        <span className="material-symbols-outlined sync-folder-icon" style={{ fontVariationSettings: "'FILL' 1" }}>folder</span>
                        <div className="sync-folder-info">
                          <span className="sync-folder-name">{folder.name.split(/[/\\]/).pop()}</span>
                          <span className="sync-folder-meta">
                            {folderTracks.length} track{folderTracks.length === 1 ? '' : 's'} • {(folderTotalBytes / (1024 * 1024)).toFixed(1)} MB
                          </span>
                        </div>
                        <button
                          type="button"
                          className="sync-expand-btn"
                          onClick={(e) => { e.stopPropagation(); toggleFolderExpand(folder.id); }}
                          aria-label="Toggle tracks"
                        >
                          <span className="material-symbols-outlined">
                            {isFolderExpanded ? 'expand_less' : 'expand_more'}
                          </span>
                        </button>
                      </div>

                      {isFolderExpanded && (
                        <div className="sync-track-list">
                          {folderTracks.map(trackObj => {
                            const key = trackObj.originalName || trackObj.file?.name || trackObj.title;
                            const isTrackSelected = selectedTrackKeys.has(key);
                            const isUploaded = isTrackOnDrive(trackObj);
                            const trackBytes = trackObj.size || trackObj.file?.size || 0;

                            return (
                              <div
                                key={key}
                                className={`sync-track-row ${isTrackSelected ? 'selected' : ''}`}
                                onClick={() => toggleTrackSelect(trackObj, folder)}
                              >
                                <input
                                  type="checkbox"
                                  className="sync-checkbox"
                                  checked={isTrackSelected}
                                  onChange={() => toggleTrackSelect(trackObj, folder)}
                                  onClick={(e) => e.stopPropagation()}
                                />
                                <div className="sync-track-info">
                                  <span className="sync-track-title truncate">{trackObj.title || key}</span>
                                  <span className="sync-track-artist truncate">
                                    {[
                                      (trackObj.artist && trackObj.artist !== 'Unknown Artist') ? trackObj.artist : '',
                                      (trackObj.genre && trackObj.genre !== 'Unknown') ? trackObj.genre : ''
                                    ].filter(Boolean).join(' • ') || 'Local Audio'}
                                  </span>
                                </div>
                                <div className="sync-track-end">
                                  {isUploaded && (
                                    <span className="sync-badge-uploaded">
                                      <span className="material-symbols-outlined">cloud_done</span>
                                      <span>Uploaded</span>
                                    </span>
                                  )}
                                  <span className="sync-track-size">
                                    {(trackBytes / (1024 * 1024)).toFixed(1)} MB
                                  </span>
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>

              <div className="sync-modal-footer">
                <button type="button" className="track-edit-secondary" onClick={() => setIsSyncModalOpen(false)}>
                  Cancel
                </button>
                <button
                  type="button"
                  className="primary-btn glow-effect"
                  disabled={selectedTrackKeys.size === 0 || isSyncing}
                  onClick={handleStartSync}
                >
                  <span className="material-symbols-outlined">cloud_upload</span>
                  <span>Upload Selected ({selectedTrackKeys.size})</span>
                </button>
              </div>
            </div>
          </div>
        )}

        {activeTab === 'drive' && (
          <div className="fade-in-section" style={{ display: 'flex', flexDirection: 'column' }}>
            {driveFiles.length > 0 && (
              <div className="drive-tab-toolbar">
                <span className="drive-tab-count">
                  {driveFiles.length} track{driveFiles.length === 1 ? '' : 's'} on Google Drive
                </span>
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                  {driveSessionExpired && (
                    <button
                      type="button"
                      className="drive-filter-pill"
                      style={{ borderColor: 'rgba(245, 158, 11, 0.5)', color: '#fbbf24', background: 'rgba(245, 158, 11, 0.08)' }}
                      onClick={() => fetchDriveFiles(true)}
                      title="Google Drive session expired. Click to refresh connection."
                    >
                      <span className="material-symbols-outlined" style={{ fontSize: '16px' }}>sync_problem</span>
                      <span>Session Expired • Reconnect</span>
                    </button>
                  )}
                  <button
                    type="button"
                    className={`drive-filter-pill ${showAllDriveFiles ? 'active' : ''}`}
                    onClick={() => setShowAllDriveFiles(prev => !prev)}
                  >
                    <span className="material-symbols-outlined">{showAllDriveFiles ? 'visibility' : 'filter_list'}</span>
                    <span>{showAllDriveFiles ? 'Showing all tracks' : 'Hide downloaded'}</span>
                  </button>
                </div>
              </div>
            )}

            <div className="track-list-premium">
              {isLoadingDrive ? (
                <div className="empty-state-library">
                  <span className="material-symbols-outlined text-4xl text-tertiary animate-spin">sync</span>
                  <p>Fetching from Google Drive...</p>
                </div>
              ) : driveFiles.length === 0 ? (
                <div className="empty-state-library">
                  {driveSessionExpired ? (
                    <>
                      <span className="material-symbols-outlined text-4xl text-primary" style={{ fontVariationSettings: "'FILL' 1" }}>cloud_sync</span>
                      <p>Google Drive Session Expired</p>
                      <p className="hint">Your Google Drive session has expired. Reconnect to load your cloud music library.</p>
                      <button
                        type="button"
                        className="primary-btn glow-effect"
                        style={{ marginTop: '16px' }}
                        onClick={() => fetchDriveFiles(true)}
                      >
                        <span className="material-symbols-outlined">login</span>
                        <span>Reconnect Google Drive</span>
                      </button>
                    </>
                  ) : (
                    <>
                      <span className="material-symbols-outlined text-4xl text-tertiary">cloud_off</span>
                      <p>No tracks found in your Google Drive.</p>
                      <p className="hint">Sync local folders to access them anywhere.</p>
                    </>
                  )}
                </div>
              ) : (!showAllDriveFiles && driveFiles.filter(file => !isDriveTrackDownloaded(file)).length === 0) ? (
                <div className="empty-state-library">
                  <span className="material-symbols-outlined text-4xl text-primary" style={{ fontVariationSettings: "'FILL' 1" }}>cloud_done</span>
                  <p>All Tracks Downloaded</p>
                  <p className="hint">Available offline in your Downloads library.</p>
                  <button
                    type="button"
                    className="drive-filter-pill active"
                    style={{ marginTop: '14px' }}
                    onClick={() => setShowAllDriveFiles(true)}
                  >
                    <span className="material-symbols-outlined">visibility</span>
                    <span>View All Tracks ({driveFiles.length})</span>
                  </button>
                </div>
              ) : (
                (showAllDriveFiles ? driveFiles : driveFiles.filter(file => !isDriveTrackDownloaded(file))).map((file) => {
                  const displayTitle = file.appProperties?.title || file.name.replace(/\.[^/.]+$/, "");
                  const displayArtist = (file.appProperties?.artist && file.appProperties.artist !== 'Unknown Artist')
                    ? file.appProperties.artist
                    : 'Google Drive';
                  const displayGenre = (file.appProperties?.genre && file.appProperties.genre !== 'Unknown')
                    ? file.appProperties.genre
                    : '';
                  const metaString = [displayArtist, displayGenre].filter(Boolean).join(' • ');
                  const isActive = currentTrack?.title === displayTitle || currentTrack?.title === file.name.replace(/\.[^/.]+$/, "");
                  const isDownloaded = isDriveTrackDownloaded(file);

                  return (
                    <div 
                      key={file.id} 
                      className={`track-row group glow-hover ${isActive ? 'active' : ''}`}
                      onClick={() => { if (isActive) togglePlayPause(); else playDriveTrack(file); }}
                    >
                      <div className="track-row-bg"></div>
                      <div className="track-icon-wrapper shadow-lg">
                        {isActive && isPlaying ? (
                          <div className="eq-bars"><span></span><span></span><span></span></div>
                        ) : (
                          <span className="material-symbols-outlined text-on-primary-container text-3xl" style={{ fontVariationSettings: "'FILL' 1" }}>cloud</span>
                        )}
                      </div>
                      <div className="track-info">
                        <h3 className="track-title truncate">{displayTitle}</h3>
                        <div className="track-meta-row">
                          <p className="track-meta truncate">{metaString}</p>
                          <span className="track-size-chip" aria-label="File size">
                            {file.size ? (file.size / (1024 * 1024)).toFixed(2) + ' MB' : '—'}
                          </span>
                        </div>
                      </div>
                      {isDownloaded ? (
                        <div className="track-downloaded-pill" title="Saved to Downloads folder">
                          <span className="material-symbols-outlined">check_circle</span>
                          <span>Downloaded</span>
                        </div>
                      ) : (
                        <button 
                          className="track-play-btn shadow-[0_0_20px_rgba(255,95,31,0.3)]"
                          disabled={downloadingTrackId === file.id}
                          onClick={(e) => {
                            e.stopPropagation();
                            if (isActive && isPlaying) { togglePlayPause(); }
                            else { downloadAndSaveDriveTrack(file); }
                          }}
                        >
                          <span className={`material-symbols-outlined ${downloadingTrackId === file.id ? 'animate-spin' : ''}`} style={{ fontVariationSettings: "'FILL' 1" }}>
                            {downloadingTrackId === file.id ? 'sync' : (isActive && isPlaying ? 'pause' : 'download')}
                          </span>
                        </button>
                      )}
                    </div>
                  );
                })
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export default FolderBrowser;
