import React, { useContext, useState } from 'react';
import { AudioContext } from '../store/AudioContext';
import './QueuePanel.css';

const QueuePanel = () => {
  const { isQueueOpen, setIsQueueOpen, currentTrack, playQueue, queueIndex, removeFromQueue, reorderQueue, isPlaying } = useContext(AudioContext);
  const [draggedItemIndex, setDraggedItemIndex] = useState(null);

  const upcomingTracks = playQueue.slice(queueIndex + 1);

  const handleDragStart = (e, index) => {
    setDraggedItemIndex(index);
    e.dataTransfer.effectAllowed = 'move';
    // Firefox requires setting data
    e.dataTransfer.setData('text/plain', index);
    
    // Slight delay to allow drag image to be generated before styling the original
    setTimeout(() => {
      e.target.style.opacity = '0.5';
    }, 0);
  };

  const handleDragOver = (e, index) => {
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
  };

  const handleDragEnter = (e) => {
    e.preventDefault();
    e.currentTarget.classList.add('drag-over');
  };

  const handleDragLeave = (e) => {
    e.currentTarget.classList.remove('drag-over');
  };

  const handleDrop = (e, targetIndex) => {
    e.preventDefault();
    e.currentTarget.classList.remove('drag-over');
    
    if (draggedItemIndex !== null && draggedItemIndex !== targetIndex) {
      reorderQueue(draggedItemIndex, targetIndex);
    }
  };

  const handleDragEnd = (e) => {
    e.target.style.opacity = '1';
    setDraggedItemIndex(null);
  };

  const defaultArt = "https://lh3.googleusercontent.com/aida-public/AB6AXuBciSvjYGG56aKCW96sZkMhcxjlrEbPDkiGktGC4TNNVxiekCoS_bo39DWo6OxEK6D9PUSFTc1l5eXT-Q120FjB0lSJ0gz5Y7AUxqeyd4cQ0BIdS9jZqQWT2MSo9elzeg_Nb1GcjdUNqlrbVbUJXxIa86eo3GBg_8ehT2obaOjEf8pY6SXDX5N53iThtewVvbKgebhLZ1l7W1QRYiCKkC5L8NAEvWAOE3VDQ18e6cSogOgRMa4X2yBnfKO5mIr4cUrF_OBoSO9JbiHf";

  return (
    <div className={`queue-panel-container ${isQueueOpen ? 'open' : ''}`}>
      <div className="queue-header">
        <h2>Queue</h2>
        <button className="queue-close-btn" onClick={() => setIsQueueOpen(false)}>
          <span className="material-symbols-outlined">close</span>
        </button>
      </div>

      <div className="queue-content">
        {/* Now Playing */}
        {currentTrack && (
          <div style={{ marginBottom: '32px' }}>
            <div className="queue-section-title">Now Playing</div>
            <div className="queue-item now-playing-item">
              <div className="queue-img shadow-md">
                {isPlaying ? (
                  <div className="eq-bars"><span></span><span></span><span></span></div>
                ) : (
                  <img src={currentTrack.coverArt || defaultArt} alt="Cover" style={{ width: '100%', height: '100%', objectFit: 'cover', borderRadius: '4px' }} />
                )}
              </div>
              <div className="queue-item-info">
                <h3 className="queue-item-title text-primary">{currentTrack.title || currentTrack.name}</h3>
                <p className="queue-item-artist">{currentTrack.artist || 'Unknown Artist'}</p>
              </div>
            </div>
          </div>
        )}

        {/* Up Next */}
        <div>
          <div className="queue-section-title">Up Next</div>
          
          {upcomingTracks.length === 0 ? (
            <div className="queue-empty">
              <span className="material-symbols-outlined text-4xl mb-4" style={{ opacity: 0.5 }}>queue_music</span>
              <p>Your queue is empty.</p>
            </div>
          ) : (
            upcomingTracks.map((file, displayIndex) => {
              // file could be a trackObj or a raw File depending on how it was queued
              const title = file.title || file.name.replace(/\.[^/.]+$/, "");
              const artist = file.artist || "Unknown Artist";
              const coverArt = file.coverArt || defaultArt;

              return (
                <div 
                  key={`${file.name}-${displayIndex}`}
                  className="queue-item draggable"
                  draggable="true"
                  onDragStart={(e) => handleDragStart(e, displayIndex)}
                  onDragOver={(e) => handleDragOver(e, displayIndex)}
                  onDragEnter={handleDragEnter}
                  onDragLeave={handleDragLeave}
                  onDrop={(e) => handleDrop(e, displayIndex)}
                  onDragEnd={handleDragEnd}
                >
                  <span className="material-symbols-outlined drag-handle text-lg">drag_indicator</span>
                  
                  <img src={coverArt} alt="Cover" className="queue-img" />
                  
                  <div className="queue-item-info">
                    <h3 className="queue-item-title">{title}</h3>
                    <p className="queue-item-artist">{artist}</p>
                  </div>
                  
                  <button 
                    className="queue-remove-btn" 
                    onClick={() => removeFromQueue(displayIndex)}
                    title="Remove from queue"
                  >
                    <span className="material-symbols-outlined text-sm">close</span>
                  </button>
                </div>
              );
            })
          )}
        </div>
      </div>
    </div>
  );
};

export default QueuePanel;
