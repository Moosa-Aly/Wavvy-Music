import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './MusicMoodJournal.css';

const MusicMoodJournal = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const { currentTrack } = useAudio();
  const [entries, setEntries] = useState([]);
  const [newEntry, setNewEntry] = useState({ mood: '', note: '' });
  const [shareEnabled, setShareEnabled] = useState(false);
  const [loading, setLoading] = useState(true);

  const moods = [
    { emoji: '😊', label: 'Happy', color: '#fbbf24' },
    { emoji: '😢', label: 'Sad', color: '#3b82f6' },
    { emoji: '😴', label: 'Relaxed', color: '#8b5cf6' },
    { emoji: '⚡', label: 'Energetic', color: '#ef4444' },
    { emoji: '🎵', label: 'Inspired', color: '#ec4899' },
    { emoji: '😌', label: 'Calm', color: '#10b981' },
    { emoji: '🤔', label: 'Thoughtful', color: '#6366f1' },
    { emoji: '😤', label: 'Angry', color: '#f97316' },
  ];

  useEffect(() => {
    if (!user) return;

    const fetchJournal = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('mood_journal')
          .select('*')
          .eq('user_id', user.uid)
          .maybeSingle();

        if (error) {
          console.error('Error fetching mood journal:', error);
        } else if (data) {
          setEntries(data.entries || []);
          setShareEnabled(data.share_enabled || false);
        } else {
          setEntries([]);
          setShareEnabled(false);
        }
      } catch (error) {
        console.error('Error fetching mood journal:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchJournal();

    const channel = supabase
      .channel('mood-journal-changes')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'mood_journal',
        filter: `user_id=eq.${user.uid}`
      }, () => {
        fetchJournal();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [user]);

  const addEntry = async (e) => {
    e.preventDefault();
    if (!user || !newEntry.mood) return;

    try {
      const entry = {
        id: Date.now().toString(),
        mood: newEntry.mood,
        note: newEntry.note.trim(),
        track: currentTrack ? {
          title: currentTrack.title,
          artist: currentTrack.artist
        } : null,
        created_at: new Date().toISOString()
      };

      const updatedEntries = [entry, ...entries];
      
      const { error } = await supabase.from('mood_journal').upsert({
        user_id: user.uid,
        entries: updatedEntries,
        share_enabled: shareEnabled,
        updated_at: new Date().toISOString()
      }, { onConflict: 'user_id' });

      if (error) {
        console.error('Error adding mood entry:', error);
      } else {
        setNewEntry({ mood: '', note: '' });
      }
    } catch (error) {
      console.error('Error adding mood entry:', error);
    }
  };

  const deleteEntry = async (entryId) => {
    if (!user) return;

    try {
      const updatedEntries = entries.filter(entry => entry.id !== entryId);
      
      const { error } = await supabase.from('mood_journal').upsert({
        user_id: user.uid,
        entries: updatedEntries,
        share_enabled: shareEnabled,
        updated_at: new Date().toISOString()
      }, { onConflict: 'user_id' });

      if (error) {
        console.error('Error deleting mood entry:', error);
      }
    } catch (error) {
      console.error('Error deleting mood entry:', error);
    }
  };

  const toggleSharing = async () => {
    if (!user) return;

    try {
      const newShareEnabled = !shareEnabled;
      setShareEnabled(newShareEnabled);

      const { error } = await supabase.from('mood_journal').upsert({
        user_id: user.uid,
        entries,
        share_enabled: newShareEnabled,
        updated_at: new Date().toISOString()
      }, { onConflict: 'user_id' });

      if (error) {
        console.error('Error toggling sharing:', error);
        setShareEnabled(!newShareEnabled);
      }
    } catch (error) {
      console.error('Error toggling sharing:', error);
      setShareEnabled(!shareEnabled);
    }
  };

  const getMoodEmoji = (moodLabel) => {
    const mood = moods.find(m => m.label === moodLabel);
    return mood ? mood.emoji : '😊';
  };

  const getMoodColor = (moodLabel) => {
    const mood = moods.find(m => m.label === moodLabel);
    return mood ? mood.color : '#fbbf24';
  };

  const formatTime = (timestamp) => {
    if (!timestamp) return '';
    const date = new Date(timestamp);
    return date.toLocaleDateString() + ' ' + date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
  };

  if (loading) {
    return (
      <div className="music-mood-journal">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading mood journal...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="music-mood-journal">
      <h3>
        <span className="material-symbols-outlined">auto_stories</span>
        Music Mood Journal
      </h3>

      <form className="add-entry-form" onSubmit={addEntry}>
        <div className="mood-selector">
          {moods.map((mood) => (
            <button
              key={mood.label}
              type="button"
              className={`mood-button ${newEntry.mood === mood.label ? 'selected' : ''}`}
              onClick={() => setNewEntry({ ...newEntry, mood: mood.label })}
              title={mood.label}
            >
              <span className="mood-emoji">{mood.emoji}</span>
            </button>
          ))}
        </div>
        <input
          type="text"
          value={newEntry.note}
          onChange={(e) => setNewEntry({ ...newEntry, note: e.target.value })}
          placeholder="How are you feeling? (optional)"
          maxLength={200}
        />
        <button type="submit" className="add-btn" disabled={!newEntry.mood}>
          <span className="material-symbols-outlined">add</span>
          Log Mood
        </button>
      </form>

      <div className="sharing-toggle">
        <span className="toggle-label">Share with friends</span>
        <button
          className={`toggle-button ${shareEnabled ? 'enabled' : 'disabled'}`}
          onClick={toggleSharing}
        >
          <div className="toggle-slider" />
        </button>
      </div>

      {entries.length === 0 ? (
        <div className="empty-state">
          <span className="material-symbols-outlined">menu_book</span>
          <p>Start logging your mood with music to track patterns over time!</p>
        </div>
      ) : (
        <div className="journal-entries">
          {entries.map((entry) => (
            <div key={entry.id} className="journal-entry">
              <div className="entry-header">
                <div className="entry-mood" style={{ color: getMoodColor(entry.mood) }}>
                  <span className="mood-emoji">{getMoodEmoji(entry.mood)}</span>
                  <span className="mood-label">{entry.mood}</span>
                </div>
                <div className="entry-actions">
                  <button
                    className="delete-btn"
                    onClick={() => deleteEntry(entry.id)}
                    title="Delete entry"
                  >
                    <span className="material-symbols-outlined">delete</span>
                  </button>
                </div>
              </div>
              {entry.note && (
                <p className="entry-note">{entry.note}</p>
              )}
              {entry.track && (
                <div className="entry-track">
                  <span className="material-symbols-outlined">music_note</span>
                  <span>{entry.track.title} - {entry.track.artist}</span>
                </div>
              )}
              <span className="entry-time">
                <span className="material-symbols-outlined">schedule</span>
                {formatTime(entry.created_at || entry.createdAt)}
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

export default MusicMoodJournal;
