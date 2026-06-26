import React, { useState, useContext, useEffect } from 'react';
import { ChevronRight, Check } from 'lucide-react';
import { AuthContext } from '../store/AuthContext';
import './ProfileSetup.css';

const ProfileSetup = ({ onComplete }) => {
  const { user, updateUserProfile } = useContext(AuthContext);
  const [handle, setHandle] = useState('');
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    // If user already has a handle (from cache or DB), skip this screen
    if (user?.handle) {
      onComplete();
      return;
    }
    // Auto-generate a handle suggestion based on email
    if (user?.email) {
      setHandle(user.email.split('@')[0].toLowerCase() + Math.floor(Math.random() * 1000));
    }
  }, [user, onComplete]);

  const handleSave = async () => {
    if (!handle.trim()) return;
    setSaving(true);
    
    try {
      // Single call updates Firebase Auth + localStorage + Supabase
      await updateUserProfile({
        handle: handle.trim().toLowerCase(),
      });
      onComplete();
    } catch (err) {
      console.error("Error saving profile:", err);
      setSaving(false);
    }
  };

  if (loading) {
    return (
      <div className="profile-setup-container">
        <div className="logo-circle-large" style={{ animation: 'pulse 1.5s infinite alternate' }}></div>
      </div>
    );
  }

  return (
    <div className="profile-setup-container">
      <div className="profile-setup-card">
        <h1>Welcome to Wavvy</h1>
        <p>Let's set up your profile.</p>

        <div className="profile-preview">
          <img src={user?.photoURL} alt="Avatar" className="profile-avatar" referrerPolicy="no-referrer" />
          <div className="profile-details">
            <span className="profile-name">{user?.displayName}</span>
            <span className="profile-email">{user?.email}</span>
          </div>
        </div>

        <div className="input-group">
          <label>Choose your Wavvy Handle</label>
          <div className="handle-input-wrapper">
            <span className="handle-prefix">@</span>
            <input 
              type="text" 
              value={handle} 
              onChange={(e) => setHandle(e.target.value.replace(/[^a-zA-Z0-9_]/g, ''))}
              placeholder="username"
              maxLength={20}
            />
          </div>
          <small>This is how others will see you in Live Rooms.</small>
        </div>

        <button 
          className="save-profile-btn" 
          onClick={handleSave} 
          disabled={saving || !handle.trim()}
        >
          {saving ? 'Saving...' : (
            <>
              <span>Get Started</span>
              <ChevronRight size={18} />
            </>
          )}
        </button>
      </div>
    </div>
  );
};

export default ProfileSetup;
