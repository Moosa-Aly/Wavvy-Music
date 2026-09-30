import { createContext, useState, useEffect, useCallback } from 'react';
import { get, set } from 'idb-keyval';

export const PlaylistContext = createContext();

const PLAYLISTS_KEY = 'wavvy_playlists';

const sanitizeCoverArt = (url) => (typeof url === 'string' && !url.startsWith('blob:') ? url : null);

export const PlaylistProvider = ({ children }) => {
  const [playlists, setPlaylists] = useState([]);
  const [loaded, setLoaded] = useState(false);

  // Load from IndexedDB on mount (cleansing any stale ephemeral blob URLs from older sessions)
  useEffect(() => {
    const load = async () => {
      try {
        const saved = await get(PLAYLISTS_KEY);
        if (saved && Array.isArray(saved)) {
          const cleaned = saved.map(p => ({
            ...p,
            coverArt: sanitizeCoverArt(p.coverArt),
            tracks: Array.isArray(p.tracks)
              ? p.tracks.map(t => ({
                  ...t,
                  coverArt: sanitizeCoverArt(t.coverArt)
                }))
              : []
          }));
          setPlaylists(cleaned);
        }
      } catch (err) {
        console.warn('Failed to load playlists from IndexedDB:', err);
      }
      setLoaded(true);
    };
    load();
  }, []);

  // Persist to IndexedDB whenever playlists change
  useEffect(() => {
    if (loaded) {
      set(PLAYLISTS_KEY, playlists).catch(err =>
        console.warn('Failed to save playlists:', err)
      );
    }
  }, [playlists, loaded]);

  const createPlaylist = useCallback((name, options = {}) => {
    const tracks = Array.isArray(options.tracks)
      ? options.tracks.map(track => ({
          id: `t_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`,
          title: track.title || track.name?.replace(/\.[^/.]+$/, '') || 'Unknown',
          artist: track.artist || 'Unknown Artist',
          genre: track.genre || 'Unknown',
          album: track.album || '',
          year: track.year || '',
          originalName: track.originalName || track.file?.name || track.name || '',
          coverArt: sanitizeCoverArt(track.coverArt),
          musicBrainzId: track.musicBrainzId || '',
          metadataConfidence: track.metadataConfidence || 0,
          addedAt: Date.now()
        }))
      : [];

    const newPlaylist = {
      id: `pl_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`,
      name,
      description: options.description || '',
      coverArt: sanitizeCoverArt(options.coverArt),
      tracks,
      createdAt: Date.now(),
      updatedAt: Date.now()
    };
    setPlaylists(prev => [...prev, newPlaylist]);
    return newPlaylist.id;
  }, []);

  const deletePlaylist = useCallback((playlistId) => {
    setPlaylists(prev => prev.filter(p => p.id !== playlistId));
  }, []);

  const renamePlaylist = useCallback((playlistId, newName) => {
    setPlaylists(prev =>
      prev.map(p => (p.id === playlistId ? { ...p, name: newName } : p))
    );
  }, []);

  const addTrackToPlaylist = useCallback((playlistId, track) => {
    // We store serialisable track metadata (no File objects or ephemeral blob URLs)
    const trackData = {
      id: `t_${Date.now()}_${Math.random().toString(36).slice(2, 7)}`,
      title: track.title || track.name?.replace(/\.[^/.]+$/, '') || 'Unknown',
      artist: track.artist || 'Unknown Artist',
      genre: track.genre || 'Unknown',
      album: track.album || '',
      year: track.year || '',
      originalName: track.originalName || track.name || '',
      coverArt: sanitizeCoverArt(track.coverArt),
      musicBrainzId: track.musicBrainzId || '',
      metadataConfidence: track.metadataConfidence || 0,
      addedAt: Date.now()
    };

    setPlaylists(prev =>
      prev.map(p => {
        if (p.id !== playlistId) return p;
        // Avoid duplicates by originalName
        if (p.tracks.some(t => t.originalName === trackData.originalName)) return p;
        return { ...p, tracks: [...p.tracks, trackData], updatedAt: Date.now() };
      })
    );
  }, []);

  const removeTrackFromPlaylist = useCallback((playlistId, trackId) => {
    setPlaylists(prev =>
      prev.map(p => {
        if (p.id !== playlistId) return p;
        return { ...p, tracks: p.tracks.filter(t => t.id !== trackId) };
      })
    );
  }, []);

  const reorderPlaylistTracks = useCallback((playlistId, oldIndex, newIndex) => {
    setPlaylists(prev =>
      prev.map(p => {
        if (p.id !== playlistId) return p;
        const newTracks = [...p.tracks];
        const [moved] = newTracks.splice(oldIndex, 1);
        newTracks.splice(newIndex, 0, moved);
        return { ...p, tracks: newTracks };
      })
    );
  }, []);

  return (
    <PlaylistContext.Provider
      value={{
        playlists,
        createPlaylist,
        deletePlaylist,
        renamePlaylist,
        addTrackToPlaylist,
        removeTrackFromPlaylist,
        reorderPlaylistTracks
      }}
    >
      {children}
    </PlaylistContext.Provider>
  );
};
