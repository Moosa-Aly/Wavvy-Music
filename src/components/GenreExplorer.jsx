import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './GenreExplorer.css';

const GenreExplorer = ({ friend }) => {
  const { categorizedLibrary } = useAudio();
  const [friendGenres, setFriendGenres] = useState([]);
  const [selectedGenre, setSelectedGenre] = useState(null);
  const [friendArtistsByGenre, setFriendArtistsByGenre] = useState({});
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!friend) return;

    const fetchFriendData = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('user_library_stats')
          .select('*')
          .eq('user_id', friend.friendUid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching friend genre data:', error);
        } else if (data) {
          const stats = data;
          setFriendGenres(stats.genres || []);
          
          // Mock artists by genre data (in real implementation, this would come from Supabase)
          const mockArtistsByGenre = {};
          stats.genres?.forEach(genre => {
            mockArtistsByGenre[genre] = [
              `Artist ${genre} 1`,
              `Artist ${genre} 2`,
              `Artist ${genre} 3`
            ];
          });
          setFriendArtistsByGenre(mockArtistsByGenre);
        } else {
          setFriendGenres([]);
          setFriendArtistsByGenre({});
        }
      } catch (error) {
        console.error('Error fetching friend genre data:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchFriendData();

    const channel = supabase
      .channel('friend-genre-explorer')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'user_library_stats',
        filter: `user_id=eq.${friend.friendUid}`
      }, () => {
        fetchFriendData();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [friend]);

  const localGenres = categorizedLibrary?.genres ? Object.keys(categorizedLibrary.genres) : [];
  const uniqueFriendGenres = friendGenres.filter(genre => !localGenres.includes(genre));

  if (loading) {
    return (
      <div className="genre-explorer">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading genre data...</p>
        </div>
      </div>
    );
  }

  if (friendGenres.length === 0) {
    return (
      <div className="genre-explorer">
        <div className="empty-state">
          <span className="material-symbols-outlined">category</span>
          <p>No genre data available for this friend</p>
        </div>
      </div>
    );
  }

  return (
    <div className="genre-explorer">
      <h3>
        <span className="material-symbols-outlined">explore</span>
        Genre Explorer
      </h3>

      <div className="genre-stats">
        <div className="genre-stat">
          <span className="stat-number">{friendGenres.length}</span>
          <span className="stat-label">Total Genres</span>
        </div>
        {uniqueFriendGenres.length > 0 && (
          <div className="genre-stat highlight">
            <span className="stat-number">{uniqueFriendGenres.length}</span>
            <span className="stat-label">New to Discover</span>
          </div>
        )}
      </div>

      <div className="genre-list">
        {friendGenres.map((genre, index) => {
          const isUnique = !localGenres.includes(genre);
          return (
            <div
              key={index}
              className={`genre-item ${isUnique ? 'unique' : ''} ${selectedGenre === genre ? 'selected' : ''}`}
              onClick={() => setSelectedGenre(selectedGenre === genre ? null : genre)}
            >
              <div className="genre-info">
                <span className="genre-name">{genre}</span>
                {isUnique && (
                  <span className="unique-badge">
                    <span className="material-symbols-outlined">new_releases</span>
                    New
                  </span>
                )}
              </div>
              <span className="material-symbols-outlined expand-icon">
                {selectedGenre === genre ? 'expand_less' : 'expand_more'}
              </span>
            </div>
          );
        })}
      </div>

      {selectedGenre && friendArtistsByGenre[selectedGenre] && (
        <div className="genre-artists">
          <h4>
            <span className="material-symbols-outlined">person</span>
            Artists in {selectedGenre}
          </h4>
          <div className="artists-list">
            {friendArtistsByGenre[selectedGenre].map((artist, index) => (
              <div key={index} className="artist-item">
                <span className="artist-name">{artist}</span>
                <button className="add-wishlist-btn" title="Add to wishlist">
                  <span className="material-symbols-outlined">add</span>
                </button>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};

export default GenreExplorer;
