import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './MusicMilestones.css';

const MusicMilestones = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const { categorizedLibrary, playCounts } = useAudio();
  const [milestones, setMilestones] = useState([]);
  const [loading, setLoading] = useState(true);

  const milestoneDefinitions = [
    { id: 'first_song', name: 'First Song', description: 'Listened to your first song', icon: 'music_note', threshold: 1, type: 'songs' },
    { id: '10_songs', name: 'Music Lover', description: 'Listened to 10 songs', icon: 'headphones', threshold: 10, type: 'songs' },
    { id: '50_songs', name: 'Dedicated Listener', description: 'Listened to 50 songs', icon: 'library_music', threshold: 50, type: 'songs' },
    { id: '100_songs', name: 'Music Enthusiast', description: 'Listened to 100 songs', icon: 'equalizer', threshold: 100, type: 'songs' },
    { id: '500_songs', name: 'Super Listener', description: 'Listened to 500 songs', icon: 'star', threshold: 500, type: 'songs' },
    { id: '1000_songs', name: 'Music Master', description: 'Listened to 1000 songs', icon: 'emoji_events', threshold: 1000, type: 'songs' },
    { id: '5_artists', name: 'Explorer', description: 'Discovered 5 artists', icon: 'explore', threshold: 5, type: 'artists' },
    { id: '10_artists', name: 'Music Curator', description: 'Discovered 10 artists', icon: 'person_search', threshold: 10, type: 'artists' },
    { id: '25_artists', name: 'Genre Hopper', description: 'Discovered 25 artists', icon: 'diversity_3', threshold: 25, type: 'artists' },
    { id: '50_artists', name: 'Music Collector', description: 'Discovered 50 artists', icon: 'collections', threshold: 50, type: 'artists' },
    { id: '5_genres', name: 'Genre Explorer', description: 'Listened to 5 genres', icon: 'category', threshold: 5, type: 'genres' },
    { id: '10_genres', name: 'Eclectic Taste', description: 'Listened to 10 genres', icon: 'palette', threshold: 10, type: 'genres' },
  ];

  useEffect(() => {
    if (!user) return;

    const fetchMilestones = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('user_milestones')
          .select('unlocked')
          .eq('user_id', user.uid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching milestones:', error);
        } else if (data) {
          setMilestones(data.unlocked || []);
        } else {
          setMilestones([]);
        }
      } catch (error) {
        console.error('Error fetching milestones:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchMilestones();

    const channel = supabase
      .channel('milestones-changes')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'user_milestones',
        filter: `user_id=eq.${user.uid}`
      }, () => {
        fetchMilestones();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [user]);

  useEffect(() => {
    if (!user || !categorizedLibrary?.all) return;

    const checkAndUnlockMilestones = async () => {
      const totalSongs = categorizedLibrary.all.length;
      const totalArtists = new Set(categorizedLibrary.all.map(track => track.artist)).size;
      const totalGenres = new Set(categorizedLibrary.all.map(track => track.genre)).size;
      const totalPlays = Object.values(playCounts).reduce((sum, count) => sum + count, 0);

      const newUnlocks = [];

      milestoneDefinitions.forEach(milestone => {
        if (milestones.includes(milestone.id)) return;

        let currentValue = 0;
        if (milestone.type === 'songs') {
          currentValue = totalPlays;
        } else if (milestone.type === 'artists') {
          currentValue = totalArtists;
        } else if (milestone.type === 'genres') {
          currentValue = totalGenres;
        }

        if (currentValue >= milestone.threshold) {
          newUnlocks.push(milestone);
        }
      });

      if (newUnlocks.length > 0) {
        const updatedMilestones = [...milestones, ...newUnlocks.map(m => m.id)];
        
        try {
          await supabase.from('user_milestones').upsert({
            user_id: user.uid,
            unlocked: updatedMilestones,
            updated_at: new Date().toISOString()
          }, { onConflict: 'user_id' });
        } catch (error) {
          console.error('Error updating milestones:', error);
        }
      }
    };

    checkAndUnlockMilestones();
  }, [categorizedLibrary, playCounts, milestones, user]);

  if (loading) {
    return (
      <div className="music-milestones">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading milestones...</p>
        </div>
      </div>
    );
  }

  const unlockedMilestones = milestoneDefinitions.filter(m => milestones.includes(m.id));
  const lockedMilestones = milestoneDefinitions.filter(m => !milestones.includes(m.id));

  return (
    <div className="music-milestones">
      <h3>
        <span className="material-symbols-outlined">military_tech</span>
        Music Milestones
      </h3>

      <div className="milestone-stats">
        <div className="stat">
          <span className="stat-number">{unlockedMilestones.length}</span>
          <span className="stat-label">Unlocked</span>
        </div>
        <div className="stat">
          <span className="stat-number">{milestoneDefinitions.length}</span>
          <span className="stat-label">Total</span>
        </div>
      </div>

      {unlockedMilestones.length > 0 && (
        <div className="milestone-section">
          <h4>
            <span className="material-symbols-outlined">check_circle</span>
            Unlocked Achievements
          </h4>
          <div className="milestone-grid">
            {unlockedMilestones.map((milestone) => (
              <div key={milestone.id} className="milestone-card unlocked">
                <div className="milestone-icon">
                  <span className="material-symbols-outlined">{milestone.icon}</span>
                </div>
                <div className="milestone-content">
                  <span className="milestone-name">{milestone.name}</span>
                  <span className="milestone-description">{milestone.description}</span>
                </div>
                <span className="milestone-badge">
                  <span className="material-symbols-outlined">verified</span>
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      {lockedMilestones.length > 0 && (
        <div className="milestone-section">
          <h4>
            <span className="material-symbols-outlined">lock</span>
            Locked Achievements
          </h4>
          <div className="milestone-grid">
            {lockedMilestones.slice(0, 6).map((milestone) => (
              <div key={milestone.id} className="milestone-card locked">
                <div className="milestone-icon">
                  <span className="material-symbols-outlined">{milestone.icon}</span>
                </div>
                <div className="milestone-content">
                  <span className="milestone-name">{milestone.name}</span>
                  <span className="milestone-description">{milestone.description}</span>
                </div>
                <span className="milestone-lock">
                  <span className="material-symbols-outlined">lock</span>
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      {milestones.length === 0 && (
        <div className="empty-state">
          <span className="material-symbols-outlined">flag</span>
          <p>Start listening to music to unlock your first milestone!</p>
        </div>
      )}
    </div>
  );
};

export default MusicMilestones;
