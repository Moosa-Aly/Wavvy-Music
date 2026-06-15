import { useContext, useMemo, useRef, useState } from 'react';
import { Check, FileMusic, ImagePlus, ListPlus, Plus, RefreshCw, Save, Search } from 'lucide-react';
import { AudioContext } from '../store/AudioContext';
import { PlaylistContext } from '../store/PlaylistContext';
import './CreatePlaylist.css';

const formatSize = (bytes) => {
  if (!bytes) return '0 MB';
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
};

const getTrackId = (track) => track.originalName || track.file?.name || track.title;

const CreatePlaylist = ({ onCancel, onCreated }) => {
  const { categorizedLibrary } = useContext(AudioContext);
  const { createPlaylist } = useContext(PlaylistContext);
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [coverArt, setCoverArt] = useState(null);
  const [query, setQuery] = useState('');
  const [selectedIds, setSelectedIds] = useState(new Set());
  const [saveError, setSaveError] = useState('');
  const fileInputRef = useRef(null);

  const tracks = useMemo(() => categorizedLibrary.all || [], [categorizedLibrary.all]);
  const filteredTracks = useMemo(() => {
    const normalized = query.trim().toLowerCase();
    if (!normalized) return tracks;

    return tracks.filter((track) => {
      const searchable = `${track.title || ''} ${track.artist || ''} ${track.originalName || ''}`.toLowerCase();
      return searchable.includes(normalized);
    });
  }, [query, tracks]);

  const selectedTracks = useMemo(
    () => tracks.filter((track) => selectedIds.has(getTrackId(track))),
    [selectedIds, tracks]
  );

  const selectedSize = selectedTracks.reduce((total, track) => total + (track.file?.size || 0), 0);
  const estimatedMinutes = selectedTracks.length ? Math.max(1, Math.ceil(selectedTracks.length * 3.5)) : 0;

  const toggleTrack = (track) => {
    const id = getTrackId(track);
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };

  const selectAllVisible = () => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      filteredTracks.forEach((track) => next.add(getTrackId(track)));
      return next;
    });
  };

  const handleCoverUpload = (event) => {
    const file = event.target.files?.[0];
    if (!file) return;

    const reader = new FileReader();
    reader.onload = () => setCoverArt(reader.result);
    reader.readAsDataURL(file);
  };

  const handleSave = () => {
    const trimmedName = name.trim();
    if (!trimmedName) {
      setSaveError('Name your playlist first.');
      return;
    }

    const playlistId = createPlaylist(trimmedName, {
      description: description.trim(),
      coverArt,
      tracks: selectedTracks,
    });

    onCreated(playlistId);
  };

  return (
    <div className="view-container create-playlist-view">
      <div className="create-playlist-content">
        <header className="create-playlist-header">
          <h1>Create New Collection</h1>
          <p>Curate your local files into a seamless listening experience.</p>
        </header>

        <div className="create-playlist-grid">
          <aside className="playlist-builder-panel">
            <button className="cover-upload-tile" type="button" onClick={() => fileInputRef.current?.click()}>
              {coverArt ? (
                <img src={coverArt} alt="Playlist cover preview" />
              ) : (
                <>
                  <ImagePlus className="cover-upload-icon" aria-hidden="true" />
                  <strong>Upload Cover</strong>
                </>
              )}
            </button>
            <input ref={fileInputRef} type="file" accept="image/*" hidden onChange={handleCoverUpload} />

            <section className="playlist-builder-card">
              <label>
                <span>Playlist Name</span>
                <input
                  value={name}
                  onChange={(event) => {
                    setName(event.target.value);
                    setSaveError('');
                  }}
                  placeholder="E.g., Midnight Mirage"
                />
              </label>
              <label>
                <span>Description</span>
                <textarea
                  rows="3"
                  value={description}
                  onChange={(event) => setDescription(event.target.value)}
                  placeholder="A mood, a vibe, a feeling..."
                />
              </label>
            </section>

            <section className="playlist-builder-card stats-card">
              <h2>Collection Stats</h2>
              <div>
                <span>Tracks Selected</span>
                <strong>{selectedTracks.length}</strong>
              </div>
              <div>
                <span>Total Duration</span>
                <strong>{estimatedMinutes ? `${estimatedMinutes} min est.` : '00:00'}</strong>
              </div>
              <div>
                <span>Estimated Size</span>
                <strong>{formatSize(selectedSize)}</strong>
              </div>
            </section>

            <div className="playlist-builder-actions">
              <button type="button" className="builder-save-btn" onClick={handleSave}>
                <Save className="button-svg-icon" aria-hidden="true" />
                Save Playlist
              </button>
              <button type="button" className="builder-cancel-btn" onClick={onCancel}>Cancel</button>
              {saveError && <p role="alert">{saveError}</p>}
            </div>
          </aside>

          <section className="track-selector-workstation">
            <div className="track-selector-toolbar">
              <div className="track-selector-title">
                <h2>Local Files</h2>
                <span className="availability-pill">{tracks.length} available</span>
              </div>
              <div className="track-selector-tools">
                <div className="track-filter-box">
                  <Search className="track-filter-icon" aria-hidden="true" />
                  <input value={query} onChange={(event) => setQuery(event.target.value)} placeholder="Filter tracks..." />
                </div>
                <button type="button" className="select-visible-btn" onClick={selectAllVisible}>
                  <ListPlus className="button-svg-icon" aria-hidden="true" />
                  <span>Select Visible</span>
                </button>
              </div>
            </div>

            <div className="track-selector-head">
              <span />
              <span>Title</span>
              <span>Size</span>
              <span>Time</span>
            </div>

            <div className="track-selector-list">
              {filteredTracks.length === 0 ? (
                <div className="track-selector-empty">
                  <FileMusic className="track-empty-icon" aria-hidden="true" />
                  <h3>No local files available</h3>
                  <p>Open a music folder in Library, then come back to build your playlist.</p>
                </div>
              ) : (
                filteredTracks.map((track) => {
                  const id = getTrackId(track);
                  const isSelected = selectedIds.has(id);
                  return (
                    <button
                      key={id}
                      type="button"
                      className={`track-select-row ${isSelected ? 'selected' : ''}`}
                      onClick={() => toggleTrack(track)}
                    >
                      <span className="track-check-box">
                        {isSelected ? (
                          <Check className="track-check-icon" aria-hidden="true" />
                        ) : (
                          <Plus className="track-check-icon" aria-hidden="true" />
                        )}
                      </span>
                      <span className="track-select-title">
                        <span className="track-select-icon">
                          <FileMusic className="track-file-icon" aria-hidden="true" />
                        </span>
                        <span>
                          <strong>{track.title}</strong>
                          <em>{track.artist || 'Unknown Artist'}</em>
                        </span>
                      </span>
                      <span className="track-size">{formatSize(track.file?.size)}</span>
                      <span className="track-time">--:--</span>
                    </button>
                  );
                })
              )}
            </div>

            <footer className="track-selector-footer">
              <span>{selectedTracks.length} selected · {filteredTracks.length} shown</span>
              <button type="button" onClick={() => setQuery('')}>
                <RefreshCw className="button-svg-icon" aria-hidden="true" />
                Reset Filter
              </button>
            </footer>
          </section>
        </div>
      </div>
    </div>
  );
};

export default CreatePlaylist;
