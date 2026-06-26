import { useState, useContext, useEffect, useRef } from 'react';
import { AudioContext } from '../store/AudioContext';
import { AuthContext } from '../store/AuthContext';
import { useAppSettings } from '../store/AppSettingsContext';
import { uploadFileToDrive, listDriveAudioFiles, downloadFileFromDrive } from '../utils/googleDrive';
import { set } from 'idb-keyval';
import { FolderOpen, LockOpen, Trash2 } from 'lucide-react';
import { electronTrackToAppTrack, isElectron } from '../utils/electronBridge';
import ConfirmModal from '../components/ConfirmModal';
import './FolderBrowser.css';

// Cache drive files so they survive tab switches
let driveFilesCache = [];
const UPLOADED_FILES_KEY = 'wavvy_drive_uploaded_files';
const LAST_DRIVE_SYNC_KEY = 'wavvy_last_drive_sync';

const getUploadKey = (item) => {
  const file = item.file || item;
  return `${file.name}:${file.size || 0}:${file.lastModified || 0}`;
};
const formatBytes = (bytes = 0) => {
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

const FolderBrowser = () => {
  const [driveFiles, setDriveFiles] = useState(driveFilesCache);
  const [activeTab, setActiveTab] = useState('local');
  const [isSyncing, setIsSyncing] = useState(false);
  const [isLoadingDrive, setIsLoadingDrive] = useState(false);
  const [syncStatus, setSyncStatus] = useState('');
  const autoSyncSignatureRef = useRef('');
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
    addFolder,
    removeFolder,
  } = useContext(AudioContext);
  const { user, getDriveToken } = useContext(AuthContext);
  const { settings } = useAppSettings();
  const [openTrackMenu, setOpenTrackMenu] = useState(null);
  const [editTrack, setEditTrack] = useState(null);
  const [editDraft, setEditDraft] = useState({ title: '', artist: '', genre: '' });

  useEffect(() => {
    if (!openTrackMenu) return undefined;
    const handle = () => setOpenTrackMenu(null);
    window.addEventListener('click', handle);
    return () => window.removeEventListener('click', handle);
  }, [openTrackMenu]);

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
        const existingTracks = categorizedLibrary.all.filter(t => t.folderId !== folder.id);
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
          const appTracks = tracks.map(electronTrackToAppTrack);
          setElectronLibrary(appTracks);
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

  const syncToDrive = async ({ automatic = false } = {}) => {
    if (!user) {
      if (!automatic) alert("Please log in first!");
      return;
    }
    if (localAudioFiles.length === 0) return;
    
    setIsSyncing(true);
    setSyncStatus(automatic ? 'Auto-uploading new tracks...' : 'Syncing new tracks...');
    try {
      const token = await getDriveToken();
      if (!token) throw new Error("Could not get Google Drive access");

      const uploadedFiles = readUploadedFiles();
      const filesToUpload = localAudioFiles.filter((file) => !uploadedFiles.has(getUploadKey(file)));

      if (filesToUpload.length === 0) {
        setSyncStatus('Drive already up to date');
        if (!automatic) window.setTimeout(() => setSyncStatus(''), 2200);
        return;
      }

      const totalBytes = filesToUpload.reduce((sum, item) => {
        const f = item.file || item;
        return sum + (f.size || 0);
      }, 0);
      let uploadedBytes = 0;
      let skippedCount = 0;

      for (let fileIndex = 0; fileIndex < filesToUpload.length; fileIndex += 1) {
        const item = filesToUpload[fileIndex];
        const file = item.file || item;
        
        const trackMeta = categorizedLibrary?.all?.find(t => (t.originalName === file.name || t.file?.name === file.name)) || item;

        const appProperties = {};
        if (trackMeta.title) appProperties.title = String(trackMeta.title);
        if (trackMeta.artist) appProperties.artist = String(trackMeta.artist);
        if (trackMeta.genre) appProperties.genre = String(trackMeta.genre);

        let previousLoaded = 0;
        const result = await uploadFileToDrive(file, token, ({ loadedBytes }) => {
          const delta = Math.max(0, loadedBytes - previousLoaded);
          previousLoaded = loadedBytes;
          uploadedBytes += delta;
          const progressPercent = totalBytes > 0 ? Math.min(100, (uploadedBytes / totalBytes) * 100) : 100;
          setSyncStatus(
            `Syncing ${fileIndex + 1}/${filesToUpload.length} (${progressPercent.toFixed(1)}%) • ` +
            `${formatBytes(uploadedBytes)} / ${formatBytes(totalBytes)}`
          );
        }, Object.keys(appProperties).length > 0 ? appProperties : null);
        if (result?.skipped) {
          skippedCount += 1;
        }
        uploadedBytes = Math.max(uploadedBytes, filesToUpload.slice(0, fileIndex + 1).reduce((sum, it) => {
          const f = it.file || it;
          return sum + (f.size || 0);
        }, 0));
        const progressPercent = totalBytes > 0 ? Math.min(100, (uploadedBytes / totalBytes) * 100) : 100;
        setSyncStatus(
          `Syncing ${fileIndex + 1}/${filesToUpload.length} (${progressPercent.toFixed(1)}%) • ` +
          `${formatBytes(uploadedBytes)} / ${formatBytes(totalBytes)}`
        );
        uploadedFiles.add(getUploadKey(file));
      }
      localStorage.setItem(UPLOADED_FILES_KEY, JSON.stringify([...uploadedFiles]));
      localStorage.setItem(LAST_DRIVE_SYNC_KEY, String(Date.now()));
      driveFilesCache = [];
      const uploadedCount = filesToUpload.length - skippedCount;
      const skippedMsg = skippedCount > 0 ? ` (${skippedCount} duplicate${skippedCount === 1 ? '' : 's'} skipped)` : '';
      setSyncStatus(`${uploadedCount} track${uploadedCount === 1 ? '' : 's'} synced to Drive${skippedMsg}`);
      window.setTimeout(() => setSyncStatus(''), 2600);
    } catch (err) {
      console.error(err);
      if (err.message && (err.message.includes('401') || err.message.includes('UNAUTHENTICATED'))) {
        localStorage.removeItem('wavvy_drive_token');
        setSyncStatus("Session expired. Click Sync again to reconnect.");
        if (!automatic) alert("Your Google Drive session has expired. Please click 'Sync to Drive' again to re-authenticate.");
      } else {
        setSyncStatus("Drive sync failed");
        if (!automatic) alert("Error syncing: " + err.message);
      }
    } finally {
      setIsSyncing(false);
    }
  };

  useEffect(() => {
    if (!settings.autoUpload || settings.syncFrequency === 'manual' || !user || localAudioFiles.length === 0) {
      return;
    }
    const now = Date.now();
    const lastSync = Number(localStorage.getItem(LAST_DRIVE_SYNC_KEY) || 0);
    if (settings.syncFrequency === '12h' && now - lastSync < 12 * 60 * 60 * 1000) {
      return;
    }
    const signature = `${settings.syncFrequency}:${localAudioFiles.map(getUploadKey).join('|')}`;
    if (autoSyncSignatureRef.current === signature) return;
    autoSyncSignatureRef.current = signature;
    syncToDrive({ automatic: true });
  }, [settings.autoUpload, settings.syncFrequency, user, localAudioFiles]);

  const fetchDriveFiles = async () => {
    if (!user) return alert("Please log in first!");
    setActiveTab('drive');
    if (driveFilesCache.length > 0) return;
    setIsLoadingDrive(true);
    try {
      const token = await getDriveToken();
      if (!token) throw new Error("Could not get Google Drive access");
      const files = await listDriveAudioFiles(token);
      driveFilesCache = files || [];
      setDriveFiles(driveFilesCache);
    } catch (err) {
      console.error(err);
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
      const file = await downloadFileFromDrive(driveFile.id, driveFile.name, driveFile.mimeType, token);
      playTrack(file, "Google Drive");
    } catch (err) {
      console.error("Failed to download and play track:", err);
    } finally {
      setDownloadingTrackId(null);
    }
  };

  const downloadAndSaveDriveTrack = async (driveFile) => {
    try {
      setDownloadingTrackId(driveFile.id);
      setSyncStatus(`Downloading ${driveFile.name}...`);
      const token = await getDriveToken();
      if (!token) throw new Error("No Drive token");
      const file = await downloadFileFromDrive(driveFile.id, driveFile.name, driveFile.mimeType, token);
      if (isElectron()) {
        const arrayBuffer = await file.arrayBuffer();
        const result = await window.wavvyElectron.saveDownload(driveFile.name, arrayBuffer);
        if (result && result.allTracks) {
           const appTracks = result.allTracks.map(electronTrackToAppTrack);
           // Tag with first folder's ID since saveDownload uses the saved musicFolderPath
           const targetFolder = folders[0];
           if (targetFolder) appTracks.forEach(t => t.folderId = targetFolder.id);
           const otherTracks = categorizedLibrary.all.filter(t => t.folderId !== targetFolder?.id);
           setElectronLibrary([...otherTracks, ...appTracks]);
           setSyncStatus(`Saved to Local Library!`);
        } else {
           throw new Error("Local folder not set or save failed.");
        }
      } else {
        const url = URL.createObjectURL(file);
        const a = document.createElement('a');
        a.href = url;
        a.download = driveFile.name;
        a.click();
        URL.revokeObjectURL(url);
        setSyncStatus(`Download complete`);
      }
      setTimeout(() => setSyncStatus(''), 3000);
    } catch (err) {
      console.error(err);
      setSyncStatus("Download failed");
      setTimeout(() => setSyncStatus(''), 3000);
    } finally {
      setDownloadingTrackId(null);
    }
  };

  // Get tracks for the active folder
  const getActiveFolderTracks = () => {
    if (!activeFolder) return [];
    // We now use the unique folderId assigned to each track to perfectly match it to its folder
    return categorizedLibrary.all.filter(t => t.folderId === activeFolder.id);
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
        <div className="folder-detail-header-minimal">
          <h2 className="folder-detail-name">{activeFolder.name.split(/[/\\]/).pop()}</h2>
          <span className="folder-detail-count">{tracks.length} tracks</span>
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
              <button className={`library-tab ${activeTab === 'drive' ? 'active' : ''}`} onClick={fetchDriveFiles}>Google Drive</button>
            </div>
            {activeTab === 'local' && localAudioFiles.length > 0 && (
              <button className="primary-btn glow-effect sync-drive-btn" onClick={() => syncToDrive()} disabled={isSyncing}>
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

        {activeTab === 'drive' && (
          <div className="track-list-premium">
            {isLoadingDrive ? (
              <div className="empty-state-library">
                <span className="material-symbols-outlined text-4xl text-tertiary animate-spin">sync</span>
                <p>Fetching from Google Drive...</p>
              </div>
            ) : driveFiles.length === 0 ? (
              <div className="empty-state-library">
                <span className="material-symbols-outlined text-4xl text-tertiary">cloud_off</span>
                <p>No tracks found in your Google Drive.</p>
                <p className="hint">Sync local folders to access them anywhere.</p>
              </div>
            ) : (
              driveFiles.map((file) => {
                const isActive = currentTrack?.title === file.name.replace(/\.[^/.]+$/, "");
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
                      <h3 className="track-title truncate">{file.name}</h3>
                      <div className="track-meta-row">
                        <p className="track-meta truncate">Google Drive</p>
                        <span className="track-size-chip" aria-label="File size">
                          {file.size ? (file.size / (1024 * 1024)).toFixed(2) + ' MB' : '—'}
                        </span>
                      </div>
                    </div>
                    <button 
                      className="track-play-btn shadow-[0_0_20px_rgba(255,95,31,0.3)]"
                      disabled={downloadingTrackId === file.id}
                      onClick={(e) => {
                        e.stopPropagation();
                        if (isActive && isPlaying) { togglePlayPause(); }
                        else { downloadAndSaveDriveTrack(file); }
                      }}
                    >
                      <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>
                        {downloadingTrackId === file.id ? 'syncing' : (isActive && isPlaying ? 'pause' : 'download')}
                      </span>
                    </button>
                  </div>
                );
              })
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default FolderBrowser;
