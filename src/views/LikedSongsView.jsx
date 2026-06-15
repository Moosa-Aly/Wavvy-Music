import { useContext } from 'react';
import { AudioContext } from '../store/AudioContext';
import { useVinylRotation } from '../hooks/useVinylRotation';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import './PlaylistView.css';

const LikedSongsView = ({ onBack }) => {
  const { likedTracks, toggleLike, categorizedLibrary, playQueueFromIndex, currentTrack, currentContextId, playlistRunId, isPlaying } = useContext(AudioContext);
  const isLikedPlaylistCurrent = currentContextId === 'liked-songs';
  const vinylRotation = useVinylRotation({
    rotationKey: 'playlist-liked-songs',
    isCurrent: isLikedPlaylistCurrent,
    isPlaying,
    resetSignal: playlistRunId,
  });

  const likedLibraryTracks = categorizedLibrary.all.filter((track) => {
    const trackName = track.file?.name || track.originalName;
    return likedTracks.has(trackName);
  });

  const handlePlayAll = () => {
    if (likedLibraryTracks.length === 0) return;
    playQueueFromIndex(likedLibraryTracks, 0, 'Liked Songs', 'liked-songs');
  };

  const handlePlayFromIndex = (index) => {
    if (!likedLibraryTracks[index]) return;
    playQueueFromIndex(likedLibraryTracks, index, 'Liked Songs', 'liked-songs');
  };

  return (
    <div className="view-container playlist-view liked-songs-view">
      <WavvyCornerBrand />
      <div className="playlist-content">
        <div className="playlist-hero">
          <button className="playlist-back-btn" onClick={onBack}>
            <span className="material-symbols-outlined">arrow_back</span>
          </button>

          <div className="playlist-hero-inner">
            <div className="playlist-cover-collage vinyl-cover-shell liked-vinyl-shell">
              <div
                ref={vinylRotation.ref}
                className={`playlist-vinyl-cover ${isLikedPlaylistCurrent && isPlaying ? 'is-spinning' : ''}`}
                style={vinylRotation.style}
                aria-label="Liked Songs vinyl record"
              >
                <span className="vinyl-highlight" />
                <span className="vinyl-label liked-label">
                  <span className="material-symbols-outlined">favorite</span>
                </span>
              </div>
              <span className={`vinyl-reader ${isLikedPlaylistCurrent ? 'is-engaged' : ''}`} aria-hidden="true">
                <span />
              </span>
            </div>

            <div className="playlist-info">
              <span className="playlist-badge">PLAYLIST</span>
              <h1 className="playlist-name">Liked Songs</h1>
              <p className="playlist-meta">
                {likedLibraryTracks.length} {likedLibraryTracks.length === 1 ? 'track' : 'tracks'}
                {likedLibraryTracks.length > 0 && <span> · {Math.ceil(likedLibraryTracks.length * 3.5)} min est.</span>}
              </p>
              <div className="playlist-actions">
                <button className="playlist-play-btn glow-effect" onClick={handlePlayAll} disabled={likedLibraryTracks.length === 0}>
                  <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>play_arrow</span>
                  Play All
                </button>
              </div>
            </div>
          </div>
        </div>

        <div className="playlist-tracks">
          {likedLibraryTracks.length === 0 ? (
            <div className="playlist-empty-tracks">
              <span className="material-symbols-outlined" style={{ fontSize: 48, color: 'var(--color-primary)' }}>favorite</span>
              <h3>No liked songs yet</h3>
              <p>Play a track and tap the heart in the media bar to add it here.</p>
            </div>
          ) : (
            likedLibraryTracks.map((track, index) => {
              const trackName = track.file?.name || track.originalName;
              const isActive = currentTrack?.name === trackName;

              return (
                <div
                  key={trackName}
                  className={`playlist-track-row ${isActive ? 'active' : ''}`}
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
                    <span className="track-artist">{track.artist}</span>
                  </div>
                  <div className="track-row-actions liked-actions">
                    <button
                      className="remove-track-btn"
                      onClick={(event) => {
                        event.stopPropagation();
                        toggleLike(trackName);
                      }}
                      title="Remove from liked songs"
                    >
                      <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>favorite</span>
                    </button>
                  </div>
                </div>
              );
            })
          )}
        </div>
      </div>
    </div>
  );
};

export default LikedSongsView;
