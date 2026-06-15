import { useState, useEffect } from 'react';
import { useAudio } from '../store/AudioContext';
import { useFriends } from '../store/FriendsContext';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { collection, getDocs, doc, getDoc, setDoc, serverTimestamp } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './MusicTasteMatch.css';

const MusicTasteMatch = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const { categorizedLibrary } = useAudio();
  const [matchData, setMatchData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [topSongs, setTopSongs] = useState([]);
  const [topArtists, setTopArtists] = useState([]);

  useEffect(() => {
    fetchFriendStats();
  }, [friend, categorizedLibrary]);

  const fetchFriendStats = async () => {
    if (!friend) {
      setLoading(false);
      return;
    }

    setLoading(true);

    try {
      // Get friend's playCounts from Firestore
      const playCountsRef = collection(db, 'users', friend.friendUid, 'playCounts');
      const playCountsSnapshot = await getDocs(playCountsRef);
      
      const playData = [];
      const artistCounts = {};

      playCountsSnapshot.forEach(doc => {
        const data = doc.data();
        const title = doc.id;
        let artist = data.artist || 'Unknown Artist';

        // Fallback: If artist is unknown, try to find it in the local library by title
        if (artist === 'Unknown Artist' && categorizedLibrary?.all) {
          const localMatch = categorizedLibrary.all.find(
            track => track.title.toLowerCase() === title.toLowerCase()
          );
          if (localMatch && localMatch.artist) {
            artist = localMatch.artist;
          }
        }

        playData.push({
          title,
          count: data.count || 0,
          artist
        });

        // Aggregate artist counts
        if (artist !== 'Unknown Artist') {
          artistCounts[artist] = (artistCounts[artist] || 0) + (data.count || 1);
        }
      });

      // Sort to get Top 5 Songs
      const sortedSongs = playData.sort((a, b) => b.count - a.count).slice(0, 5);
      
      // Sort to get Top 3 Artists
      const sortedArtists = Object.entries(artistCounts)
        .map(([artist, count]) => ({ artist, count }))
        .sort((a, b) => b.count - a.count)
        .slice(0, 3)
        .map(item => item.artist);

      setTopSongs(sortedSongs);
      setTopArtists(sortedArtists);

      // We still calculate a basic score if we want, or just set true to show data
      if (sortedSongs.length > 0) {
        setMatchData(true);
      } else {
        setMatchData(false);
      }

    } catch (error) {
      console.error('Error fetching friend stats:', error);
    } finally {
      setLoading(false);
    }
  };

  if (loading) {
    return (
      <div className="music-taste-match">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Analyzing listening history...</p>
        </div>
      </div>
    );
  }

  if (!matchData) {
    return (
      <div className="music-taste-match">
        <div className="empty-state">
          <span className="material-symbols-outlined">library_music</span>
          <p>Friend hasn't listened to any songs yet</p>
        </div>
      </div>
    );
  }

  return (
    <div className="music-taste-match">
      <h3>
        <span className="material-symbols-outlined">star</span>
        Listening History
      </h3>

      {topArtists.length > 0 && (
        <div className="shared-content">
          <h4>
            <span className="material-symbols-outlined">mic</span>
            Top Artists
          </h4>
          <div className="shared-items">
            {topArtists.map((artist, index) => (
              <span key={index} className="shared-item">{artist}</span>
            ))}
          </div>
        </div>
      )}

      {topSongs.length > 0 && (
        <div className="shared-content">
          <h4>
            <span className="material-symbols-outlined">music_note</span>
            Most Listened Songs
          </h4>
          <div className="top-songs-list">
            {topSongs.map((song, index) => (
              <div key={index} className="top-song-item">
                <span className="song-rank">{index + 1}</span>
                <div className="song-details">
                  <span className="song-title">{song.title}</span>
                  <span className="song-artist">{song.artist}</span>
                </div>
                <span className="song-count">{song.count} plays</span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};

export default MusicTasteMatch;
