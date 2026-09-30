import React, { useState, useContext, useEffect } from 'react';
import { ChevronRight, Check, Loader2 } from 'lucide-react';
import { AuthContext } from '../store/AuthContext';
import './ProfileSetup.css';

const ProfileSetup = ({ onComplete }) => {
  const { user, updateUserProfile } = useContext(AuthContext);
  const [handle, setHandle] = useState('');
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

  return (
    <div className="profile-setup-container">
      <div className="profile-setup-card">
        {/* Brand Logo with Glow (Matches SignInModal) */}
        <div className="profile-setup-logo-wrapper">
          <div className="profile-setup-logo-glow"></div>
          <svg
            className="profile-setup-logo"
            viewBox="100 152 320 248"
            fill="none"
            xmlns="http://www.w3.org/2000/svg"
          >
            <path
              d="M140 320C140 320 165 240 200 240C235 240 260 320 260 320C260 320 285 192 320 192C355 192 380 320 380 320"
              stroke="#FF5F1F"
              strokeWidth="40"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <path
              d="M140 360C140 360 165 280 200 280C235 280 260 360 260 360C260 360 285 232 320 232C355 232 380 360 380 360"
              stroke="#FF5F1F"
              strokeWidth="24"
              strokeOpacity="0.4"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
        </div>

        <h1 className="profile-setup-title">Welcome to Wavvy</h1>
        <p className="profile-setup-subtitle">Let's set up your profile.</p>

        {/* User Account Info Chip */}
        <div className="profile-preview">
          {user?.photoURL ? (
            <img 
              src={user.photoURL} 
              alt="Avatar" 
              className="profile-avatar" 
              referrerPolicy="no-referrer" 
            />
          ) : (
            <div className="profile-avatar-fallback">
              {(user?.displayName || user?.email || 'W')[0].toUpperCase()}
            </div>
          )}
          <div className="profile-details">
            <span className="profile-name">{user?.displayName || 'Music Enthusiast'}</span>
            <span className="profile-email">{user?.email || ''}</span>
          </div>
          <div className="profile-connected-pill">
            <Check size={12} strokeWidth={2.5} />
            <span>Connected</span>
          </div>
        </div>

        {/* Handle Customization Group */}
        <div className="input-group">
          <label className="input-label">Choose your Wavvy Handle</label>
          <div className="handle-input-wrapper">
            <span className="handle-prefix">@</span>
            <input 
              type="text" 
              value={handle} 
              onChange={(e) => setHandle(e.target.value.replace(/[^a-zA-Z0-9_]/g, ''))}
              placeholder="username"
              maxLength={20}
              autoFocus
              spellCheck={false}
            />
          </div>
          <small className="input-hint">This is how others will see you in Live Rooms.</small>
        </div>

        {/* Primary Get Started Button (TradingView Luxury Style) */}
        <button 
          className="save-profile-btn" 
          onClick={handleSave} 
          disabled={saving || !handle.trim()}
        >
          {saving ? (
            <>
              <Loader2 size={18} className="profile-spin-loader" />
              <span>Saving...</span>
            </>
          ) : (
            <>
              <span>Get Started</span>
              <ChevronRight size={18} strokeWidth={2.4} />
            </>
          )}
        </button>
      </div>
    </div>
  );
};

export default ProfileSetup;
