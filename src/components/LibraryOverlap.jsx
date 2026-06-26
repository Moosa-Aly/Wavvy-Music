import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './LibraryOverlap.css';

const LibraryOverlap = ({ friend }) => {
  const { categorizedLibrary } = useAudio();
  const [friendLibrary, setFriendLibrary] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!friend) return;

    const fetchFriendLibrary = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('user_library_stats')
          .select('*')
          .eq('user_id', friend.friendUid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching friend library:', error);
        } else if (data) {
          setFriendLibrary({
            artists: data.artists || [],
            genres: data.genres || [],
            totalTracks: data.total_tracks || 0
          });
        } else {
          setFriendLibrary(null);
        }
      } catch (error) {
        console.error('Error fetching friend library:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchFriendLibrary();

    const channel = supabase
      .channel('friend-library-stats')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'user_library_stats',
        filter: `user_id=eq.${friend.friendUid}`
      }, () => {
        fetchFriendLibrary();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [friend]);

  const localArtists = categorizedLibrary?.artists ? Object.keys(categorizedLibrary.artists) : [];
  const localGenres = categorizedLibrary?.genres ? Object.keys(categorizedLibrary.genres) : [];
  const localTracks = categorizedLibrary?.all?.length || 0;

  const friendArtists = friendLibrary?.artists || [];
  const friendGenres = friendLibrary?.genres || [];
  const friendTracks = friendLibrary?.totalTracks || 0;

  const sharedArtists = localArtists.filter(artist => friendArtists.includes(artist));
  const sharedGenres = localGenres.filter(genre => friendGenres.includes(genre));

  const artistOverlap = localArtists.length > 0 ? (sharedArtists.length / localArtists.length) * 100 : 0;
  const genreOverlap = localGenres.length > 0 ? (sharedGenres.length / localGenres.length) * 100 : 0;
  const overallOverlap = (artistOverlap + genreOverlap) / 2;

  if (loading) {
    return (
      <div className="library-overlap">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Analyzing library overlap...</p>
        </div>
      </div>
    );
  }

  if (!friendLibrary) {
    return (
      <div className="library-overlap">
        <div className="empty-state">
          <span className="material-symbols-outlined">compare_arrows</span>
          <p>No library data available for comparison</p>
        </div>
      </div>
    );
  }

  return (
    <div className="library-overlap">
      <h3>
        <span className="material-symbols-outlined">compare_arrows</span>
        Library Overlap
      </h3>

      <div className="overlap-score">
        <div className="score-circle">
          <svg viewBox="0 0 100 100" className="venn-diagram">
            <circle cx="35" cy="50" r="30" fill="rgba(255, 181, 156, 0.3)" stroke="var(--color-primary)" strokeWidth="2" />
            <circle cx="65" cy="50" r="30" fill="rgba(99, 102, 241, 0.3)" stroke="#6366f1" strokeWidth="2" />
            <text x="35" y="55" textAnchor="middle" fill="var(--color-on-surface)" fontSize="10">You</text>
            <text x="65" y="55" textAnchor="middle" fill="var(--color-on-surface)" fontSize="10">Friend</text>
          </svg>
          <div className="score-number">{Math.round(overallOverlap)}%</div>
          <div className="score-label">Overall Match</div>
        </div>
      </div>

      <div className="overlap-stats">
        <div className="overlap-stat">
          <div className="stat-header">
            <span className="stat-icon">
              <span className="material-symbols-outlined">person</span>
            </span>
            <span className="stat-title">Artists</span>
          </div>
          <div className="stat-details">
            <div className="stat-row">
              <span className="stat-label">Shared:</span>
              <span className="stat-value">{sharedArtists.length}</span>
            </div>
            <div className="stat-row">
              <span className="stat-label">Overlap:</span>
              <span className="stat-value">{Math.round(artistOverlap)}%</span>
            </div>
            <div className="progress-bar">
              <div className="progress-fill" style={{ width: `${artistOverlap}%` }} />
            </div>
          </div>
        </div>

        <div className="overlap-stat">
          <div className="stat-header">
            <span className="stat-icon">
              <span className="material-symbols-outlined">category</span>
            </span>
            <span className="stat-title">Genres</span>
          </div>
          <div className="stat-details">
            <div className="stat-row">
              <span className="stat-label">Shared:</span>
              <span className="stat-value">{sharedGenres.length}</span>
            </div>
            <div className="stat-row">
              <span className="stat-label">Overlap:</span>
              <span className="stat-value">{Math.round(genreOverlap)}%</span>
            </div>
            <div className="progress-bar">
              <div className="progress-fill" style={{ width: `${genreOverlap}%` }} />
            </div>
          </div>
        </div>
      </div>

      {sharedArtists.length > 0 && (
        <div className="shared-content">
          <h4>
            <span className="material-symbols-outlined">group</span>
            Shared Artists ({sharedArtists.length})
          </h4>
          <div className="shared-items">
            {sharedArtists.slice(0, 10).map((artist, index) => (
              <span key={index} className="shared-item">{artist}</span>
            ))}
            {sharedArtists.length > 10 && (
              <span className="shared-item more">+{sharedArtists.length - 10} more</span>
            )}
          </div>
        </div>
      )}

      {sharedGenres.length > 0 && (
        <div className="shared-content">
          <h4>
            <span className="material-symbols-outlined">category</span>
            Shared Genres ({sharedGenres.length})
          </h4>
          <div className="shared-items">
            {sharedGenres.slice(0, 10).map((genre, index) => (
              <span key={index} className="shared-item">{genre}</span>
            ))}
            {sharedGenres.length > 10 && (
              <span className="shared-item more">+{sharedGenres.length - 10} more</span>
            )}
          </div>
        </div>
      )}
    </div>
  );
};

export default LibraryOverlap;
