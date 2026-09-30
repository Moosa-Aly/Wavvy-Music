import React, { useState, useContext, useEffect } from 'react';
import Sidebar from './components/Sidebar';
import MediaBar from './components/MediaBar';
import MainContent from './components/MainContent';
import QueuePanel from './components/QueuePanel';
import NotificationToast from './components/NotificationToast';
import SignInModal from './components/SignInModal';
import Welcome from './views/Welcome';
import ProfileSetup from './views/ProfileSetup';
import { AppSettingsProvider } from './store/AppSettingsContext';
import { AudioProvider, AudioContext } from './store/AudioContext';
import { AuthProvider, AuthContext } from './store/AuthContext';
import { PlaylistProvider } from './store/PlaylistContext';
import { FriendsProvider } from './store/FriendsContext';
import CustomTitlebar from './components/CustomTitlebar';
import MiniPlayerView from './components/MiniPlayerView';
import AppScaleStage from './components/AppScaleStage';
import './App.css';

const AppShell = ({ children }) => (
  <AppScaleStage>
    <div className="app-container app-container--electron">{children}</div>
  </AppScaleStage>
);

const AppContent = () => {
  const [activeView, setActiveView] = useState('search');
  const [profileCompleted, setProfileCompleted] = useState(() => localStorage.getItem('wavvy_profile_completed') === 'true');
  const [isMiniPlayer, setIsMiniPlayer] = useState(false);
  const { hasSkippedAuth, loading: authLoading, user } = useContext(AuthContext);
  const { setIsQueueOpen } = useContext(AudioContext);
  const [minSplashTimerDone, setMinSplashTimerDone] = useState(false);
  const [fontsReady, setFontsReady] = useState(false);

  // Controls whether the splash overlay is visible (opacity)
  const [splashVisible, setSplashVisible] = useState(true);
  // Controls whether the splash DOM node exists at all
  const [splashMounted, setSplashMounted] = useState(true);

  useEffect(() => {
    document.fonts.ready.then(() => {
      setFontsReady(true);
    });
  }, []);

  useEffect(() => {
    // Luxury splash timing: enough to appreciate brand identity without unnecessary delays
    const hasCachedProfile = Boolean(localStorage.getItem('wavvy_user_profile_cache'));
    const splashDuration = hasCachedProfile ? 500 : 800;
    const timer = setTimeout(() => {
      setMinSplashTimerDone(true);
    }, splashDuration);
    return () => clearTimeout(timer);
  }, []);

  // When all loading conditions are met, fade out the splash overlay
  const dataReady = !authLoading && minSplashTimerDone && fontsReady;

  useEffect(() => {
    if (dataReady && splashVisible) {
      requestAnimationFrame(() => {
        setSplashVisible(false);
      });
    }
  }, [dataReady, splashVisible]);

  // After splash finishes fading, unmount it from the DOM
  const handleSplashTransitionEnd = () => {
    if (!splashVisible) {
      setSplashMounted(false);
    }
  };

  const handleSetActiveView = (view) => {
    setActiveView(view);
    setIsQueueOpen(false);
  };

  useEffect(() => {
    const handleNav = (e) => {
      if (e.detail && e.detail.view) {
        handleSetActiveView(e.detail.view);
      }
    };
    const handleMiniToggle = (e) => {
      if (e.detail && e.detail.isMini !== undefined) {
        setIsMiniPlayer(e.detail.isMini);
      }
    };
    window.addEventListener('navigate', handleNav);
    window.addEventListener('mini-player-toggle', handleMiniToggle);
    return () => {
      window.removeEventListener('navigate', handleNav);
      window.removeEventListener('mini-player-toggle', handleMiniToggle);
    };
  }, []);

  // Reset profile state when logged out
  useEffect(() => {
    if (!hasSkippedAuth) {
      setActiveView('search');
      setProfileCompleted(false);
      localStorage.removeItem('wavvy_profile_completed');
    }
  }, [hasSkippedAuth]);

  // Determine the main content to render (always rendered, even under splash)
  let mainUI;

  if (!dataReady) {
    // Data is still loading — render an empty shell under the splash overlay
    mainUI = (
      <AppShell>
        <CustomTitlebar />
        <div style={{ flex: 1 }} />
      </AppShell>
    );
  } else if (!hasSkippedAuth) {
    mainUI = (
      <AppShell>
        <div className="app-screen-fade" key="screen-welcome">
          <CustomTitlebar />
          <Welcome />
        </div>
      </AppShell>
    );
  } else if (user && !user.handle && !profileCompleted) {
    mainUI = (
      <AppShell>
        <div className="app-screen-fade" key="screen-profile-setup">
          <CustomTitlebar />
          <ProfileSetup onComplete={() => {
            setProfileCompleted(true);
            localStorage.setItem('wavvy_profile_completed', 'true');
          }} />
        </div>
      </AppShell>
    );
  } else if (isMiniPlayer) {
    mainUI = <MiniPlayerView />;
  } else {
    mainUI = (
      <AppShell>
        <div className="app-screen-fade" key="screen-main-app">
          <CustomTitlebar />
          <div className="app-main">
            <Sidebar activeView={activeView} setActiveView={handleSetActiveView} />
            <MainContent activeView={activeView} setActiveView={handleSetActiveView} />
            <QueuePanel />
          </div>
          <MediaBar />
        </div>
      </AppShell>
    );
  }

  return (
    <div className="app-reveal-root" style={{ width: '100%', height: '100%', position: 'relative' }}>
      {/* Main app content — rendered under the splash overlay so it's ready when splash fades */}
      {mainUI}

      {/* Splash overlay — sits on top, fades out smoothly */}
      {splashMounted && (
        <div
          className={`splash-overlay ${splashVisible ? 'splash-overlay--visible' : 'splash-overlay--hidden'}`}
          onTransitionEnd={handleSplashTransitionEnd}
        >
          <div className="loading-screen" style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', height: '100%' }}>
            <img src="./wavvy_logo.svg" alt="Wavvy" style={{ width: '120px', height: '120px', animation: 'pulse 1.5s infinite alternate' }} />
            <h2 style={{ fontFamily: "'Outfit', sans-serif", fontWeight: 800, fontSize: '36px', marginTop: '24px', letterSpacing: '-0.03em', background: 'linear-gradient(135deg, #FF5F1F, #FF9A5C)', WebkitBackgroundClip: 'text', WebkitTextFillColor: 'transparent' }}>Wavvy</h2>
          </div>
        </div>
      )}
    </div>
  );
};

function App() {
  useEffect(() => {
    // Wait for all locally bundled fonts to be parsed and loaded
    document.fonts.ready.then(() => {
      // Small delay to ensure the browser has painted the frame
      requestAnimationFrame(() => {
        document.getElementById('root').classList.add('ready');
      });
    });
  }, []);

  return (
    <AuthProvider>
      <AppSettingsProvider>
        <AudioProvider>
          <PlaylistProvider>
            <FriendsProvider>
              <AppContent />
              <NotificationToast />
              <SignInModal />
            </FriendsProvider>
          </PlaylistProvider>
        </AudioProvider>
      </AppSettingsProvider>
    </AuthProvider>
  );
}

export default App;
