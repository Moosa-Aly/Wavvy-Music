import React, { Suspense, lazy } from 'react';
import Search from '../views/Search';
import Home from '../views/Home';
import FolderBrowser from '../views/FolderBrowser';

const Effects = lazy(() => import('../views/Effects'));
const Visualizer = lazy(() => import('../views/Visualizer'));
const Social = lazy(() => import('../views/Social'));
const Lyrics = lazy(() => import('../views/Lyrics'));
const Friends = lazy(() => import('../views/Friends'));
const ProfileSettings = lazy(() => import('../views/ProfileSettings'));
const Settings = lazy(() => import('../views/Settings'));
const CreatePlaylist = lazy(() => import('../views/CreatePlaylist'));
const LikedSongsView = lazy(() => import('../views/LikedSongsView'));
const PlaylistView = lazy(() => import('../views/PlaylistView'));

const ViewLoadingFallback = () => <div className="view-container" style={{ flex: 1, backgroundColor: 'var(--color-background)' }} />;

const MainContent = ({ activeView, setActiveView }) => {
  return (
    <main className="main-content" style={{ flex: 1, display: 'flex', flexDirection: 'column', backgroundColor: 'var(--color-background)', overflow: 'hidden', minWidth: 0 }}>
      <Suspense fallback={<ViewLoadingFallback />}>
        {activeView === 'search' && <Search />}
        {activeView === 'home' && <Home />}
        {activeView === 'folders' && <FolderBrowser />}
        {activeView === 'effects' && <Effects />}
        {activeView === 'visualizer' && <Visualizer />}
        {activeView === 'social' && <Social />}
        {activeView === 'lyrics' && <Lyrics />}
        {activeView === 'friends' && <Friends />}
        {activeView === 'profile-settings' && <ProfileSettings />}
        {activeView === 'settings' && (
          <Settings
            onOpenLibrary={() => setActiveView('folders')}
            onOpenProfile={() => setActiveView('profile-settings')}
          />
        )}
        {activeView === 'create-playlist' && (
          <CreatePlaylist
            onCancel={() => setActiveView('folders')}
            onCreated={(playlistId) => setActiveView(playlistId)}
          />
        )}
        {activeView === 'liked-songs' && <LikedSongsView onBack={() => setActiveView('home')} />}
        {(activeView.startsWith('playlist_') || activeView.startsWith('pl_')) && (
          <PlaylistView playlistId={activeView} onBack={() => setActiveView('home')} />
        )}
      </Suspense>
    </main>
  );
};

export default MainContent;
