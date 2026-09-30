import React, { useContext } from 'react';
import { AudioContext, usePlaybackProgress } from '../store/AudioContext';
import './MediaBar.css';

const MediaBar = () => {
  const { currentTrack, currentContextName, isPlaying, togglePlayPause, volume, setVolume, seek, skipNext, skipPrev, isShuffle, setIsShuffle, repeatMode, setRepeatMode, likedTracks, toggleLike, isQueueOpen, setIsQueueOpen } = useContext(AudioContext);
  const { progress, duration } = usePlaybackProgress();

  const formatTime = (timeInSeconds) => {
    if (isNaN(timeInSeconds)) return '0:00';
    const m = Math.floor(timeInSeconds / 60);
    const s = Math.floor(timeInSeconds % 60);
    return `${m}:${s < 10 ? '0' : ''}${s}`;
  };

  const handleProgressChange = (e) => {
    const val = parseFloat(e.target.value);
    seek(val);
  };

  const handleVolumeChange = (e) => {
    const val = parseFloat(e.target.value);
    setVolume(val);
  };

  const toggleRepeat = () => {
    if (repeatMode === 'off') setRepeatMode('all');
    else if (repeatMode === 'all') setRepeatMode('one');
    else setRepeatMode('off');
  };

  // Picture-in-Picture
  const openPiP = async () => {
    // If in Electron, use the native floating mini-player
    if (typeof window !== 'undefined' && window.wavvyElectron) {
      const isMini = await window.wavvyElectron.toggleMiniPlayer();
      window.dispatchEvent(new CustomEvent('mini-player-toggle', { detail: { isMini } }));
      return;
    }

    if (!('documentPictureInPicture' in window)) {
      alert('Picture-in-Picture is not supported in this browser. Try Chrome 116+.');
      return;
    }
    try {
      const pipWindow = await window.documentPictureInPicture.requestWindow({
        width: 340,
        height: 220
      });

      // Copy stylesheets
      [...document.styleSheets].forEach((sheet) => {
        try {
          const newSheet = new pipWindow.document.createElement('style');
          [...sheet.cssRules].forEach((rule) => {
            newSheet.textContent += rule.cssText;
          });
          pipWindow.document.head.appendChild(newSheet);
        } catch (e) {
          // Cross-origin stylesheets can't be copied; skip them
        }
      });

      // Add Google Fonts link
      const fontLink = pipWindow.document.createElement('link');
      fontLink.href = 'https://fonts.googleapis.com/css2?family=Sora:wght@400;600;700&family=Hanken+Grotesk:wght@400;500&display=swap';
      fontLink.rel = 'stylesheet';
      pipWindow.document.head.appendChild(fontLink);

      // Add Material Symbols
      const iconLink = pipWindow.document.createElement('link');
      iconLink.href = 'https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,100..700,0..1,-50..200&display=swap';
      iconLink.rel = 'stylesheet';
      pipWindow.document.head.appendChild(iconLink);

      pipWindow.document.body.style.cssText = 'margin:0; background:#131313; font-family: "Sora", sans-serif; color: #faf3ef; display:flex; flex-direction:column; align-items:center; justify-content:center; height:100vh; gap:12px;';

      const trackTitle = currentTrack?.title || 'Wavvy Music';

      pipWindow.document.body.innerHTML = `
        <div style="font-size: 16px; font-weight: 600; text-align:center; padding: 0 16px; overflow:hidden; text-overflow:ellipsis; white-space:nowrap; max-width: 300px;">${trackTitle}</div>
        <div style="font-size: 12px; color: #cdc5c0; margin-bottom: 8px;">${currentContextName}</div>
        <div style="display:flex; align-items:center; gap:20px;">
          <button id="pip-prev" style="background:none; border:none; color:#faf3ef; cursor:pointer; padding:0;">
            <span class="material-symbols-outlined" style="font-variation-settings:'FILL' 1; font-size:28px;">skip_previous</span>
          </button>
          <button id="pip-play" style="width:48px; height:48px; border-radius:50%; background:#faf3ef; color:#131313; border:none; cursor:pointer; display:flex; align-items:center; justify-content:center;">
            <span class="material-symbols-outlined" style="font-variation-settings:'FILL' 1; font-size:28px;">${isPlaying ? 'pause' : 'play_arrow'}</span>
          </button>
          <button id="pip-next" style="background:none; border:none; color:#faf3ef; cursor:pointer; padding:0;">
            <span class="material-symbols-outlined" style="font-variation-settings:'FILL' 1; font-size:28px;">skip_next</span>
          </button>
        </div>
      `;

      pipWindow.document.getElementById('pip-play').addEventListener('click', () => {
        togglePlayPause();
        const icon = pipWindow.document.querySelector('#pip-play .material-symbols-outlined');
        icon.textContent = icon.textContent === 'pause' ? 'play_arrow' : 'pause';
      });
      pipWindow.document.getElementById('pip-prev').addEventListener('click', skipPrev);
      pipWindow.document.getElementById('pip-next').addEventListener('click', skipNext);
    } catch (err) {
      console.error('PiP error:', err);
    }
  };

  const toggleMute = () => {
    if (volume > 0) {
      setVolume(0);
    } else {
      setVolume(1);
    }
  };

  const defaultArt = "https://lh3.googleusercontent.com/aida-public/AB6AXuBciSvjYGG56aKCW96sZkMhcxjlrEbPDkiGktGC4TNNVxiekCoS_bo39DWo6OxEK6D9PUSFTc1l5eXT-Q120FjB0lSJ0gz5Y7AUxqeyd4cQ0BIdS9jZqQWT2MSo9elzeg_Nb1GcjdUNqlrbVbUJXxIa86eo3GBg_8ehT2obaOjEf8pY6SXDX5N53iThtewVvbKgebhLZ1l7W1QRYiCKkC5L8NAEvWAOE3VDQ18e6cSogOgRMa4X2yBnfKO5mIr4cUrF_OBoSO9JbiHf";

  return (
    <div className="media-bar">
      {/* Track Info (Left) */}
      <div className="track-info">
        {currentTrack ? (
          <>
            <img src={currentTrack.coverArt || defaultArt} alt="Album Art" className="album-art" />
            <div className="track-details">
              <span className="track-name">{currentTrack.title || currentTrack.name}</span>
              <span className="track-artist">{currentTrack.artist || currentContextName}</span>
            </div>
            <button className="favorite-btn" onClick={() => toggleLike(currentTrack.name)}>
              <span className="material-symbols-outlined" style={{ fontVariationSettings: `'FILL' ${likedTracks.has(currentTrack.name) ? 1 : 0}` }}>
                favorite
              </span>
            </button>
          </>
        ) : (
          <div className="no-track">No track playing</div>
        )}
      </div>

      {/* Controls (Center) */}
      <div className="controls-center">
        <div className="playback-controls">
          <button className={`icon-btn-sm ${isShuffle ? 'active-state text-primary' : ''}`} onClick={() => setIsShuffle(!isShuffle)}>
            <span className="material-symbols-outlined">shuffle</span>
          </button>
          <button className="icon-btn-md" onClick={skipPrev}><span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>skip_previous</span></button>
          <button className="play-btn" onClick={togglePlayPause} disabled={!currentTrack}>
            <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>
              {isPlaying ? 'pause' : 'play_arrow'}
            </span>
          </button>
          <button className="icon-btn-md" onClick={skipNext}><span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>skip_next</span></button>
          <button className={`icon-btn-sm ${repeatMode !== 'off' ? 'active-state text-primary' : ''}`} onClick={toggleRepeat}>
            <span className="material-symbols-outlined">{repeatMode === 'one' ? 'repeat_one' : 'repeat'}</span>
          </button>
        </div>

        {/* Progress Bar */}
        <div className="progress-container">
          <span className="time">{formatTime(progress)}</span>
          <div className="progress-bar-wrapper">
            <input 
              type="range" 
              className="progress-slider" 
              min="0" 
              max={duration || 100} 
              value={progress} 
              onChange={handleProgressChange}
              disabled={!currentTrack}
            />
            <div className="progress-fill" style={{ width: `${(progress / (duration || 1)) * 100}%` }}></div>
          </div>
          <span className="time">{formatTime(duration)}</span>
        </div>
      </div>

      {/* Secondary Controls / Volume (Right) */}
      <div className="controls-right">
        <button className="icon-btn-sm" onClick={() => window.dispatchEvent(new CustomEvent('navigate', { detail: { view: 'lyrics' } }))} title="Lyrics">
          <span className="material-symbols-outlined">lyrics</span>
        </button>
        <button className="icon-btn-sm" onClick={openPiP} title="Mini Player">
          <span className="material-symbols-outlined">picture_in_picture_alt</span>
        </button>
        <button className={`icon-btn-sm ${isQueueOpen ? 'active-state text-primary' : ''}`} onClick={() => setIsQueueOpen(!isQueueOpen)} title="Queue">
          <span className="material-symbols-outlined">queue_music</span>
        </button>
        <div className="volume-control">
          <button className="icon-btn-sm" onClick={toggleMute} style={{ padding: 0 }}>
            <span className="material-symbols-outlined text-sm">
              {volume === 0 ? 'volume_off' : volume < 0.5 ? 'volume_down' : 'volume_up'}
            </span>
          </button>
          <div className="progress-bar-wrapper">
            <input 
              type="range" 
              className="progress-slider" 
              min="0" 
              max="1" 
              step="0.01" 
              value={volume} 
              onChange={handleVolumeChange}
            />
            <div className="progress-fill volume-fill" style={{ width: `${volume * 100}%` }}></div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default MediaBar;
