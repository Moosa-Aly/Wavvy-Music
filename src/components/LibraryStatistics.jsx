import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { doc, getDoc, onSnapshot } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './LibraryStatistics.css';

const LibraryStatistics = ({ friend }) => {
  const { getFriendProfile } = useFriends();
  const [stats, setStats] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!friend) return;

    const fetchStats = async () => {
      setLoading(true);
      try {
        const statsDoc = await getDoc(doc(db, 'users', friend.friendUid, 'library', 'stats'));
        if (statsDoc.exists()) {
          setStats(statsDoc.data());
        } else {
          setStats(null);
        }
      } catch (error) {
        console.error('Error fetching library statistics:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchStats();

    // Set up real-time listener
    const unsubscribe = onSnapshot(doc(db, 'users', friend.friendUid, 'library', 'stats'), (doc) => {
      if (doc.exists()) {
        setStats(doc.data());
      } else {
        setStats(null);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, [friend]);

  if (loading) {
    return (
      <div className="library-statistics">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading library statistics...</p>
        </div>
      </div>
    );
  }

  if (!stats) {
    return (
      <div className="library-statistics">
        <div className="empty-state">
          <span className="material-symbols-outlined">bar_chart</span>
          <p>No library statistics available</p>
        </div>
      </div>
    );
  }

  const totalTracks = stats.totalTracks || 0;
  const totalArtists = stats.artists?.length || 0;
  const totalGenres = stats.genres?.length || 0;

  // Calculate genre distribution (mock data for now, would need more detailed stats)
  const genreDistribution = stats.genres?.slice(0, 6).map((genre, index) => ({
    name: genre,
    percentage: Math.max(5, 30 - index * 5) // Mock distribution
  })) || [];

  return (
    <div className="library-statistics">
      <h3>
        <span className="material-symbols-outlined">bar_chart</span>
        Library Statistics
      </h3>

      <div className="stats-grid">
        <div className="stat-card">
          <div className="stat-icon">
            <span className="material-symbols-outlined">music_note</span>
          </div>
          <div className="stat-content">
            <span className="stat-value">{totalTracks}</span>
            <span className="stat-label">Total Tracks</span>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon">
            <span className="material-symbols-outlined">person</span>
          </div>
          <div className="stat-content">
            <span className="stat-value">{totalArtists}</span>
            <span className="stat-label">Artists</span>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon">
            <span className="material-symbols-outlined">category</span>
          </div>
          <div className="stat-content">
            <span className="stat-value">{totalGenres}</span>
            <span className="stat-label">Genres</span>
          </div>
        </div>
      </div>

      {genreDistribution.length > 0 && (
        <div className="genre-distribution">
          <h4>Genre Distribution</h4>
          <div className="genre-bars">
            {genreDistribution.map((genre, index) => (
              <div key={index} className="genre-bar-item">
                <span className="genre-name">{genre.name}</span>
                <div className="genre-bar-container">
                  <div 
                    className="genre-bar-fill"
                    style={{ width: `${genre.percentage}%` }}
                  />
                  <span className="genre-percentage">{genre.percentage}%</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};

export default LibraryStatistics;
