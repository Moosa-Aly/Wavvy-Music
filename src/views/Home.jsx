import React, { useContext, useState, useEffect } from 'react';
import { AudioContext } from '../store/AudioContext';
import { useAppSettings } from '../store/AppSettingsContext';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import ConfirmModal from '../components/ConfirmModal';
import './Home.css';

const Home = () => {
  const { recentTracks, playTrack, playQueueFromIndex, currentTrack, isPlaying, categorizedLibrary, currentContextName } = useContext(AudioContext);
  const { settings } = useAppSettings();
  const [greeting, setGreeting] = useState("Good morning");
  const [subGreeting, setSubGreeting] = useState("The sun is up. Time to set the rhythm for the day.");
  const [alertModal, setAlertModal] = useState({ isOpen: false, title: '', message: '' });

  const getMatchedLibraryTrack = (file) => (
    categorizedLibrary.all.find((track) => (track.originalName || track.file?.name) === file.name) || null
  );

  useEffect(() => {
    if (currentTrack) {
      const rawTitle = String(currentTrack.title || '').trim();
      const storedArtist = String(currentTrack.artist || '').trim();
      const hasKnownArtist = storedArtist && storedArtist.toLowerCase() !== 'unknown artist';

      let displayTitle = rawTitle;
      let fallbackArtistFromTitle = '';
      if (rawTitle.includes(' - ')) {
        const [leftPart, ...rightParts] = rawTitle.split(' - ');
        const rightPart = rightParts.join(' - ').trim();
        fallbackArtistFromTitle = leftPart.trim();
        if (rightPart) {
          if (hasKnownArtist && leftPart.trim().toLowerCase() === storedArtist.toLowerCase()) {
            displayTitle = rightPart;
          } else if (!hasKnownArtist) {
            displayTitle = rightPart;
          }
        }
      }

      const displayArtist = hasKnownArtist ? storedArtist : (fallbackArtistFromTitle || 'some great music');

      // Track is loaded
      const phrases = [
        `Vibing to ${displayTitle}`,
        `Lost in the rhythm of ${displayTitle}`,
        `Now playing ${displayTitle}`
      ];
      // Use track name length to pick a deterministic phrase so it doesn't flicker on re-renders, 
      // or just pick one. Since we only want it to change when the track changes, 
      // deterministic is good.
      const index = displayTitle.length % phrases.length;
      setGreeting(phrases[index]);
      setSubGreeting(`Enjoying ${displayArtist} right now.`);
    } else {
      // Time-based greeting
      const hour = new Date().getHours();
      if (hour >= 5 && hour < 12) {
        setGreeting("Good morning");
        setSubGreeting("The sun is up. Time to set the rhythm for the day.");
      } else if (hour >= 12 && hour < 17) {
        setGreeting("Good afternoon");
        setSubGreeting("Keep the momentum going with some great tunes.");
      } else if (hour >= 17 && hour < 21) {
        setGreeting("Good evening");
        setSubGreeting("Wind down and relax with your favorite tracks.");
      } else {
        setGreeting("Good night");
        setSubGreeting("Late night vibes. Let the music carry you away.");
      }
    }
  }, [currentTrack]);

  const playSmartPlaylist = (type) => {
    let tracks = [];
    if (type === 'sunset') {
      // Sunset Serenade: Jazz, Acoustic, Chill
      tracks = categorizedLibrary.all.filter(t => 
        t.genre.toLowerCase().includes('jazz') || 
        t.genre.toLowerCase().includes('acoustic') ||
        t.genre.toLowerCase().includes('chill')
      );
    } else if (type === 'lofi') {
      // Linen & Lo-Fi: Lo-Fi, Electronic, Ambient
      tracks = categorizedLibrary.all.filter(t => 
        t.genre.toLowerCase().includes('lofi') || 
        t.genre.toLowerCase().includes('lo-fi') ||
        t.genre.toLowerCase().includes('electronic')
      );
    }

    if (tracks.length > 0) {
      playQueueFromIndex(tracks, 0, type === 'sunset' ? "Sunset Serenade" : "Linen & Lo-Fi");
    } else {
      setAlertModal({ 
        isOpen: true, 
        title: "Empty Smart Playlist", 
        message: `Please add ${type === 'sunset' ? 'Jazz/Acoustic' : 'Lo-Fi/Electronic'} tracks to use this Smart Playlist.`
      });
    }
  };

  const defaultImg1 = "https://lh3.googleusercontent.com/aida-public/AB6AXuAmQNG6OU8MUNWbgRvfSxv6XJThl8UGSTioNg6Jc5cAuAeBCz2n-ipHA8qRTUXjpII3W36KrpzuTd10cHnct6k4cLpKRGVyevpZzTraUQaQUFxitu4sUofH1MDap0d_PxAH7qn4ZUQjSUSi8oOYj46rmN4cB8MDaBbRrr33B-UrcOxvKMZmU0LpwDVGU1F352OctNk2V7NY1qf9LLquathvGa1m3obBoMW-zl2e3SlSIbg9Ei7EbmLZExSnQnmPTTO6ubDep7mNcJn6";
  const defaultImg2 = "https://lh3.googleusercontent.com/aida-public/AB6AXuCXAe5C1I4dti51PrG8ZnRpleEHWG230CcotmHssFzCbS7W-4X65p56ZaG88wBgrxgueIWWfwlvrpvHoP6ihAzmh0K4xeaHF08UBQ_mhKGhmaabIxY8s6qPmraVwPf03Bw11xP3OoArJNJcbvo1qfzocClyfYCpb2QJG5m4fkcW0j1V0Zj-yd6QYSnJrJs8pQDm8PI6YU9Kd7Nct1kHlrV5cxLl7Rx2PlpgQoD44sYGLRlpWFS59wTmUQR1lV74ZU2kTEyKDGnMhNlH";
  const defaultImg3 = "https://lh3.googleusercontent.com/aida-public/AB6AXuAByB8CTFitcjdlnP404GNlTWCXRP49R8BqNG9SZbCmRCKve_1nHAA-kdyMHMTChnL2lRqvYS7khwNNXLlv57U4QQnxFPR89WJi-LnWva9RLDnLGPMk33HbMLTawN0YkldBUGigpbrGNSWGuyCDeZGx3OkasNU2UIiMgL4spKN4AmQcFi8ZkXpf8bnnc51JxVxzj15nN2XFToj3VfL9hzJkB_fgXWdeuwJWPLc5RAy5tJ5WCDLiKxSWNDLEamjvuPa64muDG6PRuf4T";
  const recentFallbackImages = [defaultImg1, defaultImg2, defaultImg3];

  const getRecentTrackMeta = (file, index) => {
    const fileName = file?.name || file?.title || 'Unknown Track';
    const match = categorizedLibrary.all.find((track) => (track.originalName || track.file?.name) === fileName);
    const cleanName = typeof fileName === 'string' ? fileName.replace(/\.[^/.]+$/, '') : 'Unknown Track';
    return {
      title: match?.title || file?.title || cleanName,
      artist: match?.artist || file?.artist || 'Local File',
      key: `${fileName}:${file?.lastModified || index}`,
    };
  };

  return (
    <div className="view-container home-view">
      <WavvyCornerBrand />
      
      {/* Top Ambient Glow */}
      <div className="ambient-top-glow"></div>

      <div className="home-content">

        <header className="view-header">
          <h1 key={greeting} className="home-header-title">{greeting}</h1>
          <p key={subGreeting} className="home-header-subtitle">{subGreeting}</p>
        </header>

        <section className="home-section">
          <h3 className="section-title">RECENTLY PLAYED</h3>

          {!settings.showRecentlyPlayed ? (
            <div className="empty-state">
              <p>Recently played tracks are hidden.</p>
              <p className="hint">Enable this in Profile Settings to see your listening history.</p>
            </div>
          ) : recentTracks.length === 0 ? (
            <div className="empty-state">
              <p>You haven't played anything recently.</p>
              <p className="hint">Go to Library to load some tracks.</p>
            </div>
          ) : (
            <div className="recent-carousel">
              {recentTracks.map((file, index) => {
                const isActive = currentTrack?.name === file.name;
                const isPlayingActive = isActive && isPlaying;
                const trackMeta = getRecentTrackMeta(file, index);
                const matchedTrack = getMatchedLibraryTrack(file);
                return (
                  <div 
                    key={trackMeta.key}
                    className={`recent-card ${isActive ? 'active' : ''} ${isPlayingActive ? 'playing' : ''}`}
                    onClick={() => playTrack(matchedTrack || file)}
                  >
                    <div className="recent-vinyl-shell">
                      <div className="recent-vinyl">
                        <svg className="recent-ring-text" viewBox="0 0 220 220" aria-hidden="true">
                          <defs>
                            <path id={`recent-arc-${index}`} d="M 20 102 A 90 90 0 0 1 200 130" />
                          </defs>
                          <text>
                            <textPath href={`#recent-arc-${index}`} startOffset="50%" textAnchor="middle">
                              {` ${trackMeta.title.toUpperCase()} `}
                            </textPath>
                          </text>
                        </svg>
                        <div className="recent-vinyl-label" />
                        <div className="recent-vinyl-highlight" />
                      </div>
                      <button
                        type="button"
                        className="recent-vinyl-play"
                        aria-label={`Play ${trackMeta.title}`}
                      >
                        {isActive && isPlaying ? (
                          <div className="eq-bars"><span></span><span></span><span></span></div>
                        ) : (
                          <span className="material-symbols-outlined play-icon" style={{ fontVariationSettings: "'FILL' 1" }}>play_arrow</span>
                        )}
                      </button>
                    </div>
                    <div className="recent-info">
                      <p className="recent-name">{trackMeta.title}</p>
                      <p className="recent-artist">{trackMeta.artist}</p>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </section>

        <section className="home-section">
          <h3 className="section-title">FEATURED DISCOVERY</h3>
          <div className="bento-grid">
            {/* Large Feature */}
            <div className="bento-card bento-large bento-card-gradient heat-glow">
              <img src={defaultImg2} alt="Sunset" className="bento-bg" />
              <div className="bento-gradient-overlay"></div>
              <div className="bento-content">
                <div className="bento-badge">Smart Playlist</div>
                <h2>Sunset Serenade</h2>
                <p>Unwind as the heat dissipates. Dynamically curated Jazz and Acoustic tracks.</p>
                <button className="play-btn-large" onClick={(e) => { e.stopPropagation(); playSmartPlaylist('sunset'); }}>
                  {currentContextName === 'Sunset Serenade' && isPlaying ? (
                    <div className="eq-bars"><span></span><span></span><span></span></div>
                  ) : (
                    <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>
                      {currentContextName === 'Sunset Serenade' ? 'pause' : 'play_arrow'}
                    </span>
                  )}
                </button>
              </div>
            </div>

            {/* Small Feature */}
            <div className={`bento-card bento-small cursor-pointer ${currentContextName === 'Linen & Lo-Fi' ? 'active-playlist' : ''}`} onClick={() => playSmartPlaylist('lofi')}>
              <img src={defaultImg3} alt="Linen" className="bento-bg-grayscale" />
              <div className="bento-gradient-overlay-small"></div>
              <div className="bento-badge">Smart Playlist</div>
              <div className="bento-content-small">
                <div className="bento-top-right">
                  {currentContextName === 'Linen & Lo-Fi' && isPlaying ? (
                    <div className="eq-bars" style={{ '--bar-color': 'var(--color-primary)' }}><span></span><span></span><span></span></div>
                  ) : (
                    <span className="material-symbols-outlined text-tertiary">
                      {currentContextName === 'Linen & Lo-Fi' ? 'pause_circle' : 'play_circle'}
                    </span>
                  )}
                </div>
                <div>
                  <h4>Linen & Lo-Fi</h4>
                  <p>Ambient and Electronic.</p>
                </div>
              </div>
            </div>
          </div>
        </section>
      </div>

      <ConfirmModal 
        isOpen={alertModal.isOpen}
        onClose={() => setAlertModal(prev => ({ ...prev, isOpen: false }))}
        onConfirm={() => setAlertModal(prev => ({ ...prev, isOpen: false }))}
        title={alertModal.title}
        message={alertModal.message}
        confirmText="OK"
        cancelText={null}
      />
    </div>
  );
};

export default Home;
