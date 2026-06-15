import React, { useContext } from 'react';
import { Cloud, Music, ChevronRight } from 'lucide-react';
import { AuthContext } from '../store/AuthContext';
import './Welcome.css';

const Welcome = () => {
  const { loginWithGoogle, skipAuth } = useContext(AuthContext);

  return (
    <div className="welcome-container">
      <div className="welcome-content">
        <div className="welcome-brand">
          <img src="./wavvy_logo.svg" alt="Wavvy Logo" className="welcome-logo-img" />
          <h1 style={{ fontFamily: "'Outfit', sans-serif", fontWeight: 800, letterSpacing: '-0.03em' }}>Wavvy</h1>
        </div>

        <div className="welcome-messaging">
          <h2>Your music, everywhere.</h2>
          <p>Connect your Google account to automatically sync your local library to Google Drive. Listen across all your devices.</p>
        </div>

        <div className="welcome-actions">
          <button className="auth-btn google-btn" onClick={loginWithGoogle}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '16px', width: '240px', justifyContent: 'flex-start' }}>
              <Cloud size={20} />
              <span>Connect with Google Drive</span>
            </div>
          </button>
          
          <button className="auth-btn skip-btn" onClick={skipAuth}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '16px', width: '240px', justifyContent: 'flex-start' }}>
              <Music size={20} />
              <span>Skip for now</span>
            </div>
            <ChevronRight size={16} className="skip-arrow" />
          </button>
        </div>
      </div>
      
      <div className="welcome-visuals">
        {/* Abstract decorative elements */}
        <div className="orb orb-1"></div>
        <div className="orb orb-2"></div>
        <div className="orb orb-3"></div>
      </div>
    </div>
  );
};

export default Welcome;
