import React, { useContext, useEffect, useState } from 'react';
import { X, ExternalLink, Globe, Loader2 } from 'lucide-react';
import { AuthContext } from '../store/AuthContext';
import './SignInModal.css';

const SignInModal = () => {
  const {
    isSignInModalOpen,
    closeSignInModal,
    loginWithGoogle,
    cancelLogin,
    loginInProgress,
    skipAuth,
    user,
  } = useContext(AuthContext);

  const [hasLaunchedBrowser, setHasLaunchedBrowser] = useState(false);

  // Close modal when user successfully logs in
  useEffect(() => {
    if (user && isSignInModalOpen) {
      closeSignInModal();
      setHasLaunchedBrowser(false);
    }
  }, [user, isSignInModalOpen, closeSignInModal]);

  // Reset state when modal is closed
  useEffect(() => {
    if (!isSignInModalOpen) {
      setHasLaunchedBrowser(false);
    }
  }, [isSignInModalOpen]);

  if (!isSignInModalOpen) return null;

  const handleSignIn = async () => {
    setHasLaunchedBrowser(true);
    try {
      await loginWithGoogle();
    } catch {
      // Handled inside loginWithGoogle
    }
  };

  const handleClose = async () => {
    setHasLaunchedBrowser(false);
    if (cancelLogin) {
      await cancelLogin();
    }
    closeSignInModal();
  };

  const handleCancelWaiting = async () => {
    setHasLaunchedBrowser(false);
    if (cancelLogin) {
      await cancelLogin();
    }
  };

  const handleReopenBrowser = async () => {
    if (window.wavvyElectron?.reopenBrowser) {
      const res = await window.wavvyElectron.reopenBrowser();
      if (res?.success) return;
    }
    if (cancelLogin) {
      await cancelLogin();
    }
    handleSignIn();
  };

  const handleContinueAsGuest = async () => {
    if (cancelLogin) {
      await cancelLogin();
    }
    closeSignInModal();
    skipAuth();
  };

  return (
    <div className="signin-modal-overlay">
      <div className="signin-modal-card" onClick={(e) => e.stopPropagation()}>
        {/* Close Button - ONLY clicking this closes the modal */}
        <button
          className="signin-modal-close"
          onClick={handleClose}
          aria-label="Close"
        >
          <X size={18} />
        </button>

        {/* Brand Logo with Glow */}
        <div className="signin-modal-logo-wrapper">
          <div className="signin-modal-logo-glow"></div>
          <svg
            className="signin-modal-logo"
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

        {/* Title & Description */}
        <h2 className="signin-modal-title">Welcome to Wavvy</h2>
        <p className="signin-modal-subtitle">
          Connect your Google account to sync your music library across all devices.
        </p>

        {/* Main Content: Launch vs Waiting State */}
        {!hasLaunchedBrowser ? (
          <button
            className="signin-browser-btn"
            onClick={handleSignIn}
            disabled={loginInProgress}
          >
            <Globe size={18} strokeWidth={2.4} />
            <span>Sign in with browser</span>
            <ExternalLink size={15} style={{ opacity: 0.6, marginLeft: '2px' }} />
          </button>
        ) : (
          <div className="signin-waiting-state">
            <div className="signin-radar-wrapper">
              <div className="signin-radar-ring"></div>
              <div className="signin-radar-ring-2"></div>
              <div className="signin-radar-center">
                <Loader2 size={24} className="animate-spin" />
              </div>
            </div>

            <div className="signin-waiting-heading">Waiting for authorization...</div>
            <div className="signin-waiting-text">
              Complete the sign-in prompt in your default browser tab.
            </div>

            <div className="signin-waiting-actions">
              <button className="signin-retry-btn" onClick={handleReopenBrowser}>
                Re-open browser
              </button>
              <button className="signin-cancel-btn" onClick={handleCancelWaiting}>
                Cancel
              </button>
            </div>
          </div>
        )}

        {/* Footer: Continue as Guest */}
        <div className="signin-modal-footer">
          <button
            className="signin-skip-link"
            onClick={handleContinueAsGuest}
          >
            Continue as Guest
          </button>
        </div>
      </div>
    </div>
  );
};

export default SignInModal;
