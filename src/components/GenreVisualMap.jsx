import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './GenreVisualMap.css';

const GenreVisualMap = ({ friend }) => {
  const { categorizedLibrary } = useAudio();
  const [friendGenres, setFriendGenres] = useState([]);
  const [selectedGenre, setSelectedGenre] = useState(null);
  const [loading, setLoading] = useState(true);

  const genreColors = {
    'Rock': '#ef4444',
    'Pop': '#f97316',
    'Hip-Hop': '#eab308',
    'Jazz': '#22c55e',
    'Blues': '#06b6d4',
    'Classical': '#8b5cf6',
    'Electronic': '#ec4899',
    'Country': '#f59e0b',
    'R&B': '#6366f1',
    'Metal': '#dc2626',
    'Folk': '#84cc16',
    'Soul': '#a855f7',
    'Reggae': '#10b981',
    'Punk': '#f43f5e',
    'Indie': '#14b8a6',
    'Dance': '#d946ef',
    'Alternative': '#0ea5e9',
    'Unknown': '#6b7280'
  };

  useEffect(() => {
    if (!friend) return;

    const fetchFriendGenres = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('user_library_stats')
          .select('genres')
          .eq('user_id', friend.friendUid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching friend genres:', error);
        } else if (data) {
          setFriendGenres(data.genres || []);
        } else {
          setFriendGenres([]);
        }
      } catch (error) {
        console.error('Error fetching friend genres:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchFriendGenres();

    const channel = supabase
      .channel('friend-genre-visual-map')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'user_library_stats',
        filter: `user_id=eq.${friend.friendUid}`
      }, () => {
        fetchFriendGenres();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [friend]);

  const localGenres = categorizedLibrary?.genres ? Object.keys(categorizedLibrary.genres) : [];
  const allGenres = [...new Set([...localGenres, ...friendGenres])];
  
  const genreData = allGenres.map((genre, index) => {
    const inLocal = localGenres.includes(genre);
    const inFriend = friendGenres.includes(genre);
    const overlap = inLocal && inFriend;
    
    return {
      name: genre,
      inLocal,
      inFriend,
      overlap,
      color: genreColors[genre] || genreColors['Unknown'],
      popularity: Math.random() * 100 // Mock popularity data
    };
  });

  if (loading) {
    return (
      <div className="genre-visual-map">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading genre map...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="genre-visual-map">
      <h3>
        <span className="material-symbols-outlined">map</span>
        Genre Visual Map
      </h3>

      <div className="map-legend">
        <div className="legend-item">
          <div className="legend-dot overlap" />
          <span>Both Libraries</span>
        </div>
        <div className="legend-item">
          <div className="legend-dot local" />
          <span>Your Library</span>
        </div>
        <div className="legend-item">
          <div className="legend-dot friend" />
          <span>Friend's Library</span>
        </div>
      </div>

      <div className="genre-map-container">
        <div className="genre-map">
          {genreData.map((genre, index) => {
            const size = 30 + (genre.popularity * 0.5);
            const x = 50 + Math.cos(index * 0.8) * 35;
            const y = 50 + Math.sin(index * 0.8) * 35;
            
            return (
              <div
                key={index}
                className={`genre-bubble ${genre.overlap ? 'overlap' : genre.inLocal ? 'local' : genre.inFriend ? 'friend' : ''}`}
                style={{
                  left: `${x}%`,
                  top: `${y}%`,
                  width: `${size}px`,
                  height: `${size}px`,
                  backgroundColor: genre.color,
                  transform: selectedGenre === genre.name ? 'scale(1.2)' : 'scale(1)',
                  zIndex: selectedGenre === genre.name ? 10 : 1
                }}
                onClick={() => setSelectedGenre(selectedGenre === genre.name ? null : genre.name)}
                title={`${genre.name}${genre.overlap ? ' (in both)' : genre.inLocal ? ' (your library)' : genre.inFriend ? " (friend's library)" : ''}`}
              >
                <span className="genre-bubble-label">{genre.name}</span>
              </div>
            );
          })}
        </div>
      </div>

      {selectedGenre && (
        <div className="genre-details">
          <h4>
            <span className="material-symbols-outlined">info</span>
            {selectedGenre}
          </h4>
          <div className="genre-stats">
            <div className="genre-stat">
              <span className="stat-label">In Your Library:</span>
              <span className="stat-value">
                {genreData.find(g => g.name === selectedGenre)?.inLocal ? 'Yes' : 'No'}
              </span>
            </div>
            <div className="genre-stat">
              <span className="stat-label">In Friend's Library:</span>
              <span className="stat-value">
                {genreData.find(g => g.name === selectedGenre)?.inFriend ? 'Yes' : 'No'}
              </span>
            </div>
            <div className="genre-stat">
              <span className="stat-label">Overlap:</span>
              <span className="stat-value">
                {genreData.find(g => g.name === selectedGenre)?.overlap ? 'Yes' : 'No'}
              </span>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default GenreVisualMap;
