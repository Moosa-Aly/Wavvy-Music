import React, { useContext, useState, useEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import { AudioContext, usePlaybackProgress } from '../store/AudioContext';
import { get, set } from 'idb-keyval';
import './Lyrics.css';

const parseLRC = (lrcString) => {
  const lines = lrcString.split('\n');
  const parsed = [];
  const timeRegex = /\[(\d{2}):(\d{2})\.(\d{2,3})\]/;
  lines.forEach(line => {
    const match = timeRegex.exec(line);
    if (match) {
      const min = parseInt(match[1], 10);
      const sec = parseInt(match[2], 10);
      const ms = parseInt(match[3], 10) * (match[3].length === 2 ? 10 : 1);
      const timeInSeconds = min * 60 + sec + ms / 1000;
      const text = line.replace(timeRegex, '').trim();
      if (text) {
         parsed.push({ time: timeInSeconds, text });
      }
    }
  });
  return parsed;
};

// Module-level cache so lyrics survive tab switches
const lyricsCache = {};

const Lyrics = () => {
  const { currentTrack, isPlaying, togglePlayPause, seek, skipNext, skipPrev } = useContext(AudioContext);
  const { progress, duration } = usePlaybackProgress();
  const [lyricsData, setLyricsData] = useState([]);
  const [activeLine, setActiveLine] = useState(0);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [isSynced, setIsSynced] = useState(false);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const containerRef = useRef(null);

  // Try to extract artist from track title
  const parseTrackInfo = () => {
    if (!currentTrack) return { artist: '', title: '' };
    const name = currentTrack.title || '';
    const parts = name.split(/[-–—]/);
    const artist = currentTrack.artist !== "Unknown Artist" ? currentTrack.artist : (parts.length >= 2 ? parts[0].trim().replace(/_/g, ' ') : '');
    const title = parts.length >= 2 && currentTrack.artist === "Unknown Artist" ? parts.slice(1).join('-').trim().replace(/_/g, ' ') : name.replace(/_/g, ' ');
    return { artist, title };
  };

  useEffect(() => {
    const controller = new AbortController();
    const { signal } = controller;

    const fetchLyrics = async () => {
      if (!currentTrack) return;
      
      const cacheKey = currentTrack.name;
      
      // If we already have cached lyrics for this exact track, use them
      if (lyricsCache[cacheKey]) {
        const cached = lyricsCache[cacheKey];
        if (signal.aborted) return;
        setLyricsData(cached.data);
        setIsSynced(cached.synced);
        setError(cached.error);
        setLoading(false);
        return;
      }
      
      const idbKey = `wavvy_lyrics_${cacheKey}`;
      try {
        const idbCached = await get(idbKey);
        if (signal.aborted) return;
        if (idbCached) {
          lyricsCache[cacheKey] = idbCached;
          setLyricsData(idbCached.data);
          setIsSynced(idbCached.synced);
          setError(idbCached.error);
          setLoading(false);
          return;
        }
      } catch (err) {
        if (signal.aborted) return;
        console.warn('Failed to read lyrics from IDB:', err);
      }
      
      if (signal.aborted) return;
      setLoading(true);
      setError(null);
      setLyricsData([]);
      setIsSynced(false);

      const { artist, title } = parseTrackInfo();
      
      if (!title) {
        if (signal.aborted) return;
        setError('Could not detect title from filename.');
        setLoading(false);
        return;
      }

      try {
        // Use LRCLIB for synced lyrics
        let url = `https://lrclib.net/api/search?track_name=${encodeURIComponent(title)}`;
        if (artist) url += `&artist_name=${encodeURIComponent(artist)}`;
        
        const res = await fetch(url, { signal });
        if (signal.aborted) return;
        if (!res.ok) throw new Error('Not found');
        const data = await res.json();
        if (signal.aborted) return;
        
        if (data && data.length > 0) {
          const trackMatch = data[0]; // Take best match
          if (trackMatch.syncedLyrics) {
            const parsed = parseLRC(trackMatch.syncedLyrics);
            if (signal.aborted) return;
            setLyricsData(parsed);
            setIsSynced(true);
            const cachedValue = { data: parsed, synced: true, error: null };
            lyricsCache[cacheKey] = cachedValue;
            set(idbKey, cachedValue).catch(console.warn);
          } else if (trackMatch.plainLyrics) {
            const plain = trackMatch.plainLyrics.split('\n').filter(l => l.trim()).map(text => ({ time: -1, text }));
            if (signal.aborted) return;
            setLyricsData(plain);
            setIsSynced(false);
            const cachedValue = { data: plain, synced: false, error: null };
            lyricsCache[cacheKey] = cachedValue;
            set(idbKey, cachedValue).catch(console.warn);
          } else {
            throw new Error('Empty');
          }
        } else {
          throw new Error('Not found');
        }
      } catch (err) {
        if (signal.aborted || err.name === 'AbortError') return;
        const errMsg = `Lyrics not found for "${artist ? artist + ' - ' : ''}${title}".`;
        setError(errMsg);
        const errorValue = { data: [], synced: false, error: errMsg };
        lyricsCache[cacheKey] = errorValue;
        set(idbKey, errorValue).catch(console.warn);
      } finally {
        if (!signal.aborted) {
          setLoading(false);
        }
      }
    };
    fetchLyrics();

    return () => {
      controller.abort();
    };
  }, [currentTrack]);

  // True sync engine
  useEffect(() => {
    if (isSynced && lyricsData.length > 0) {
      // Find the last line whose time is <= progress
      let activeIdx = -1;
      for (let i = 0; i < lyricsData.length; i++) {
        if (progress >= lyricsData[i].time - 0.2) { // 0.2s pre-highlight for better feel
          activeIdx = i;
        } else {
          break;
        }
      }
      if (activeIdx >= 0) setActiveLine(activeIdx);
    } else if (!isSynced && lyricsData.length > 0 && duration > 0) {
      // Fallback percentage
      const fraction = progress / duration;
      const lineIndex = Math.floor(fraction * lyricsData.length);
      setActiveLine(Math.min(lineIndex, lyricsData.length - 1));
    }
  }, [progress, duration, lyricsData, isSynced]);

  // Auto-scroll to active line
  useEffect(() => {
    const timer = setTimeout(() => {
      if (containerRef.current) {
        const activeEl = containerRef.current.querySelector('.lyric-line-active');
        if (activeEl) {
          activeEl.scrollIntoView({ behavior: 'smooth', block: 'center' });
        }
      }
    }, 30);
    
    return () => clearTimeout(timer);
  }, [activeLine, isFullscreen]);

  const formatTime = (t) => {
    if (isNaN(t)) return '0:00';
    const m = Math.floor(t / 60);
    const s = Math.floor(t % 60);
    return `${m}:${s < 10 ? '0' : ''}${s}`;
  };

  const { artist, title } = parseTrackInfo();

  const content = (
    <div className={`view-container lyrics-view ${isFullscreen ? 'fullscreen' : ''}`}>
      {/* Atmospheric glow */}
      <div className="lyrics-ambient-glow"></div>

      <div className="lyrics-workspace">
        {/* Center: Scrolling Lyrics Display */}
        <div className="lyrics-center-wrapper">
          <div className="lyrics-center" ref={containerRef}>
            {!currentTrack && (
              <div className="lyrics-empty-state">
                <span className="material-symbols-outlined" style={{ fontSize: 64, color: 'var(--color-primary)', fontVariationSettings: "'FILL' 1" }}>lyrics</span>
                <h2>No Track Playing</h2>
                <p>Play a song to see its lyrics here.</p>
              </div>
            )}

          {loading && (
            <div className="lyrics-empty-state">
              <span className="material-symbols-outlined animate-spin" style={{ fontSize: 48, color: 'var(--color-primary)' }}>sync</span>
              <p>Searching for synced lyrics...</p>
            </div>
          )}

          {error && (
            <div className="lyrics-empty-state">
              <span className="material-symbols-outlined" style={{ fontSize: 48, color: 'var(--color-on-surface-variant)' }}>lyrics</span>
              <p>{error}</p>
            </div>
          )}

          {lyricsData.length > 0 && lyricsData.map((line, i) => (
            <p 
              key={i} 
              className={`lyric-line ${i === activeLine ? 'lyric-line-active' : i < activeLine ? 'lyric-line-past' : 'lyric-line-future'}`}
              onClick={() => {
                if (isSynced && line.time > 0) {
                  seek(line.time);
                } else {
                  // Fallback jump
                  const targetTime = (i / lyricsData.length) * duration;
                  seek(targetTime);
                }
              }}
            >
              {line.text}
            </p>
          ))}
          </div>

          {/* Fullscreen Toggle Button at Bottom Right */}
          <button 
            className="lyrics-fullscreen-btn" 
            onClick={() => setIsFullscreen(!isFullscreen)}
            title={isFullscreen ? "Exit Fullscreen" : "Enter Fullscreen"}
          >
            <span className="material-symbols-outlined">
              {isFullscreen ? 'fullscreen_exit' : 'fullscreen'}
            </span>
          </button>
        </div>

        {/* Right: Track Info Panel */}
        <aside className="lyrics-sidebar">
          <div className="lyrics-sidebar-header">
            <h2>Now Playing</h2>
          </div>
          <div className="lyrics-sidebar-content">
            {currentTrack ? (
              <>
                <div className="lyrics-track-card">
                  <div className="lyrics-track-icon" style={{ overflow: 'hidden' }}>
                    {currentTrack.coverArt ? (
                       <img src={currentTrack.coverArt} alt="Cover" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : (
                       <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1", fontSize: 32 }}>music_note</span>
                    )}
                  </div>
                  <div>
                    <h3>{title || currentTrack.title}</h3>
                    <p>{artist || 'Unknown Artist'}</p>
                  </div>
                </div>
                
                <div className="lyrics-info-row">
                  <span className="material-symbols-outlined">schedule</span>
                  <span>{formatTime(progress)} / {formatTime(duration)}</span>
                </div>

                <div className="lyrics-info-row">
                  <span className="material-symbols-outlined">sync</span>
                  <span>{isSynced ? 'Live Sync Active' : 'Static Lyrics'}</span>
                </div>
              </>
            ) : (
              <p className="text-muted">No track selected.</p>
            )}
          </div>
        </aside>
      </div>
    </div>
  );

  return isFullscreen ? createPortal(content, document.body) : content;
};

export default Lyrics;
