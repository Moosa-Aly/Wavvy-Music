import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { doc, getDoc, setDoc, onSnapshot, serverTimestamp } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './AnonymousMusicStats.css';

const AnonymousMusicStats = () => {
  const { user } = useContext(AuthContext);
  const { categorizedLibrary, playCounts } = useAudio();
  const [anonymousStats, setAnonymousStats] = useState(null);
  const [shareEnabled, setShareEnabled] = useState(false);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!user) return;

    const fetchAnonymousStats = async () => {
      setLoading(true);
      try {
        const statsDoc = await getDoc(doc(db, 'users', user.uid, 'anonymousStats', 'data'));
        if (statsDoc.exists()) {
          const data = statsDoc.data();
          setAnonymousStats(data);
          setShareEnabled(data.shareEnabled || false);
        } else {
          setAnonymousStats(null);
          setShareEnabled(false);
        }
      } catch (error) {
        console.error('Error fetching anonymous stats:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchAnonymousStats();

    const unsubscribe = onSnapshot(doc(db, 'users', user.uid, 'anonymousStats', 'data'), (doc) => {
      if (doc.exists()) {
        const data = doc.data();
        setAnonymousStats(data);
        setShareEnabled(data.shareEnabled || false);
      } else {
        setAnonymousStats(null);
        setShareEnabled(false);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, [user]);

  const toggleSharing = async () => {
    if (!user) return;

    try {
      const newShareEnabled = !shareEnabled;
      setShareEnabled(newShareEnabled);

      if (newShareEnabled) {
        // Calculate anonymous aggregate stats
        const totalTracks = categorizedLibrary?.all?.length || 0;
        const totalArtists = categorizedLibrary?.artists ? Object.keys(categorizedLibrary.artists).length : 0;
        const totalGenres = categorizedLibrary?.genres ? Object.keys(categorizedLibrary.genres).length : 0;
        const totalPlays = Object.values(playCounts).reduce((sum, count) => sum + count, 0);

        // Calculate genre distribution (percentages only, no specific tracks)
        const genreDistribution = {};
        if (categorizedLibrary?.genres) {
          Object.keys(categorizedLibrary.genres).forEach(genre => {
            const count = categorizedLibrary.genres[genre].length;
            genreDistribution[genre] = Math.round((count / totalTracks) * 100);
          });
        }

        const stats = {
          shareEnabled: true,
          totalTracks,
          totalArtists,
          totalGenres,
          totalPlays,
          genreDistribution,
          lastUpdated: serverTimestamp()
        };

        await setDoc(doc(db, 'users', user.uid, 'anonymousStats', 'data'), stats, { merge: true });
        setAnonymousStats(stats);
      } else {
        await setDoc(doc(db, 'users', user.uid, 'anonymousStats', 'data'), {
          shareEnabled: false,
          lastUpdated: serverTimestamp()
        }, { merge: true });
      }
    } catch (error) {
      console.error('Error toggling sharing:', error);
      setShareEnabled(!shareEnabled); // Revert on error
    }
  };

  if (loading) {
    return (
      <div className="anonymous-music-stats">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading privacy settings...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="anonymous-music-stats" style={{ padding: 0, background: 'none', border: 'none', alignSelf: 'start' }}>
      <div className="sharing-toggle" style={{ margin: 0 }}>
        <div className="toggle-info">
          <span className="toggle-label">Share Anonymous Stats</span>
          <span className="toggle-status">
            {shareEnabled ? 'Enabled' : 'Disabled'}
          </span>
        </div>
        <button
          className={`toggle-button ${shareEnabled ? 'enabled' : 'disabled'}`}
          onClick={toggleSharing}
        >
          <div className="toggle-slider" />
        </button>
      </div>
    </div>
  );
};

export default AnonymousMusicStats;
