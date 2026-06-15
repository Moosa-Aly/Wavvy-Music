import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { useAudio } from '../store/AudioContext';
import { doc, getDoc, onSnapshot } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './ArtistRecommendations.css';

const ArtistRecommendations = ({ friend }) => {
  const { categorizedLibrary } = useAudio();
  const [friendArtists, setFriendArtists] = useState([]);
  const [selectedGenre, setSelectedGenre] = useState('all');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!friend) return;

    const fetchFriendArtists = async () => {
      setLoading(true);
      try {
        const statsDoc = await getDoc(doc(db, 'users', friend.friendUid, 'library', 'stats'));
        if (statsDoc.exists()) {
          const stats = statsDoc.data();
          const artists = stats.artists || [];
          
          // Mock genre data for each artist
          const artistsWithGenres = artists.map((artist, index) => ({
            name: artist,
            genre: ['Rock', 'Pop', 'Hip-Hop', 'Jazz', 'Electronic', 'Country'][index % 6],
            friends: [friend.profile?.displayName || 'Friend']
          }));
          
          setFriendArtists(artistsWithGenres);
        } else {
          setFriendArtists([]);
        }
      } catch (error) {
        console.error('Error fetching friend artists:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchFriendArtists();

    const unsubscribe = onSnapshot(doc(db, 'users', friend.friendUid, 'library', 'stats'), (doc) => {
      if (doc.exists()) {
        const stats = doc.data();
        const artists = stats.artists || [];
        
        const artistsWithGenres = artists.map((artist, index) => ({
          name: artist,
          genre: ['Rock', 'Pop', 'Hip-Hop', 'Jazz', 'Electronic', 'Country'][index % 6],
          friends: [friend.profile?.displayName || 'Friend']
        }));
        
        setFriendArtists(artistsWithGenres);
      } else {
        setFriendArtists([]);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, [friend]);

  const localArtists = categorizedLibrary?.artists ? Object.keys(categorizedLibrary.artists) : [];
  const uniqueArtists = friendArtists.filter(artist => !localArtists.includes(artist.name));

  const genres = ['all', ...new Set(friendArtists.map(a => a.genre))];
  
  const filteredArtists = selectedGenre === 'all' 
    ? uniqueArtists 
    : uniqueArtists.filter(artist => artist.genre === selectedGenre);

  const addToWishlist = (artistName) => {
    // In a real implementation, this would add to the user's wishlist
    console.log('Adding to wishlist:', artistName);
  };

  if (loading) {
    return (
      <div className="artist-recommendations">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading recommendations...</p>
        </div>
      </div>
    );
  }

  if (friendArtists.length === 0) {
    return (
      <div className="artist-recommendations">
        <div className="empty-state">
          <span className="material-symbols-outlined">person_search</span>
          <p>No artist recommendations available</p>
        </div>
      </div>
    );
  }

  return (
    <div className="artist-recommendations">
      <h3>
        <span className="material-symbols-outlined">recommend</span>
        Artist Recommendations
      </h3>

      <div className="genre-filter">
        <span className="filter-label">Filter by genre:</span>
        <div className="genre-buttons">
          {genres.map((genre) => (
            <button
              key={genre}
              className={`genre-button ${selectedGenre === genre ? 'active' : ''}`}
              onClick={() => setSelectedGenre(genre)}
            >
              {genre.charAt(0).toUpperCase() + genre.slice(1)}
            </button>
          ))}
        </div>
      </div>

      {filteredArtists.length === 0 ? (
        <div className="empty-state">
          <span className="material-symbols-outlined">filter_list_off</span>
          <p>No artists found for this filter</p>
        </div>
      ) : (
        <div className="artists-list">
          {filteredArtists.map((artist, index) => (
            <div key={index} className="artist-card">
              <div className="artist-info">
                <div className="artist-icon">
                  <span className="material-symbols-outlined">person</span>
                </div>
                <div className="artist-details">
                  <span className="artist-name">{artist.name}</span>
                  <span className="artist-genre">{artist.genre}</span>
                </div>
              </div>
              <div className="artist-actions">
                <div className="friend-tags">
                  {artist.friends.map((friendName, idx) => (
                    <span key={idx} className="friend-tag">
                      <span className="material-symbols-outlined">person</span>
                      {friendName}
                    </span>
                  ))}
                </div>
                <button
                  className="add-wishlist-btn"
                  onClick={() => addToWishlist(artist.name)}
                  title="Add to wishlist"
                >
                  <span className="material-symbols-outlined">add</span>
                </button>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

export default ArtistRecommendations;
