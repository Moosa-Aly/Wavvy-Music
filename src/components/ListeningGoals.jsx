import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { useAudio } from '../store/AudioContext';
import { doc, getDoc, setDoc, updateDoc, onSnapshot, serverTimestamp } from 'firebase/firestore';
import { db } from '../utils/firebase';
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
        const goalsDoc = await getDoc(doc(db, 'users', user.uid, 'goals', 'listening'));
        if (goalsDoc.exists()) {
          setGoals(goalsDoc.data().goals || []);
        } else {
          setGoals([]);
        }
      } catch (error) {
        console.error('Error fetching goals:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchGoals();

    const unsubscribe = onSnapshot(doc(db, 'users', user.uid, 'goals', 'listening'), (doc) => {
      if (doc.exists()) {
        setGoals(doc.data().goals || []);
      } else {
        setGoals([]);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, [user]);

  useEffect(() => {
    if (!friend) return;

    const fetchFriendGoals = async () => {
      try {
        const goalsDoc = await getDoc(doc(db, 'users', friend.friendUid, 'goals', 'listening'));
        if (goalsDoc.exists()) {
          setFriendGoals(goalsDoc.data().goals || []);
        } else {
          setFriendGoals([]);
        }
      } catch (error) {
        console.error('Error fetching friend goals:', error);
      }
    };

    fetchFriendGoals();

    const unsubscribe = onSnapshot(doc(db, 'users', friend.friendUid, 'goals', 'listening'), (doc) => {
      if (doc.exists()) {
        setFriendGoals(doc.data().goals || []);
      } else {
        setFriendGoals([]);
      }
    });

    return () => unsubscribe();
  }, [friend]);

  const addGoal = async (e) => {
    e.preventDefault();
    if (!user) return;

    try {
      const goal = {
        id: Date.now().toString(),
        target: parseInt(newGoal.target),
        period: newGoal.period,
        current: 0,
        createdAt: serverTimestamp(),
        completed: false
      };

      await setDoc(doc(db, 'users', user.uid, 'goals', 'listening'), {
        goals: [...goals, goal],
        updatedAt: serverTimestamp()
      }, { merge: true });

      setNewGoal({ target: 50, period: 'month' });
    } catch (error) {
      console.error('Error adding goal:', error);
    }
  };

  const deleteGoal = async (goalId) => {
    if (!user) return;

    try {
      const updatedGoals = goals.filter(goal => goal.id !== goalId);
      await setDoc(doc(db, 'users', user.uid, 'goals', 'listening'), {
        goals: updatedGoals,
        updatedAt: serverTimestamp()
      }, { merge: true });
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
                      const fProgress = Math.min((fGoal.current / fGoal.target) * 100, 100);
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
