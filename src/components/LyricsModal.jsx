import React, { useState, useEffect } from 'react';
import './LyricsModal.css';

const LyricsModal = ({ artist, title, onClose }) => {
  const [lyrics, setLyrics] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    const fetchLyrics = async () => {
      setLoading(true);
      setError(null);
      try {
        // Use lyrics.ovh free API
        const res = await fetch(`https://api.lyrics.ovh/v1/${encodeURIComponent(artist)}/${encodeURIComponent(title)}`);
        if (!res.ok) throw new Error('Not found');
        const data = await res.json();
        setLyrics(data.lyrics);
      } catch (err) {
        setError('Lyrics not found for this track. Try a mainstream song!');
      } finally {
        setLoading(false);
      }
    };
    if (artist && title) {
      fetchLyrics();
    } else {
      setError('No track info available to search lyrics.');
      setLoading(false);
    }
  }, [artist, title]);

  return (
    <div className="lyrics-overlay" onClick={onClose}>
      <div className="lyrics-modal" onClick={(e) => e.stopPropagation()}>
        <div className="lyrics-modal-header">
          <div>
            <h2>{title || 'Unknown Track'}</h2>
            <p>{artist || 'Unknown Artist'}</p>
          </div>
          <button className="lyrics-close-btn" onClick={onClose}>
            <span className="material-symbols-outlined">close</span>
          </button>
        </div>
        <div className="lyrics-body">
          {loading && (
            <div className="lyrics-loading">
              <span className="material-symbols-outlined animate-spin">sync</span>
              <p>Fetching lyrics...</p>
            </div>
          )}
          {error && (
            <div className="lyrics-error">
              <span className="material-symbols-outlined">lyrics</span>
              <p>{error}</p>
            </div>
          )}
          {lyrics && (
            <pre className="lyrics-text">{lyrics}</pre>
          )}
        </div>
      </div>
    </div>
  );
};

export default LyricsModal;
