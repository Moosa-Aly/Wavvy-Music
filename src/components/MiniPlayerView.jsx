import React, { useContext } from 'react';
import { AudioContext } from '../store/AudioContext';
import './MiniPlayerView.css';

const MiniPlayerView = () => {
  const { currentTrack, currentContextName, isPlaying, togglePlayPause, skipNext, skipPrev } = useContext(AudioContext);

  const defaultArt = "https://lh3.googleusercontent.com/aida-public/AB6AXuBciSvjYGG56aKCW96sZkMhcxjlrEbPDkiGktGC4TNNVxiekCoS_bo39DWo6OxEK6D9PUSFTc1l5eXT-Q120FjB0lSJ0gz5Y7AUxqeyd4cQ0BIdS9jZqQWT2MSo9elzeg_Nb1GcjdUNqlrbVbUJXxIa86eo3GBg_8ehT2obaOjEf8pY6SXDX5N53iThtewVvbKgebhLZ1l7W1QRYiCKkC5L8NAEvWAOE3VDQ18e6cSogOgRMa4X2yBnfKO5mIr4cUrF_OBoSO9JbiHf";

  const toggleMiniPlayer = async () => {
    if (window.wavvyElectron) {
      const isMini = await window.wavvyElectron.toggleMiniPlayer();
      window.dispatchEvent(new CustomEvent('mini-player-toggle', { detail: { isMini } }));
    }
  };

  return (
    <div className="mini-player-view" style={{ WebkitAppRegion: 'drag' }}>
      <img src={currentTrack?.coverArt || defaultArt} alt="Album Art" className="mini-art" draggable="false" />
      <div className="mini-overlay">
        <button className="mini-expand-btn" onClick={toggleMiniPlayer} title="Back to app" style={{ WebkitAppRegion: 'no-drag' }}>
          <span className="material-symbols-outlined">open_in_full</span>
        </button>
        <div className="mini-info">
          <div className="mini-title">{currentTrack?.title || currentTrack?.name || 'Wavvy Music'}</div>
          <div className="mini-artist">{currentTrack?.artist || currentContextName || 'Select a track'}</div>
        </div>
        <div className="mini-controls" style={{ WebkitAppRegion: 'no-drag' }}>
          <button className="icon-btn-sm" onClick={skipPrev}>
            <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>skip_previous</span>
          </button>
          <button className="play-btn-mini" onClick={togglePlayPause} disabled={!currentTrack}>
            <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>{isPlaying ? 'pause' : 'play_arrow'}</span>
          </button>
          <button className="icon-btn-sm" onClick={skipNext}>
            <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>skip_next</span>
          </button>
        </div>
      </div>
    </div>
  );
};

export default MiniPlayerView;
