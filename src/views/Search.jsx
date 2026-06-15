import { useContext, useState } from 'react';
import { UserRound } from 'lucide-react';
import { AudioContext } from '../store/AudioContext';
import { useAppSettings } from '../store/AppSettingsContext';
import { useVinylRotation } from '../hooks/useVinylRotation';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import './Search.css';
import './PlaylistView.css';

const Search = () => {
  const {
    categorizedLibrary,
    playQueueFromIndex,
    currentTrack,
    isPlaying,
    isParsingLibrary,
    metadataScanStatus,
    currentContextId,
    playlistRunId,
  } = useContext(AudioContext);
  const { settings } = useAppSettings();
  const [activeCategory, setActiveCategory] = useState(null); // { type: 'genre'|'artist', name: 'Pop' }
  const [searchQuery, setSearchQuery] = useState('');

  const categories = [
    {
      id: 'pop',
      title: 'Pop',
      gradientClass: 'bg-grad-pop',
      imgSrc: "/images/genres/pop.jpg"
    },
    {
      id: 'jazz',
      title: 'Jazz',
      gradientClass: 'bg-grad-jazz',
      imgSrc: "/images/genres/jazz.jpg",
      textColor: 'var(--color-on-background)'
    },
    {
      id: 'acoustic',
      title: 'Acoustic',
      gradientClass: 'bg-grad-acoustic',
      imgSrc: "/images/genres/acoustic.jpg"
    },
    {
      id: 'electronic',
      title: 'Electronic',
      gradientClass: 'bg-grad-electronic',
      imgSrc: "/images/genres/electronic.jpg",
      textColor: 'var(--color-on-background)'
    },
    {
      id: 'rock',
      title: 'Rock',
      gradientClass: 'bg-grad-rock',
      imgSrc: "/images/genres/rock.jpg",
      colSpan: 2
    },
    {
      id: 'hiphop',
      title: 'Hip-Hop',
      gradientClass: 'bg-grad-hiphop',
      imgSrc: "/images/genres/hiphop.jpg",
      colSpan: 2,
      borderClass: 'hiphop-border'
    }
  ];

  const activeList = activeCategory
    ? (activeCategory.type === 'genre'
        ? categorizedLibrary.genres[activeCategory.name] || []
        : categorizedLibrary.artists[activeCategory.name] || [])
    : [];
  const activeCover = activeCategory ? (categories.find((c) => c.title === activeCategory.name)?.imgSrc || '') : '';
  const isGenreActive = activeCategory?.type === 'genre';
  const activeContextId = activeCategory
    ? `${isGenreActive ? 'genre' : 'artist'}:${activeCategory.name}`
    : 'search:inactive';
  const isActiveContextCurrent = Boolean(activeCategory) && currentContextId === activeContextId;

  const vinylRotation = useVinylRotation({
    rotationKey: activeContextId,
    isCurrent: isActiveContextCurrent,
    isPlaying,
    resetSignal: playlistRunId,
  });

  if (activeCategory) {
    const list = activeList;
    const isGenre = isGenreActive;
    const contextId = activeContextId;

    const handlePlayAll = () => {
      if (list.length === 0) return;
      playQueueFromIndex(list, 0, activeCategory.name, contextId);
    };

    return (
      <div className="view-container playlist-view" key={`genre-${activeCategory.name}`}>
        <WavvyCornerBrand />

        <div className="playlist-content genre-detail-content">
          <div className="playlist-hero">
            <button className="playlist-back-btn" onClick={() => setActiveCategory(null)}>
              <span className="material-symbols-outlined">arrow_back</span>
            </button>

            <div className="playlist-hero-inner">
              <div className="playlist-cover-collage vinyl-cover-shell">
                <div
                  ref={vinylRotation.ref}
                  className={`playlist-vinyl-cover ${isActiveContextCurrent && isPlaying ? 'is-spinning' : ''}`}
                  style={vinylRotation.style}
                  aria-label={`${activeCategory.name} vinyl record`}
                >
                  <span className="vinyl-highlight" />
                  <span className={`vinyl-label ${activeCover ? 'has-art' : ''}`}>
                    {activeCover ? (
                      <img src={activeCover} alt="" />
                    ) : (
                      <span className="material-symbols-outlined">queue_music</span>
                    )}
                  </span>
                </div>
                <span className="vinyl-reader is-engaged" aria-hidden="true">
                  <span />
                </span>
              </div>

              <div className="playlist-info">
                <span className="playlist-badge">{isGenre ? 'GENRE' : 'ARTIST'}</span>
                <h1 className="playlist-name">{activeCategory.name}</h1>
                <div className="playlist-meta">
                  <span>{list.length} tracks</span>
                </div>

                <div className="playlist-actions-row">
                  <button className="playlist-play-all-btn" onClick={handlePlayAll} disabled={list.length === 0}>
                    <span className="material-symbols-outlined">play_arrow</span>
                    Play All
                  </button>
                </div>
              </div>
            </div>
          </div>

          <div className="playlist-tracks">
            {list.length === 0 ? (
              <div className="playlist-empty-tracks">
                <span className="material-symbols-outlined" style={{ fontSize: 48, color: 'var(--color-primary)' }}>music_off</span>
                <h3>No offline tracks found</h3>
                <p>Load a folder in Your Library that contains this genre/artist.</p>
              </div>
            ) : (
              list.map((track, index) => {
                const isActive = currentTrack?.name === track.originalName;
                return (
                  <div
                    key={track.originalName || index}
                    className={`playlist-track-row ${isActive ? 'active' : ''}`}
                    draggable
                    onDragStart={(e) => {
                      const trackData = {
                        title: track.title,
                        artist: track.artist,
                        genre: track.genre,
                        originalName: track.originalName,
                        coverArt: track.coverArt,
                        album: track.album,
                        year: track.year,
                        musicBrainzId: track.musicBrainzId,
                        metadataConfidence: track.metadataConfidence
                      };
                      e.dataTransfer.setData('application/json', JSON.stringify(trackData));
                      e.dataTransfer.effectAllowed = 'copy';
                    }}
                    onClick={() => playQueueFromIndex(list, index, activeCategory.name, contextId)}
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
                  </div>
                );
              })
            )}
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="view-container search-view">
      <WavvyCornerBrand />
      <div className="search-content">
        
        {/* Search Bar Section */}
        <div className="search-hero">
          <h2 className="font-display-lg text-on-background">What's your rhythm today?</h2>
          <div className="search-input-wrapper">
            <span className="material-symbols-outlined search-icon">search</span>
            <input 
              type="text" 
              className="search-input" 
              placeholder="Artists, songs, or podcasts..." 
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
            />
          </div>
        </div>

        {isParsingLibrary && (
          <div className="mb-8 p-4 bg-surface-bright rounded-lg flex items-center gap-4">
            <span className="material-symbols-outlined animate-spin text-primary">sync</span>
            <span className="text-on-background">{metadataScanStatus || 'Scanning local files for metadata...'}</span>
          </div>
        )}

        {searchQuery.trim() !== '' ? (
          <section className="browse-section">
            <h3 className="font-headline-md text-on-background mb-4">Search Results</h3>
            <div className="track-list-premium">
              {(() => {
                const q = searchQuery.trim().toLowerCase();
                const results = categorizedLibrary.all.filter(t => 
                  t.title.toLowerCase().includes(q) || 
                  t.artist.toLowerCase().includes(q)
                );
                if (results.length === 0) return <p className="search-no-results">No tracks found for "{searchQuery}".</p>;
                
                return results.map((track, index) => {
                  const isActive = currentTrack?.name === track.originalName;
                  return (
                    <div 
                      key={index} 
                      className={`track-row group glow-hover ${isActive ? 'active' : ''}`}
                      draggable
                      onDragStart={(e) => {
                        const trackData = {
                          title: track.title,
                          artist: track.artist,
                          genre: track.genre,
                          originalName: track.originalName,
                          coverArt: track.coverArt,
                          album: track.album,
                          year: track.year,
                          musicBrainzId: track.musicBrainzId,
                          metadataConfidence: track.metadataConfidence
                        };
                        e.dataTransfer.setData('application/json', JSON.stringify(trackData));
                        e.dataTransfer.effectAllowed = 'copy';
                      }}
                      onClick={() => playQueueFromIndex(results, index, "Search Results")}
                    >
                      <div className="track-row-bg"></div>
                      <div className="track-icon-wrapper shadow-lg">
                        {isActive && isPlaying ? (
                          <div className="eq-bars"><span></span><span></span><span></span></div>
                        ) : (
                          <span className="material-symbols-outlined text-on-primary-container" style={{ fontVariationSettings: "'FILL' 1" }}>
                            music_note
                          </span>
                        )}
                      </div>
                      <div className="track-info">
                        <div className="track-title-row truncate">
                          <span className="track-title">{track.title}</span>
                          <span className="track-sep" aria-hidden="true">|</span>
                          <span className="track-artist-inline">{track.artist}</span>
                          {settings.showMetadataDebug && (
                            <span className="track-genre-chip" title="Genre">
                              Genre: {track.genre || '—'}
                            </span>
                          )}
                        </div>
                      </div>
                    </div>
                  );
                });
              })()}
            </div>
          </section>
        ) : (
          <>
            {/* Browse All Section */}
            <section className="browse-section">
              <h3 className="font-headline-md text-on-background mb-4">Browse Genres</h3>
              
              <div className="categories-grid">
            {categories.map((cat) => (
              <div 
                key={cat.id} 
                className={`category-card cursor-pointer ${cat.gradientClass} ${cat.colSpan === 2 ? 'col-span-2' : ''} ${cat.borderClass || ''}`}
                onClick={() => setActiveCategory({ type: 'genre', name: cat.title })}
              >
                <div className="category-overlay"></div>
                <img 
                  src={cat.imgSrc} 
                  alt={cat.title} 
                  className={`category-img ${cat.colSpan === 2 ? 'img-large' : ''}`}
                />
                <h4 
                  className="category-title" 
                  style={{ color: cat.textColor || '#fff' }}
                >
                  {cat.title}
                  {categorizedLibrary.genres[cat.title] && (
                    <span style={{ display: 'block', fontSize: '12px', opacity: 0.8 }}>
                      {categorizedLibrary.genres[cat.title].length} tracks
                    </span>
                  )}
                </h4>
              </div>
            ))}
          </div>
        </section>

        {Object.keys(categorizedLibrary.artists).length > 0 && (
          <section className="browse-section mt-12">
            <h3 className="font-headline-md text-on-background mb-4">Your Offline Artists</h3>
            <div className="artist-chip-grid">
              {Object.keys(categorizedLibrary.artists).map(artist => (
                <button 
                  key={artist}
                  className="artist-chip"
                  onClick={() => setActiveCategory({ type: 'artist', name: artist })}
                >
                  <span className="artist-chip-icon">
                    <UserRound aria-hidden="true" />
                  </span>
                  <span className="artist-chip-name">{artist}</span>
                  <span className="artist-chip-count">
                    {categorizedLibrary.artists[artist].length}
                  </span>
                </button>
              ))}
            </div>
          </section>
        )}
        </>
        )}

      </div>
    </div>
  );
};

export default Search;
