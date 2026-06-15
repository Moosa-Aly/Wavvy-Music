import { useContext, useState, useRef } from 'react';
import { PlaylistContext } from '../store/PlaylistContext';
import { AudioContext } from '../store/AudioContext';
import { useVinylRotation } from '../hooks/useVinylRotation';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import ConfirmModal from '../components/ConfirmModal';
import './PlaylistView.css';

const PlaylistView = ({ playlistId, onBack }) => {
  const { playlists, removeTrackFromPlaylist, renamePlaylist, reorderPlaylistTracks, deletePlaylist } = useContext(PlaylistContext);
  const { playQueueFromIndex, currentTrack, currentContextId, playlistRunId, isPlaying, categorizedLibrary } = useContext(AudioContext);
  const [isEditing, setIsEditing] = useState(false);
  const [editName, setEditName] = useState('');
  const [dragIdx, setDragIdx] = useState(null);
  const [dragOverIdx, setDragOverIdx] = useState(null);
  const [showDeleteModal, setShowDeleteModal] = useState(false);
  const nameInputRef = useRef(null);

  const playlist = playlists.find(p => p.id === playlistId);
  if (!playlist) {
    return (
      <div className="view-container playlist-view">
        <div className="playlist-empty-state">
          <span className="material-symbols-outlined" style={{ fontSize: 64, color: 'var(--color-tertiary)' }}>playlist_remove</span>
          <h2>Playlist not found</h2>
          <button className="primary-btn glow-effect" onClick={onBack}>Go Back</button>
        </div>
      </div>
    );
  }

  const handleRename = () => {
    if (editName.trim()) {
      renamePlaylist(playlistId, editName.trim());
    }
    setIsEditing(false);
  };

  const startEditing = () => {
    setEditName(playlist.name);
    setIsEditing(true);
    setTimeout(() => nameInputRef.current?.focus(), 50);
  };

  const handlePlayAll = () => {
    if (playlist.tracks.length === 0) return;
    // Map playlist tracks back to library tracks (so we have File objects for playback)
    const libraryTracks = playlist.tracks.map(pt => {
      const match = categorizedLibrary.all.find(lt => lt.originalName === pt.originalName);
      return match || pt;
    }).filter(t => t.file); // Only playable tracks with File objects
    
    if (libraryTracks.length > 0) {
      playQueueFromIndex(libraryTracks, 0, playlist.name, playlist.id);
    } else {
      alert('No playable tracks found. Make sure you have loaded the local folder first in Library.');
    }
  };

  const handlePlayFromIndex = (index) => {
    const libraryTracks = playlist.tracks.map(pt => {
      const match = categorizedLibrary.all.find(lt => lt.originalName === pt.originalName);
      return match || pt;
    }).filter(t => t.file);
    
    // Find the actual index in the filtered list
    const pt = playlist.tracks[index];
    const actualIdx = libraryTracks.findIndex(lt => lt.originalName === pt.originalName);
    if (actualIdx >= 0) {
      playQueueFromIndex(libraryTracks, actualIdx, playlist.name, playlist.id);
    }
  };

  const handleDelete = () => {
    setShowDeleteModal(true);
  };

  const confirmDelete = () => {
    deletePlaylist(playlistId);
    onBack();
  };

  // Drag and drop reorder within playlist
  const handleDragStart = (e, index) => {
    setDragIdx(index);
    e.dataTransfer.effectAllowed = 'move';
  };

  const handleDragOver = (e, index) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
    setDragOverIdx(index);
  };

  const handleDrop = (e, index) => {
    e.preventDefault();
    if (dragIdx !== null && dragIdx !== index) {
      reorderPlaylistTracks(playlistId, dragIdx, index);
    }
    setDragIdx(null);
    setDragOverIdx(null);
  };

  const handleDragEnd = () => {
    setDragIdx(null);
    setDragOverIdx(null);
  };

  // Generate cover art collage from first 4 tracks
  const coverArts = playlist.tracks
    .filter(t => t.coverArt)
    .slice(0, 4)
    .map(t => t.coverArt);
  const isPlaylistCurrent = currentContextId === playlist.id;
  const vinylRotation = useVinylRotation({
    rotationKey: `playlist-${playlist.id}`,
    isCurrent: isPlaylistCurrent,
    isPlaying,
    resetSignal: playlistRunId,
  });
  const vinylLabelArt = playlist.coverArt || coverArts[0] || '';

  return (
    <div className="view-container playlist-view">
      <WavvyCornerBrand />

      <div className="playlist-content">
        {/* Hero Header */}
        <div className="playlist-hero">
          <button className="playlist-back-btn" onClick={onBack}>
            <span className="material-symbols-outlined">arrow_back</span>
          </button>

          <div className="playlist-hero-inner">
            {/* Cover Art Collage */}
            <div className="playlist-cover-collage vinyl-cover-shell">
              <div
                ref={vinylRotation.ref}
                className={`playlist-vinyl-cover ${isPlaylistCurrent && isPlaying ? 'is-spinning' : ''}`}
                style={vinylRotation.style}
                aria-label={`${playlist.name} vinyl record`}
              >
                <span className="vinyl-highlight" />
                <span className={`vinyl-label ${vinylLabelArt ? 'has-art' : ''}`}>
                  {vinylLabelArt ? (
                    <img src={vinylLabelArt} alt="" />
                  ) : (
                    <span className="material-symbols-outlined">queue_music</span>
                  )}
                </span>
              </div>
              <span className={`vinyl-reader ${isPlaylistCurrent ? 'is-engaged' : ''}`} aria-hidden="true">
                <span />
              </span>
            </div>

            {/* Playlist Info */}
            <div className="playlist-info">
              <span className="playlist-badge">PLAYLIST</span>
              {isEditing ? (
                <input
                  ref={nameInputRef}
                  className="playlist-name-input"
                  value={editName}
                  onChange={(e) => setEditName(e.target.value)}
                  onBlur={handleRename}
                  onKeyDown={(e) => e.key === 'Enter' && handleRename()}
                />
              ) : (
                <h1 className="playlist-name" onClick={startEditing}>
                  {playlist.name}
                  <span className="material-symbols-outlined edit-hint">edit</span>
                </h1>
              )}
              <p className="playlist-meta">
                {playlist.tracks.length} {playlist.tracks.length === 1 ? 'track' : 'tracks'}
                {playlist.tracks.length > 0 && (
                  <span> · {Math.ceil(playlist.tracks.length * 3.5)} min est.</span>
                )}
              </p>
              {playlist.description && <p className="playlist-description">{playlist.description}</p>}
              <div className="playlist-actions">
                <button className="playlist-play-btn glow-effect" onClick={handlePlayAll} disabled={playlist.tracks.length === 0}>
                  <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>play_arrow</span>
                  Play All
                </button>
                <button className="playlist-action-icon" onClick={handleDelete} title="Delete playlist">
                  <span className="material-symbols-outlined">delete</span>
                </button>
              </div>
            </div>
          </div>
        </div>

        {/* Track List */}
        <div className="playlist-tracks">
          {playlist.tracks.length === 0 ? (
            <div className="playlist-empty-tracks">
              <span className="material-symbols-outlined" style={{ fontSize: 48, color: 'var(--color-tertiary)' }}>queue_music</span>
              <h3>No tracks yet</h3>
              <p>Drag tracks from your Library or Search results onto this playlist in the sidebar.</p>
            </div>
          ) : (
            playlist.tracks.map((track, index) => {
              const isActive = currentTrack?.name === track.originalName;
              const isDragging = dragIdx === index;
              const isDragOver = dragOverIdx === index;
              // Try to get artist from library track if not in playlist track
              const libraryTrack = categorizedLibrary.all.find(lt => lt.originalName === track.originalName);
              const displayArtist = track.artist || libraryTrack?.artist || 'Unknown Artist';
              return (
                <div
                  key={track.id}
                  className={`playlist-track-row ${isActive ? 'active' : ''} ${isDragging ? 'dragging' : ''} ${isDragOver ? 'drag-over' : ''}`}
                  draggable
                  onDragStart={(e) => handleDragStart(e, index)}
                  onDragOver={(e) => handleDragOver(e, index)}
                  onDrop={(e) => handleDrop(e, index)}
                  onDragEnd={handleDragEnd}
                  onClick={() => handlePlayFromIndex(index)}
                >
                  <span className="track-index">{index + 1}</span>
                  <div className="track-icon-wrapper">
                    {isActive && isPlaying ? (
                      <div className="eq-bars"><span></span><span></span><span></span></div>
                    ) : (
                      <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1", color: 'var(--color-primary)' }}>music_note</span>
                    )}
                  </div>
                  <div className="track-details-col">
                    <span className="track-title">{track.title}</span>
                    <span className="track-artist">{displayArtist}</span>
                  </div>
                  <div className="track-row-actions">
                    <span className="material-symbols-outlined drag-handle">drag_indicator</span>
                    <button
                      className="remove-track-btn"
                      onClick={(e) => { e.stopPropagation(); removeTrackFromPlaylist(playlistId, track.id); }}
                      title="Remove from playlist"
                    >
                      <span className="material-symbols-outlined">close</span>
                    </button>
                  </div>
                </div>
              );
            })
          )}
        </div>
      </div>

      <ConfirmModal
        isOpen={showDeleteModal}
        onClose={() => setShowDeleteModal(false)}
        onConfirm={confirmDelete}
        title="Delete Playlist"
        message={`Are you sure you want to delete "${playlist.name}"? This action cannot be undone.`}
        confirmText="Delete"
        cancelText="Cancel"
      />
    </div>
  );
};

export default PlaylistView;
