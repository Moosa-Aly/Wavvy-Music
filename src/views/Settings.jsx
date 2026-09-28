import { useContext, useEffect, useMemo, useState } from 'react';
import { AudioContext } from '../store/AudioContext';
import { AuthContext } from '../store/AuthContext';
import { useAppSettings } from '../store/AppSettingsContext';
import { isElectron } from '../utils/electronBridge';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import SettingsSelect from '../components/SettingsSelect';
import { TermsAndConditions, PrivacyPolicy, ReportIssue } from '../components/LegalModal';
import './Settings.css';

const DRIVE_QUOTA_STORAGE_KEY = 'wavvy_drive_quota';

const formatBytes = (value) => {
  const bytes = Number(value);
  if (!Number.isFinite(bytes) || bytes <= 0) return '0 B';

  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  let size = bytes;
  let unitIndex = 0;

  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex += 1;
  }

  const precision = size >= 10 || unitIndex === 0 ? 0 : 1;
  return `${size.toFixed(precision)} ${units[unitIndex]}`;
};

const ToggleSwitch = ({ checked, onChange, label }) => (
  <button
    type="button"
    className={`settings-switch ${checked ? 'is-on' : ''}`}
    role="switch"
    aria-checked={checked}
    aria-label={label}
    onClick={onChange}
  >
    <span />
  </button>
);

const Field = ({ label, children }) => (
  <div className="settings-field">
    <span>{label}</span>
    {children}
  </div>
);

const Settings = ({ onOpenLibrary, onOpenProfile }) => {
  const {
    volume,
    setVolume,
    crossfadeEnabled,
    setCrossfadeEnabled,
    crossfadeDuration,
    setCrossfadeDuration,
    localAudioFiles,
    localDirHandle,
    folders,
    parseAndCategorizeFiles,
    isParsingLibrary,
    metadataScanStatus,
    rescanLibrary,
    clearAppCache,
  } = useContext(AudioContext);
  const { user, getDriveToken } = useContext(AuthContext);
  const { settings, updateSetting } = useAppSettings();
  const [driveConnected, setDriveConnected] = useState(() => Boolean(localStorage.getItem('wavvy_drive_token')));
  const [cacheStatus, setCacheStatus] = useState('');
  const [libraryStatus, setLibraryStatus] = useState('');
  const [storageEstimate, setStorageEstimate] = useState(null);
  const [showTermsModal, setShowTermsModal] = useState(false);
  const [showPrivacyModal, setShowPrivacyModal] = useState(false);
  const [showReportModal, setShowReportModal] = useState(false);

  useEffect(() => {
    let cancelled = false;

    if (navigator.storage?.estimate) {
      navigator.storage.estimate().then((estimate) => {
        if (!cancelled) setStorageEstimate(estimate);
      });
    }

    return () => {
      cancelled = true;
    };
  }, [cacheStatus, localAudioFiles.length]);

  const localLibrarySize = useMemo(
    () => localAudioFiles.reduce((sum, file) => sum + (file.size || file.file?.size || 0), 0),
    [localAudioFiles]
  );

  const folderLabel = folders?.length 
    ? `${folders.length} folder${folders.length === 1 ? '' : 's'} added` 
    : 'No folders added';
  
  const storageTitle = 'App Storage & Cache';
  const storageUsed = storageEstimate?.usage
    ? formatBytes(storageEstimate.usage)
    : (localLibrarySize > 0 ? formatBytes(localLibrarySize) : '0 B');
  const storageQuota = storageEstimate?.quota
    ? formatBytes(storageEstimate.quota)
    : 'Managed by OS';
  const storageQuotaLabel = storageEstimate?.quota
    ? `${storageQuota} available disk space`
    : 'Managed by OS';
  const driveLabel = user?.email || (driveConnected ? 'Google Drive connected' : 'Local only');

  const handleRescanLibrary = async () => {
    if (!folders || folders.length === 0) {
      setLibraryStatus('Add a library folder first');
      window.setTimeout(() => setLibraryStatus(''), 2500);
      return;
    }

    setLibraryStatus('Scanning folders on disk...');
    try {
      const result = await rescanLibrary();
      setLibraryStatus(result.message || 'Library refreshed');
    } catch (err) {
      console.error('Re-scan error:', err);
      setLibraryStatus('Re-scan failed');
    }
    window.setTimeout(() => setLibraryStatus(''), 3000);
  };

  const handleClearCache = async () => {
    setCacheStatus('Clearing cache...');
    try {
      await clearAppCache();
      if (navigator.storage?.estimate) {
        const estimate = await navigator.storage.estimate();
        setStorageEstimate(estimate);
      }
      setCacheStatus('Cache cleared successfully');
    } catch (err) {
      console.error('Clear cache error:', err);
      setCacheStatus('Failed to clear cache');
    }
    window.setTimeout(() => setCacheStatus(''), 2500);
  };

  const handleDriveConnection = async () => {
    if (driveConnected) {
      localStorage.removeItem('wavvy_drive_token');
      localStorage.removeItem('wavvy_drive_token_expires_at');
      localStorage.removeItem(DRIVE_QUOTA_STORAGE_KEY);
      setDriveConnected(false);
      return;
    }

    const token = await getDriveToken();
    setDriveConnected(Boolean(token));
  };

  const handleDesktopNotifications = async () => {
    const nextVal = !settings.desktopNotifications;
    if (nextVal) {
      // Try Electron native notification first
      let nativeSent = false;
      if (window.wavvyElectron?.showNotification) {
        try {
          window.wavvyElectron.showNotification({
            title: 'Wavvy Music',
            body: 'Desktop notifications are now enabled!',
          });
          nativeSent = true;
        } catch (e) {
          console.warn('Electron notification test failed:', e);
        }
      }
      // Web fallback if native didn't work
      if (!nativeSent && 'Notification' in window) {
        if (Notification.permission !== 'granted') {
          try {
            const res = await Notification.requestPermission();
            if (res !== 'granted') return;
          } catch {
            // ignore
          }
        }
        try {
          const n = new Notification('Wavvy Music', {
            body: 'Desktop notifications are now enabled!',
          });
          window.setTimeout(() => n.close(), 4200);
        } catch {
          // ignore
        }
      }
    }
    updateSetting('desktopNotifications', nextVal);
  };

  return (
    <div className="view-container settings-view">
      <WavvyCornerBrand />
      <div className="settings-content">
        <header className="settings-header">
          <span className="settings-eyebrow">Wavvy Settings</span>
          <h1>Settings</h1>
          <p>Customize your playback, library, sync, and app preferences.</p>
        </header>

        <div className="settings-stack">
          <section className="settings-section">
            <div className="settings-section-title">
              <span className="material-symbols-outlined">graphic_eq</span>
              <h2>Playback Engine</h2>
            </div>

            <div className="settings-panel">
              <div className="settings-grid two-col">
                <Field label="Audio Quality">
                  <SettingsSelect
                    ariaLabel="Audio quality"
                    value={settings.audioQuality}
                    onChange={(nextValue) => updateSetting('audioQuality', nextValue)}
                    options={[
                      { value: 'original', label: 'Original source' },
                      { value: 'studio', label: 'Studio clarity' },
                      { value: 'warm', label: 'Warm analog' },
                      { value: 'soft', label: 'Soft / low CPU' },
                    ]}
                  />
                </Field>
              </div>

              <div className="settings-range-block">
                <div className="settings-range-label">
                  <span>Default Volume</span>
                  <strong>{Math.round(volume * 100)}%</strong>
                </div>
                <input
                  type="range"
                  min="0"
                  max="1"
                  step="0.01"
                  value={volume}
                  onChange={(event) => setVolume(Number(event.target.value))}
                />
              </div>

              <div className="settings-range-block">
                <div className="settings-range-label">
                  <span>Crossfade Transition</span>
                  <strong>{crossfadeEnabled ? `${crossfadeDuration}s` : 'Off'}</strong>
                </div>
                <input
                  type="range"
                  min="0"
                  max="12"
                  step="1"
                  value={crossfadeDuration}
                  disabled={!crossfadeEnabled}
                  onChange={(event) => setCrossfadeDuration(Number(event.target.value))}
                />
                <div className="settings-range-hints">
                  <span>0s</span>
                  <span>12s</span>
                </div>
              </div>

              <div className="settings-toggle-list">
                <div className="settings-toggle-row">
                  <span>Crossfade</span>
                  <ToggleSwitch checked={crossfadeEnabled} onChange={() => setCrossfadeEnabled(!crossfadeEnabled)} label="Crossfade" />
                </div>
                <div className="settings-toggle-row">
                  <span>Gapless Playback</span>
                  <ToggleSwitch checked={settings.gaplessPlayback} onChange={() => updateSetting('gaplessPlayback', !settings.gaplessPlayback)} label="Gapless playback" />
                </div>
                <div className="settings-toggle-row">
                  <span>Volume Normalization</span>
                  <ToggleSwitch checked={settings.volumeNormalization} onChange={() => updateSetting('volumeNormalization', !settings.volumeNormalization)} label="Volume normalization" />
                </div>
                <div className="settings-toggle-row">
                  <span>Mono Audio</span>
                  <ToggleSwitch checked={settings.monoAudio} onChange={() => updateSetting('monoAudio', !settings.monoAudio)} label="Mono audio" />
                </div>
              </div>
            </div>
          </section>

          <section className="settings-section">
            <div className="settings-section-title">
              <span className="material-symbols-outlined">folder_open</span>
              <h2>Local Library</h2>
            </div>

            <div className="settings-panel">
              <div className="settings-library-card">
                <div>
                  <span>Scan Folder</span>
                  <strong>{folderLabel}</strong>
                </div>
                <em>
                  {localAudioFiles.length} {localAudioFiles.length === 1 ? 'track' : 'tracks'}
                  {localLibrarySize > 0 ? ` • ${formatBytes(localLibrarySize)}` : ''}
                </em>
              </div>

              <div className="settings-meter">
                <div>
                  <span>{storageTitle}</span>
                  <strong>{storageUsed} used</strong>
                </div>
                <div className="settings-meter-track">
                  <span
                    style={{
                      width: storageEstimate?.quota && storageEstimate.quota > 0
                        ? `${Math.max(2, Math.min(100, (storageEstimate.usage / storageEstimate.quota) * 100))}%`
                        : (storageEstimate?.usage > 0 ? '12%' : '2%')
                    }}
                  />
                </div>
                <small>{storageQuotaLabel}</small>
              </div>

              <div className="settings-action-row">
                <button
                  type="button"
                  className="settings-secondary-button"
                  onClick={handleRescanLibrary}
                  disabled={isParsingLibrary}
                  title="Re-scan all added folders for new or deleted audio files"
                >
                  <span className={`material-symbols-outlined ${isParsingLibrary ? 'spinning' : ''}`}>refresh</span>
                  {isParsingLibrary ? 'Scanning...' : 'Re-scan Library'}
                </button>
                <button type="button" className="settings-secondary-button" onClick={onOpenLibrary}>
                  <span className="material-symbols-outlined">library_music</span>
                  Manage Folders
                </button>
                <button
                  type="button"
                  className="settings-danger-button"
                  onClick={handleClearCache}
                  title="Clear temporary cache and metadata index"
                >
                  <span className="material-symbols-outlined">delete_sweep</span>
                  Clear Cache
                </button>
              </div>

              {(libraryStatus || cacheStatus || metadataScanStatus) && (
                <p className="settings-status" role="status">
                  {libraryStatus || cacheStatus || metadataScanStatus}
                </p>
              )}
            </div>
          </section>

          <section className="settings-section">
            <div className="settings-section-title">
              <span className="material-symbols-outlined">cloud</span>
              <h2>Cloud Sync</h2>
            </div>

            <div className="settings-panel">
              <div className="settings-account-row">
                <span className="material-symbols-outlined">cloud</span>
                <div>
                  <strong>Google Drive</strong>
                  <small>{driveLabel}</small>
                </div>
              </div>

              <div className="settings-toggle-list">
                <div className="settings-toggle-row">
                  <span>Auto-upload new tracks</span>
                  <ToggleSwitch checked={settings.autoUpload} onChange={() => updateSetting('autoUpload', !settings.autoUpload)} label="Auto-upload new tracks" />
                </div>
                <Field label="Sync Frequency">
                  <SettingsSelect
                    ariaLabel="Sync frequency"
                    value={settings.syncFrequency}
                    onChange={(nextValue) => updateSetting('syncFrequency', nextValue)}
                    options={[
                      { value: 'realtime', label: 'Real-time' },
                      { value: '12h', label: 'Every 12 hours' },
                      { value: 'manual', label: 'Manual only' },
                    ]}
                  />
                </Field>
              </div>
            </div>
          </section>

          <section className="settings-section">
            <div className="settings-section-title">
              <span className="material-symbols-outlined">groups</span>
              <h2>Together</h2>
            </div>

            <div className="settings-panel">
              <div className="settings-radio-group" role="radiogroup" aria-label="Room permissions">
                <label>
                  <input
                    type="radio"
                    name="roomPermission"
                    checked={settings.roomPermission === 'friends'}
                    onChange={() => updateSetting('roomPermission', 'friends')}
                  />
                  <span>Friends only</span>
                </label>
                <label>
                  <input
                    type="radio"
                    name="roomPermission"
                    checked={settings.roomPermission === 'code'}
                    onChange={() => updateSetting('roomPermission', 'code')}
                  />
                  <span>Anyone with code</span>
                </label>
              </div>

              <div className="settings-toggle-list">
                <div className="settings-toggle-row">
                  <span>Show currently playing on profile</span>
                  <ToggleSwitch checked={settings.showNowPlaying} onChange={() => updateSetting('showNowPlaying', !settings.showNowPlaying)} label="Show currently playing on profile" />
                </div>
                <div className="settings-toggle-row">
                  <span>Allow room queue control</span>
                  <ToggleSwitch checked={settings.allowRoomQueueControl} onChange={() => updateSetting('allowRoomQueueControl', !settings.allowRoomQueueControl)} label="Allow room queue control" />
                </div>
              </div>
            </div>
          </section>

          <section className="settings-section">
            <div className="settings-section-title">
              <span className="material-symbols-outlined">app_settings_alt</span>
              <h2>App</h2>
            </div>

            <div className="settings-panel settings-app-grid">


              <div className="settings-toggle-row">
                <span>Reduce Motion</span>
                <ToggleSwitch checked={settings.reduceMotion} onChange={() => updateSetting('reduceMotion', !settings.reduceMotion)} label="Reduce motion" />
              </div>

              <div className="settings-toggle-row">
                <span>Desktop Notifications</span>
                <ToggleSwitch checked={settings.desktopNotifications} onChange={handleDesktopNotifications} label="Desktop notifications" />
              </div>

              <div className="settings-info-strip">
                <span>Version 1.0.0</span>
                <button type="button" onClick={onOpenProfile}>Profile Settings</button>
                <button type="button" onClick={() => setShowTermsModal(true)}>Terms and Conditions</button>
                <button type="button" onClick={() => setShowPrivacyModal(true)}>Privacy Policy</button>
                <button type="button" onClick={() => setShowReportModal(true)}>Report Issue</button>
              </div>
            </div>
          </section>
        </div>
      </div>

      <TermsAndConditions isOpen={showTermsModal} onClose={() => setShowTermsModal(false)} />
      <PrivacyPolicy isOpen={showPrivacyModal} onClose={() => setShowPrivacyModal(false)} />
      <ReportIssue isOpen={showReportModal} onClose={() => setShowReportModal(false)} />
    </div>
  );
};

export default Settings;
