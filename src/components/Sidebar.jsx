import { useContext, useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { AuthContext } from '../store/AuthContext';
import { AudioContext } from '../store/AudioContext';
import { PlaylistContext } from '../store/PlaylistContext';
import { useVinylRotation } from '../hooks/useVinylRotation';
import './Sidebar.css';
import '../views/ProfileSettings.css';

const readSavedDisplayName = () => {
  try {
    const profile = JSON.parse(localStorage.getItem('wavvy_profile_settings') || '{}');
    return profile.displayName || '';
  } catch {
    return '';
  }
};

const PlaylistVinylIcon = ({ rotationKey, isCurrent, isPlaying, resetSignal }) => {
  const vinylRotation = useVinylRotation({ rotationKey, isCurrent, isPlaying, resetSignal });

  return (
    <span
      ref={vinylRotation.ref}
      className={`playlist-vinyl-icon ${isCurrent && isPlaying ? 'is-spinning' : ''}`}
      style={vinylRotation.style}
      aria-hidden="true"
    >
      <span />
    </span>
  );
};

const Sidebar = ({ activeView, setActiveView }) => {
  const { logout, user } = useContext(AuthContext);
  const { currentContextId, playlistRunId, isPlaying } = useContext(AudioContext);
  const { playlists, addTrackToPlaylist } = useContext(PlaylistContext);
  
  const [dragOverPlaylistId, setDragOverPlaylistId] = useState(null);
  const [savedDisplayName, setSavedDisplayName] = useState(readSavedDisplayName);
  const [showLogoutConfirm, setShowLogoutConfirm] = useState(false);

  useEffect(() => {
    const handleProfileUpdate = (event) => {
      setSavedDisplayName(event.detail?.displayName || readSavedDisplayName());
    };

    window.addEventListener('wavvy_profile_updated', handleProfileUpdate);
    return () => window.removeEventListener('wavvy_profile_updated', handleProfileUpdate);
  }, []);

  const handleCreatePlaylist = () => {
    setActiveView('create-playlist');
  };

  const openProfileSettings = () => {
    setActiveView('profile-settings');
  };

  const handleProfileKeyDown = (e) => {
    if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      openProfileSettings();
    }
  };

  const handleDragOver = (e, id) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'copy';
    setDragOverPlaylistId(id);
  };

  const handleDrop = (e, id) => {
    e.preventDefault();
    setDragOverPlaylistId(null);
    try {
      const trackData = JSON.parse(e.dataTransfer.getData('application/json'));
      
      // If it's just basic info, we need to find the full track in the library to get the File object
      // wait, addTrackToPlaylist just needs metadata to save to IndexedDB!
      addTrackToPlaylist(id, trackData);
      
      // Optional: Show a tiny success toast or visual cue here
    } catch (err) {
      console.warn("Failed to drop track", err);
    }
  };

  const handleDragLeave = () => {
    setDragOverPlaylistId(null);
  };

  const navItems = [
    { id: 'search', label: 'Search', icon: 'search' },
    { id: 'home', label: 'Player', icon: 'play_circle', fill: true },
    { id: 'folders', label: 'Library', icon: 'library_music' },
    { id: 'lyrics', label: 'Lyrics', icon: 'lyrics', fill: true },
    { id: 'visualizer', label: 'Visualizer', icon: 'waves', fill: true },
    { id: 'effects', label: 'Effects', icon: 'graphic_eq' },
    { id: 'social', label: 'Together', icon: 'group', fill: true },
  ];
  const isLikedCurrent = currentContextId === 'liked-songs';

  return (
    <nav className="sidebar">
      {/* Ambient side glow */}
      <div className="ambient-side-glow"></div>

      <div className="brand" style={{ gap: '16px' }}>
        {user && user.photoURL ? (
          <img
            src={user.photoURL}
            alt="Profile"
            className="logo-circle profile-trigger-avatar"
            referrerPolicy="no-referrer"
            role="button"
            tabIndex={0}
            title="Open profile settings"
            onClick={openProfileSettings}
            onKeyDown={handleProfileKeyDown}
            style={{ width: '40px', height: '40px', borderRadius: '50%' }}
          />
        ) : (
          <span
            className="material-symbols-outlined text-primary-container profile-trigger-avatar"
            role="button"
            tabIndex={0}
            title="Open profile settings"
            onClick={openProfileSettings}
            onKeyDown={handleProfileKeyDown}
            style={{ fontVariationSettings: "'FILL' 1", fontSize: '32px' }}
          >
            account_circle
          </span>
        )}
        <h2 style={{ fontFamily: "'Outfit', sans-serif", fontWeight: 600, letterSpacing: '-0.02em', fontSize: '20px', margin: 0, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {savedDisplayName || (user ? (user.displayName || 'User') : 'Guest')}
        </h2>
      </div>
      
      <div className="nav-menu">
        {navItems.map((item) => {
          const isActive = activeView === item.id;
          return (
            <button 
              key={item.id}
              className={`nav-btn ${isActive ? 'active heat-glow' : ''}`}
              onClick={() => setActiveView(item.id)}
            >
              <div className="nav-btn-bg"></div>
              <span 
                className="material-symbols-outlined nav-icon" 
                style={isActive || item.fill ? { fontVariationSettings: "'FILL' 1" } : {}}
              >
                {item.icon}
              </span>
              <span className="nav-label">{item.label}</span>
            </button>
          );
        })}

        {/* Playlists Section */}
        <div className="sidebar-divider" style={{ height: '1px', background: 'rgba(255,255,255,0.05)', margin: '16px 0' }}></div>
        
        <div className="playlists-header" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 16px', marginBottom: '8px' }}>
          <span style={{ fontFamily: 'var(--font-label)', fontSize: '11px', fontWeight: 700, letterSpacing: '0.12em', color: 'var(--color-tertiary)', textTransform: 'uppercase' }}>Playlists</span>
          <button 
            onClick={handleCreatePlaylist}
            style={{ background: 'none', border: 'none', color: 'var(--color-on-surface-variant)', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: '4px', borderRadius: '50%' }}
            title="Create Playlist"
          >
            <span className="material-symbols-outlined" style={{ fontSize: '18px' }}>add</span>
          </button>
        </div>

        <div className="playlists-list" style={{ display: 'flex', flexDirection: 'column', gap: '2px', overflowY: 'auto', flex: 1, minHeight: '100px' }}>
          <button
            className={`nav-btn playlist-btn ${activeView === 'liked-songs' ? 'active heat-glow' : ''} ${isLikedCurrent ? 'playlist-now-playing' : ''}`}
            onClick={() => setActiveView('liked-songs')}
            style={{ paddingLeft: '24px' }}
          >
            <div className="nav-btn-bg"></div>
            {isLikedCurrent ? (
              <PlaylistVinylIcon
                rotationKey="playlist-liked-songs"
                isCurrent={isLikedCurrent}
                isPlaying={isPlaying}
                resetSignal={playlistRunId}
              />
            ) : (
              <span className="material-symbols-outlined nav-icon" style={{ fontSize: '18px', fontVariationSettings: "'FILL' 1" }}>
                favorite
              </span>
            )}
            <span className="nav-label" style={{ fontSize: '13px', fontWeight: activeView === 'liked-songs' ? 600 : 400 }}>Liked Songs</span>
          </button>

          {playlists.map(playlist => {
            const isActive = activeView === playlist.id;
            const isDragOver = dragOverPlaylistId === playlist.id;
            const isPlaylistCurrent = currentContextId === playlist.id;
            return (
              <button 
                key={playlist.id}
                className={`nav-btn playlist-btn ${isActive ? 'active heat-glow' : ''} ${isDragOver ? 'drag-over' : ''} ${isPlaylistCurrent ? 'playlist-now-playing' : ''}`}
                onClick={() => setActiveView(playlist.id)}
                onDragOver={(e) => handleDragOver(e, playlist.id)}
                onDrop={(e) => handleDrop(e, playlist.id)}
                onDragLeave={handleDragLeave}
                style={isDragOver ? { border: '1px dashed var(--color-primary)', background: 'rgba(255, 95, 31, 0.1)' } : { paddingLeft: '24px' }}
              >
                <div className="nav-btn-bg"></div>
                {isPlaylistCurrent ? (
                  <PlaylistVinylIcon
                    rotationKey={`playlist-${playlist.id}`}
                    isCurrent={isPlaylistCurrent}
                    isPlaying={isPlaying}
                    resetSignal={playlistRunId}
                  />
                ) : (
                  <span className="material-symbols-outlined nav-icon" style={{ fontSize: '18px', fontVariationSettings: isActive ? "'FILL' 1" : "'FILL' 0" }}>
                    queue_music
                  </span>
                )}
                <span className="nav-label" style={{ fontSize: '13px', fontWeight: isActive ? 600 : 400 }}>{playlist.name}</span>
              </button>
            );
          })}
        </div>

        <button
          className={`nav-btn ${activeView === 'friends' ? 'active heat-glow' : ''}`}
          onClick={() => setActiveView('friends')}
        >
          <div className="nav-btn-bg"></div>
          <span
            className="material-symbols-outlined nav-icon"
            style={activeView === 'friends' ? { fontVariationSettings: "'FILL' 1" } : {}}
          >
            group
          </span>
          <span className="nav-label">Friends</span>
        </button>

        <button
          className={`nav-btn settings-nav-btn ${activeView === 'settings' ? 'active heat-glow' : ''}`}
          onClick={() => setActiveView('settings')}
        >
          <div className="nav-btn-bg"></div>
          <span
            className="material-symbols-outlined nav-icon"
            style={activeView === 'settings' ? { fontVariationSettings: "'FILL' 1" } : {}}
          >
            settings
          </span>
          <span className="nav-label">Wavvy Settings</span>
        </button>

        <button 
          className="nav-btn mt-auto" 
          onClick={() => {
            if (user) setShowLogoutConfirm(true);
            else logout();
          }}
          style={{ marginTop: 'auto' }}
        >
          <span className="material-symbols-outlined nav-icon">logout</span>
          <span className="nav-label">{user ? 'Disconnect' : 'Log In'}</span>
        </button>
      </div>

      {showLogoutConfirm && createPortal(
        <div className="profile-modal-overlay" onClick={() => setShowLogoutConfirm(false)}>
          <div className="profile-modal" onClick={e => e.stopPropagation()}>
            <h3>Log Out</h3>
            <p>Are you sure you want to log out of this device?</p>
            <div className="profile-modal-actions">
              <button type="button" className="profile-secondary-button" onClick={() => setShowLogoutConfirm(false)}>Cancel</button>
              <button 
                type="button" 
                className="profile-danger-button" 
                onClick={() => {
                  setShowLogoutConfirm(false);
                  const overlay = document.createElement('div');
                  overlay.style.position = 'fixed';
                  overlay.style.inset = '0';
                  overlay.style.backgroundColor = '#0a0a0a';
                  overlay.style.zIndex = '999999';
                  overlay.style.opacity = '0';
                  overlay.style.transition = 'opacity 0.5s cubic-bezier(0.4, 0, 0.2, 1)';
                  overlay.style.pointerEvents = 'none';
                  document.body.appendChild(overlay);
                  
                  void overlay.offsetHeight;
                  overlay.style.opacity = '1';
                  
                  setTimeout(() => {
                    logout();
                    setTimeout(() => {
                      overlay.style.opacity = '0';
                      setTimeout(() => document.body.removeChild(overlay), 500);
                    }, 100);
                  }, 500);
                }}
              >
                Log Out
              </button>
            </div>
          </div>
        </div>,
        document.body
      )}
    </nav>
  );
};

export default Sidebar;
