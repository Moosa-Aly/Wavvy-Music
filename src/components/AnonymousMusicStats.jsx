import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './AnonymousMusicStats.css';

const AnonymousMusicStats = () => {
  const { user } = useContext(AuthContext);
  const { categorizedLibrary, playCounts } = useAudio();
  const [anonymousStats, setAnonymousStats] = useState(null);
  const [shareEnabled, setShareEnabled] = useState(false);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!user) {
      setLoading(false);
      return;
    }

    const fetchAnonymousStats = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('user_anonymous_stats')
          .select('*')
          .eq('user_id', user.uid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching anonymous stats:', error);
        } else if (data) {
          setAnonymousStats({
            shareEnabled: data.share_enabled,
            totalTracks: data.total_tracks,
            totalArtists: data.total_artists,
            totalGenres: data.total_genres,
            totalPlays: data.total_plays,
            genreDistribution: data.genre_distribution
          });
          setShareEnabled(data.share_enabled || false);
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

    const channel = supabase
      .channel('anonymous-stats-changes')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'user_anonymous_stats',
        filter: `user_id=eq.${user.uid}`
      }, () => {
        fetchAnonymousStats();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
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
          user_id: user.uid,
          share_enabled: true,
          total_tracks: totalTracks,
          total_artists: totalArtists,
          total_genres: totalGenres,
          total_plays: totalPlays,
          genre_distribution: genreDistribution,
          updated_at: new Date().toISOString()
        };

        const { error } = await supabase.from('user_anonymous_stats').upsert(stats, { onConflict: 'user_id' });
        
        if (error) {
          console.error('Error toggling sharing:', error);
          setShareEnabled(!newShareEnabled);
        } else {
          setAnonymousStats({
            shareEnabled: true,
            totalTracks,
            totalArtists,
            totalGenres,
            totalPlays,
            genreDistribution
          });
        }
      } else {
        const { error } = await supabase.from('user_anonymous_stats').upsert({
          user_id: user.uid,
          share_enabled: false,
          updated_at: new Date().toISOString()
        }, { onConflict: 'user_id' });
        
        if (error) {
          console.error('Error toggling sharing:', error);
          setShareEnabled(!newShareEnabled);
        }
      }
    } catch (error) {
      console.error('Error toggling sharing:', error);
      setShareEnabled(!shareEnabled); // Revert on error
    }
  };

  if (!user) {
    return (
      <div className="anonymous-music-stats" style={{ padding: 0, background: 'none', border: 'none', alignSelf: 'start', opacity: 0.65 }}>
        <div className="sharing-toggle" style={{ margin: 0 }}>
          <div className="toggle-info">
            <span className="toggle-label">Share Anonymous Stats</span>
            <span className="toggle-status" style={{ fontSize: '12px' }}>
              Sign in to enable
            </span>
          </div>
          <button className="toggle-button disabled" disabled style={{ opacity: 0.5, cursor: 'not-allowed' }}>
            <div className="toggle-slider" />
          </button>
        </div>
      </div>
    );
  }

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
