import Home from '../views/Home';
import FolderBrowser from '../views/FolderBrowser';
import Effects from '../views/Effects';
import Search from '../views/Search';
import Visualizer from '../views/Visualizer';
import Social from '../views/Social';
import Lyrics from '../views/Lyrics';
import PlaylistView from '../views/PlaylistView';
import ProfileSettings from '../views/ProfileSettings';
import CreatePlaylist from '../views/CreatePlaylist';
import LikedSongsView from '../views/LikedSongsView';
import Settings from '../views/Settings';
import Friends from '../views/Friends';

const MainContent = ({ activeView, setActiveView }) => {
  return (
    <main className="main-content" style={{ flex: 1, display: 'flex', flexDirection: 'column', backgroundColor: 'var(--color-background)', overflow: 'hidden', minWidth: 0 }}>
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
    </main>
  );
};

export default MainContent;
