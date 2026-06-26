import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { supabase } from '../utils/supabase';
import './ListeningGoals.css';

const ListeningGoals = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const { playCounts } = useAudio();
  const [goals, setGoals] = useState([]);
  const [newGoal, setNewGoal] = useState({ target: 50, period: 'month' });
  const [loading, setLoading] = useState(true);
  const [friendGoals, setFriendGoals] = useState([]);

  useEffect(() => {
    if (!user) return;

    const fetchGoals = async () => {
      setLoading(true);
      try {
        const { data, error } = await supabase
          .from('listening_goals')
          .select('*')
          .eq('user_id', user.uid)
          .order('created_at', { ascending: true });
          
        if (error) {
          console.error('Error fetching goals:', error);
        } else if (data) {
          setGoals(data);
        }
      } catch (error) {
        console.error('Error fetching goals:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchGoals();

    const channel = supabase
      .channel('listening-goals-changes')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'listening_goals',
        filter: `user_id=eq.${user.uid}`
      }, () => {
        fetchGoals();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [user]);

  useEffect(() => {
    if (!friend) return;

    const fetchFriendGoals = async () => {
      try {
        const { data, error } = await supabase
          .from('listening_goals')
          .select('*')
          .eq('user_id', friend.friendUid)
          .order('created_at', { ascending: true });
          
        if (error) {
          console.error('Error fetching friend goals:', error);
        } else if (data) {
          setFriendGoals(data);
        }
      } catch (error) {
        console.error('Error fetching friend goals:', error);
      }
    };

    fetchFriendGoals();

    const channel = supabase
      .channel('friend-listening-goals')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'listening_goals',
        filter: `user_id=eq.${friend.friendUid}`
      }, () => {
        fetchFriendGoals();
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [friend]);

  const addGoal = async (e) => {
    e.preventDefault();
    if (!user) return;

    try {
      const { error } = await supabase.from('listening_goals').insert({
        user_id: user.uid,
        target: parseInt(newGoal.target),
        period: newGoal.period,
        current: 0,
        completed: false,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString()
      });

      if (error) {
        console.error('Error adding goal:', error);
      } else {
        setNewGoal({ target: 50, period: 'month' });
      }
    } catch (error) {
      console.error('Error adding goal:', error);
    }
  };

  const deleteGoal = async (goalId) => {
    if (!user) return;

    try {
      const { error } = await supabase
        .from('listening_goals')
        .delete()
        .eq('id', goalId);
        
      if (error) {
        console.error('Error deleting goal:', error);
      }
    } catch (error) {
      console.error('Error deleting goal:', error);
    }
  };

  const calculateProgress = (goal) => {
    // Calculate progress based on play counts
    const totalPlays = Object.values(playCounts).reduce((sum, count) => sum + count, 0);
    const progress = Math.min((totalPlays / goal.target) * 100, 100);
    return Math.round(progress);
  };

  if (loading) {
    return (
      <div className="listening-goals">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading goals...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="listening-goals">
      <h3>
        <span className="material-symbols-outlined">flag</span>
        Listening Goals
      </h3>

      <form className="add-goal-form" onSubmit={addGoal}>
        <input
          type="number"
          value={newGoal.target}
          onChange={(e) => setNewGoal({ ...newGoal, target: e.target.value })}
          placeholder="Target songs"
          min="1"
          max="1000"
        />
        <select
          value={newGoal.period}
          onChange={(e) => setNewGoal({ ...newGoal, period: e.target.value })}
        >
          <option value="day">Daily</option>
          <option value="week">Weekly</option>
          <option value="month">Monthly</option>
        </select>
        <button type="submit" className="add-btn">
          <span className="material-symbols-outlined">add</span>
          Set Goal
        </button>
      </form>

      {goals.length === 0 ? (
        <div className="empty-state">
          <span className="material-symbols-outlined">track_changes</span>
          <p>No listening goals set. Create a goal to track your progress!</p>
        </div>
      ) : (
        <div className="goals-list">
          {goals.map((goal) => {
            const progress = calculateProgress(goal);
            const isCompleted = progress >= 100;

            return (
              <div key={goal.id} className={`goal-card ${isCompleted ? 'completed' : ''}`}>
                <div className="goal-header">
                  <div className="goal-info">
                    <span className="goal-target">{goal.target} songs</span>
                    <span className="goal-period">/ {goal.period}</span>
                  </div>
                  <button
                    className="delete-btn"
                    onClick={() => deleteGoal(goal.id)}
                    title="Delete goal"
                  >
                    <span className="material-symbols-outlined">delete</span>
                  </button>
                </div>

                <div className="goal-progress">
                  <div className="progress-bar">
                    <div
                      className="progress-fill"
                      style={{ width: `${progress}%` }}
                    />
                  </div>
                  <span className="progress-text">{progress}%</span>
                </div>

                {friendGoals.length > 0 && (
                  <div className="goal-competition">
                    <span className="competition-label">
                      <span className="material-symbols-outlined">groups</span>
                      Friend Progress
                    </span>
                    {friendGoals.slice(0, 2).map((fGoal, index) => {
                      const fProgress = Math.min(((fGoal.current || 0) / fGoal.target) * 100, 100);
                      return (
                        <div key={index} className="friend-progress">
                          <span className="friend-name">Friend {index + 1}</span>
                          <div className="mini-progress">
                            <div
                              className="mini-progress-fill"
                              style={{ width: `${fProgress}%` }}
                            />
                          </div>
                          <span className="friend-progress-text">{Math.round(fProgress)}%</span>
                        </div>
                      );
                    })}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};

export default ListeningGoals;
