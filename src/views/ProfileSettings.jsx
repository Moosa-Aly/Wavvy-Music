import { Fragment, useContext, useEffect, useState, useRef } from 'react';
import { createPortal } from 'react-dom';
import { AuthContext } from '../store/AuthContext';
import { useAppSettings } from '../store/AppSettingsContext';
import { getDriveStorageQuota } from '../utils/googleDrive';
import { supabase } from '../utils/supabase';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import AnonymousMusicStats from '../components/AnonymousMusicStats';
import './ProfileSettings.css';

const PROFILE_STORAGE_KEY = 'wavvy_profile_settings';
const DRIVE_QUOTA_STORAGE_KEY = 'wavvy_drive_quota';
const SESSION_STORAGE_KEY = 'wavvy_active_sessions';
const CURRENT_SESSION_KEY = 'wavvy_current_session_id';

const readJson = (key, fallback) => {
  try {
    const raw = localStorage.getItem(key);
    return raw ? JSON.parse(raw) : fallback;
  } catch {
    return fallback;
  }
};

const writeJson = (key, value) => {
  localStorage.setItem(key, JSON.stringify(value));
};

const formatBytes = (value) => {
  const bytes = Number(value);
  if (!Number.isFinite(bytes)) return null;

  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  let size = bytes;
  let unitIndex = 0;

  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex += 1;
  }

  return `${size.toFixed(2)} ${units[unitIndex]}`;
};

const getQuotaPercent = (quota) => {
  const usage = Number(quota?.storageQuota?.usage);
  const limit = Number(quota?.storageQuota?.limit);

  if (!Number.isFinite(usage) || !Number.isFinite(limit) || limit <= 0) {
    return 0;
  }

  return Math.min(100, Math.round((usage / limit) * 100));
};

const getQuotaLabel = (quota, driveConnected, driveError) => {
  if (!driveConnected) return 'Connect to view';
  if (driveError && !quota) return driveError;

  const usage = Number(quota?.storageQuota?.usage);
  const limit = Number(quota?.storageQuota?.limit);

  if (Number.isFinite(usage) && Number.isFinite(limit) && limit > 0) {
    return `${formatBytes(usage)} / ${formatBytes(limit)}`;
  }
  
  if (Number.isFinite(usage)) return `${formatBytes(usage)} used`;

  return 'Sync to load';
};

const formatSavedTime = (value) => {
  if (!value) return 'Not synced yet';

  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return 'Previously synced';

  return date.toLocaleString([], {
    month: 'short',
    day: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
};

const getCurrentSessionId = () => {
  let sessionId = localStorage.getItem(CURRENT_SESSION_KEY);
  if (!sessionId) {
    sessionId = `${Date.now()}-${Math.random().toString(36).slice(2)}`;
    localStorage.setItem(CURRENT_SESSION_KEY, sessionId);
  }
  return sessionId;
};

const getBrowserName = () => {
  const ua = navigator.userAgent;
  if (ua.includes('Edg/')) return 'Microsoft Edge';
  if (ua.includes('Firefox/')) return 'Firefox';
  if (ua.includes('Chrome/')) return 'Chrome';
  if (ua.includes('Safari/')) return 'Safari';
  return 'Browser';
};

const getDeviceInfo = () => {
  const platform = navigator.platform || '';
  const ua = navigator.userAgent;

  if (/iPhone|Android.*Mobile/i.test(ua)) {
    return { name: 'Mobile Device', kind: 'smartphone' };
  }

  if (/iPad|Tablet/i.test(ua)) {
    return { name: 'Tablet Device', kind: 'tablet_mac' };
  }

  if (/Win/i.test(platform)) {
    return { name: 'Windows Workstation', kind: 'desktop_windows' };
  }

  if (/Mac/i.test(platform)) {
    return { name: 'Mac Workstation', kind: 'desktop_mac' };
  }

  return { name: 'Current Device', kind: 'devices' };
};

const upsertCurrentSession = (user) => {
  const sessionId = getCurrentSessionId();
  const device = getDeviceInfo();
  const browserName = getBrowserName();
  const existingSessions = readJson(SESSION_STORAGE_KEY, []);
  const currentSession = {
    id: sessionId,
    name: device.name,
    kind: device.kind,
    detail: `${browserName} - ${user?.email || 'Local profile'}`,
    account: user?.email || null,
    lastActive: new Date().toISOString(),
  };

  const nextSessions = [
    currentSession,
    ...existingSessions.filter((session) => session.id !== sessionId),
  ].slice(0, 8);

  writeJson(SESSION_STORAGE_KEY, nextSessions);
  return nextSessions;
};

const ToggleSwitch = ({ checked, onChange, label }) => (
  <button
    type="button"
    className={`profile-switch ${checked ? 'is-on' : ''}`}
    role="switch"
    aria-checked={checked}
    aria-label={label}
    onClick={onChange}
  >
    <span />
  </button>
);

const ProfileSettings = () => {
  const { user, getDriveToken, logout, updateUserProfile } = useContext(AuthContext);
  const { settings, updateSetting } = useAppSettings();
  const savedProfile = readJson(PROFILE_STORAGE_KEY, {});
  const savedPrivacy = savedProfile.privacy || {};
  const cachedQuota = readJson(DRIVE_QUOTA_STORAGE_KEY, null);

  const [displayName, setDisplayName] = useState(user?.displayName || savedProfile.displayName || 'Guest');
  const [bio, setBio] = useState(user?.bio || savedProfile.bio || 'Exploring lo-fi beats and sun-baked desert rock. Constantly searching for the perfect late-night driving playlist.');
  const [username, setUsername] = useState(user?.handle || '');
  const [usernameLoading, setUsernameLoading] = useState(false);
  const [listeningActivity, setListeningActivity] = useState(savedPrivacy.listeningActivity ?? settings.showNowPlaying);
  const [recentlyPlayed, setRecentlyPlayed] = useState(savedPrivacy.recentlyPlayed ?? settings.showRecentlyPlayed);
  const [discoveryMode, setDiscoveryMode] = useState(savedPrivacy.discoveryMode ?? true);
  const [driveConnected, setDriveConnected] = useState(() => Boolean(localStorage.getItem('wavvy_drive_token')));
  const [storageQuota, setStorageQuota] = useState(cachedQuota);
  const [driveError, setDriveError] = useState('');
  const [lastSynced, setLastSynced] = useState(formatSavedTime(cachedQuota?.fetchedAt));
  const [isSyncing, setIsSyncing] = useState(false);
  const [showDisconnectConfirm, setShowDisconnectConfirm] = useState(false);
  const [confirmSessionId, setConfirmSessionId] = useState(null);
  const [saveStatus, setSaveStatus] = useState('');
  const [sessions, setSessions] = useState(() => upsertCurrentSession(user));
  const [localAvatarUrl, setLocalAvatarUrl] = useState(user?.photoURL || savedProfile.avatarUrl || null);
  const photoInputRef = useRef(null);

  useEffect(() => {
    if (user) {
      // Always sync username from Supabase profile data
      if (user.handle) {
        setUsername(user.handle);
      }
      setDisplayName(prev => (prev === 'Guest' || !prev) ? (user.displayName || 'Guest') : prev);
      setBio(prev => prev.startsWith('Exploring') ? (user.bio || prev) : prev);
      setLocalAvatarUrl(prev => prev || user.photoURL || null);
    }
  }, [user]);

  const currentSessionId = getCurrentSessionId();
  const avatarSrc = localAvatarUrl || '/stitch-profile-avatar-small.png';
  const email = storageQuota?.user?.emailAddress || user?.email || (driveConnected ? 'Google Drive connected' : 'Google Drive not connected');
  const storageLabel = getQuotaLabel(storageQuota, driveConnected, driveError);
  const storagePercent = getQuotaPercent(storageQuota);

  // Cooldown logic
  const sevenDays = 7 * 24 * 60 * 60 * 1000;
  const fourteenDays = 14 * 24 * 60 * 60 * 1000;
  const usernameLastChanged = user?.usernameLastChanged ? new Date(user.usernameLastChanged).getTime() : 0;
  const profilePhotoLastChanged = user?.profilePhotoLastChanged ? new Date(user.profilePhotoLastChanged).getTime() : 0;
  
  const canChangeUsername = Date.now() - usernameLastChanged > sevenDays;
  const canChangePhoto = Date.now() - profilePhotoLastChanged > fourteenDays;
  const nextUsernameChangeDate = new Date(usernameLastChanged + sevenDays).toLocaleDateString();
  const nextPhotoChangeDate = new Date(profilePhotoLastChanged + fourteenDays).toLocaleDateString();

  useEffect(() => {
    const token = localStorage.getItem('wavvy_drive_token');
    if (!token) return undefined;

    let cancelled = false;
    getDriveStorageQuota(token)
      .then((quota) => {
        if (cancelled) return;

        const nextQuota = { ...quota, fetchedAt: new Date().toISOString() };
        writeJson(DRIVE_QUOTA_STORAGE_KEY, nextQuota);
        setStorageQuota(nextQuota);
        setDriveConnected(true);
        setDriveError('');
        setLastSynced(formatSavedTime(nextQuota.fetchedAt));
      })
      .catch(() => {
        if (!cancelled) {
          setDriveError('Storage unavailable');
        }
      });

    return () => {
      cancelled = true;
    };
  }, []);

  const refreshDriveQuota = async (token) => {
    const quota = await getDriveStorageQuota(token);
    const nextQuota = { ...quota, fetchedAt: new Date().toISOString() };
    writeJson(DRIVE_QUOTA_STORAGE_KEY, nextQuota);
    setStorageQuota(nextQuota);
    setDriveConnected(true);
    setDriveError('');
    setLastSynced(formatSavedTime(nextQuota.fetchedAt));
  };

  const handleSyncNow = async () => {
    setIsSyncing(true);
    setDriveError('');

    try {
      const token = localStorage.getItem('wavvy_drive_token') || await getDriveToken();
      if (!token) {
        setDriveError('Drive permission needed');
        return;
      }

      await refreshDriveQuota(token);
    } catch (error) {
      console.error('Failed to sync Google Drive storage:', error);

      const message = String(error?.message || '');
      if (/insufficient|permission|scope|401|403|unauthenticated/i.test(message)) {
        const refreshedToken = await getDriveToken();
        if (refreshedToken) {
          try {
            await refreshDriveQuota(refreshedToken);
            return;
          } catch (retryError) {
            console.error('Failed to sync Google Drive storage after refreshing token:', retryError);
          }
        }
      }

      setDriveError('Storage unavailable');
    } finally {
      setIsSyncing(false);
    }
  };

  const handleDisconnectDrive = () => {
    localStorage.removeItem('wavvy_drive_token');
    localStorage.removeItem(DRIVE_QUOTA_STORAGE_KEY);
    setDriveConnected(false);
    setStorageQuota(null);
    setDriveError('');
    setLastSynced('Not synced yet');
  };

  const handleSaveChanges = async () => {
    const nextProfile = {
      displayName: displayName.trim() || 'Guest',
      bio,
      avatarUrl: localAvatarUrl,
      privacy: {
        listeningActivity,
        recentlyPlayed,
        discoveryMode,
      },
      updatedAt: new Date().toISOString(),
    };

    writeJson(PROFILE_STORAGE_KEY, nextProfile);
    updateSetting('showNowPlaying', listeningActivity);
    updateSetting('showRecentlyPlayed', recentlyPlayed);
    window.dispatchEvent(new CustomEvent('wavvy_profile_updated', { detail: nextProfile }));
    setDisplayName(nextProfile.displayName);

    // Update via central profile manager (Firebase Auth + Cache + Supabase)
    if (user?.uid && updateUserProfile) {
      try {
        const profileUpdates = {
          displayName: nextProfile.displayName,
          bio,
          photoURL: localAvatarUrl,
        };
        
        // Only update handle/username if it changed and cooldown is respected
        if (username.trim() && username.trim() !== user.handle && canChangeUsername) {
          profileUpdates.handle = username.trim();
          profileUpdates.usernameLastChanged = new Date().toISOString();
        }
        
        // Only update photo last changed if avatar changed and cooldown is respected
        if (localAvatarUrl !== user.photoURL && canChangePhoto) {
          profileUpdates.profilePhotoLastChanged = new Date().toISOString();
        }

        await updateUserProfile(profileUpdates);
      } catch (error) {
        console.error('Error updating profile:', error);
      }
    }

    setSaveStatus('Saved');
    window.setTimeout(() => setSaveStatus(''), 1800);
  };

  const handleRevokeSession = async (session) => {
    if (session.id === currentSessionId) {
      localStorage.removeItem(CURRENT_SESSION_KEY);
      await logout();
      return;
    }

    const nextSessions = sessions.filter((item) => item.id !== session.id);
    writeJson(SESSION_STORAGE_KEY, nextSessions);
    setSessions(nextSessions);
  };

  const handlePhotoUpload = () => {
    photoInputRef.current?.click();
  };

  const handlePhotoChange = (e) => {
    const file = e.target.files[0];
    if (file) {
      const reader = new FileReader();
      reader.onloadend = () => {
        setLocalAvatarUrl(reader.result);
        setSaveStatus('Photo updated');
        window.setTimeout(() => setSaveStatus(''), 1800);
      };
      reader.readAsDataURL(file);
    }
  };

  return (
    <div className="view-container profile-settings-view">
      <WavvyCornerBrand />
      <div className="profile-settings-content">
        <header className="profile-settings-header">
          <span className="profile-settings-eyebrow">Profile Settings</span>
          <h1>Profile</h1>
          <p>Manage your public presence and listening preferences.</p>
        </header>

        <section className="profile-panel profile-public-panel">
          <div className="profile-glow" />
          <div className="profile-public-layout">
            <div className="profile-photo-stack">
              <button 
                type="button" 
                className="profile-photo-button" 
                aria-label="Change profile photo" 
                onClick={handlePhotoUpload}
                disabled={!canChangePhoto}
                style={{ opacity: canChangePhoto ? 1 : 0.6 }}
              >
                <img src={avatarSrc} alt="Profile" referrerPolicy="no-referrer" />
                <span className="profile-photo-overlay">
                  <span className="material-symbols-outlined">photo_camera</span>
                </span>
              </button>
              <button 
                type="button" 
                className="profile-text-button" 
                onClick={handlePhotoUpload}
                disabled={!canChangePhoto}
              >
                Change Photo
              </button>
              {!canChangePhoto && (
                <small style={{ color: 'var(--color-text-dim)', fontSize: '11px', textAlign: 'center' }}>
                  Can change on {nextPhotoChangeDate}
                </small>
              )}
              <input
                type="file"
                ref={photoInputRef}
                accept="image/*"
                style={{ display: 'none' }}
                onChange={handlePhotoChange}
              />
            </div>

            <div className="profile-form">
              <label>
                <span>Username</span>
                <div className="username-display">
                  <span className="username-prefix">@</span>
                  <input 
                    value={username} 
                    onChange={(event) => setUsername(event.target.value.replace(/[^a-zA-Z0-9_]/g, ''))}
                    disabled={usernameLoading || !canChangeUsername}
                    maxLength={20}
                  />
                </div>
                {!canChangeUsername ? (
                  <small style={{ color: 'var(--color-text-dim)' }}>
                    Can change on {nextUsernameChangeDate}
                  </small>
                ) : (
                  <small>Your unique @handle for friends to find you</small>
                )}
              </label>

              <label>
                <span>Display Name</span>
                <input value={displayName} onChange={(event) => setDisplayName(event.target.value)} />
              </label>

              <label>
                <span>Bio</span>
                <textarea
                  rows="3"
                  value={bio}
                  onChange={(event) => setBio(event.target.value)}
                  placeholder="Tell the world about your taste in music..."
                />
              </label>
            </div>
          </div>
        </section>

        <div className="profile-settings-grid">
          <section className="profile-stack">
            <div className="profile-section-heading">
              <h2>Cloud Storage</h2>
              <p>Manage your Google Drive connection and sync status.</p>
            </div>

            <div className="profile-panel drive-panel" style={{ overflow: 'visible' }}>
              <div className="drive-account-row">
                <div className="drive-icon-shell">
                  <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 87.3 122.88" width="32" height="32">
                    <path fill="#0066da" d="M58.2,122.88H0L29.1,72.47l58.2,0L58.2,122.88L58.2,122.88z" />
                    <path fill="#00ac47" d="M87.3,72.47L58.2,122.88l-29.1-50.41l29.1-50.41L87.3,72.47L87.3,72.47z" />
                    <path fill="#ffd04b" d="M29.1,72.47L0,122.88l29.1-50.41L58.2,22.06L87.3,72.47L29.1,72.47z" />
                  </svg>
                </div>
                <div>
                  <h3>{email}</h3>
                  <p>{driveConnected ? 'Connected via Google Drive' : 'Connect Google Drive to sync your library'}</p>
                </div>
              </div>

              <div className="storage-meter">
                <div>
                  <span>Storage Usage</span>
                  <strong>{storageLabel}</strong>
                </div>
                <div className="storage-track" aria-label={`Google Drive storage usage ${storageLabel}`}>
                  <span style={{ width: `${storagePercent}%` }} />
                </div>
                {driveError && <p className="drive-status-error">{driveError}</p>}
              </div>

              <div className="drive-actions-row">
                <p>
                  <span className="material-symbols-outlined" style={{ fontSize: '18px' }}>update</span>
                  Last synced: {lastSynced}
                </p>
                <div style={{ display: 'flex', gap: '10px' }}>
                  <button type="button" className="profile-primary-button" onClick={handleSyncNow} disabled={isSyncing}>
                    {isSyncing ? 'Syncing...' : 'Sync Now'}
                  </button>
                  <button type="button" className="profile-secondary-button" onClick={() => setShowDisconnectConfirm(true)}>
                    Disconnect
                  </button>
                </div>
              </div>
            </div>

            <div className="profile-section-heading sessions-heading">
              <h2>Active Sessions</h2>
              <p>Devices currently logged into your Wavvy account.</p>
            </div>

            <div className="profile-panel sessions-panel" style={{ overflow: 'visible' }}>
              {sessions.length === 0 ? (
                <p className="sessions-empty">No active sessions.</p>
              ) : (
                sessions.map((session, index) => (
                  <Fragment key={session.id}>
                    <div className="session-row">
                      <span className="material-symbols-outlined">{session.kind}</span>
                      <div>
                        <h3>
                          {session.name}
                          {session.id === currentSessionId && <em>Current Session</em>}
                        </h3>
                        <p>{session.id === currentSessionId ? email : session.account || 'Local profile'}</p>
                      </div>
                      <button type="button" onClick={() => setConfirmSessionId(session.id)}>
                        {session.id === currentSessionId ? 'Log Out' : 'Revoke'}
                      </button>
                    </div>
                    {index < sessions.length - 1 && <div className="profile-divider" />}
                  </Fragment>
                ))
              )}
            </div>
          </section>

          <section className="profile-stack">
            <div className="profile-section-heading">
              <h2>Privacy</h2>
              <p>Control what others can see on your profile.</p>
            </div>

            <div className="profile-panel privacy-panel">
              <div className="privacy-row">
                <div>
                  <h3>Public Listening Activity</h3>
                  <p>Allow friends to see what you're currently listening to.</p>
                </div>
                <ToggleSwitch checked={listeningActivity} onChange={() => setListeningActivity(!listeningActivity)} label="Public listening activity" />
              </div>

              <div className="profile-divider" />

              <div className="privacy-row">
                <div>
                  <h3>Recently Played</h3>
                  <p>Show your recently played tracks on your public profile.</p>
                </div>
                <ToggleSwitch checked={recentlyPlayed} onChange={() => setRecentlyPlayed(!recentlyPlayed)} label="Recently played" />
              </div>
            </div>

            <div className="profile-section-heading sessions-heading">
              <h2>Share Anonymous Stats</h2>
              <p>Share aggregate listening statistics without revealing specific tracks.</p>
            </div>

            <AnonymousMusicStats />
          </section>
        </div>

        <div className="profile-save-row">
          <button type="button" className="profile-save-button" onClick={handleSaveChanges}>
            {saveStatus || 'Save Changes'}
          </button>
        </div>
      </div>

      {showDisconnectConfirm && createPortal(
        <div className="profile-modal-overlay" onClick={() => setShowDisconnectConfirm(false)}>
          <div className="profile-modal" onClick={e => e.stopPropagation()}>
            <h3>Disconnect Google Drive</h3>
            <p>Are you sure you want to disconnect? Your library will no longer sync across devices.</p>
            <div className="profile-modal-actions">
              <button type="button" className="profile-secondary-button" onClick={() => setShowDisconnectConfirm(false)}>Cancel</button>
              <button type="button" className="profile-danger-button" onClick={() => {
                setShowDisconnectConfirm(false);
                handleDisconnectDrive();
              }}>Disconnect</button>
            </div>
          </div>
        </div>,
        document.body
      )}

      {confirmSessionId && createPortal(
        <div className="profile-modal-overlay" onClick={() => setConfirmSessionId(null)}>
          <div className="profile-modal" onClick={e => e.stopPropagation()}>
            <h3>{confirmSessionId === currentSessionId ? 'Log Out' : 'Revoke Session'}</h3>
            <p>Are you sure you want to {confirmSessionId === currentSessionId ? 'log out of this device' : 'revoke access for this session'}?</p>
            <div className="profile-modal-actions">
              <button type="button" className="profile-secondary-button" onClick={() => setConfirmSessionId(null)}>Cancel</button>
              <button 
                type="button" 
                className="profile-danger-button" 
                onClick={() => {
                  const id = confirmSessionId;
                  setConfirmSessionId(null);
                  if (id === currentSessionId) {
                    const overlay = document.createElement('div');
                    overlay.style.position = 'fixed';
                    overlay.style.inset = '0';
                    overlay.style.backgroundColor = '#0a0a0a';
                    overlay.style.zIndex = '999999';
                    overlay.style.opacity = '0';
                    overlay.style.transition = 'opacity 0.5s cubic-bezier(0.4, 0, 0.2, 1)';
                    overlay.style.pointerEvents = 'none';
                    document.body.appendChild(overlay);
                    
                    void overlay.offsetHeight;
                    overlay.style.opacity = '1';
                    
                    setTimeout(() => {
                      logout();
                      setTimeout(() => {
                        overlay.style.opacity = '0';
                        setTimeout(() => document.body.removeChild(overlay), 500);
                      }, 100);
                    }, 500);
                  }
                  else handleRevokeSession(sessions.find(s => s.id === id));
                }}
              >
                {confirmSessionId === currentSessionId ? 'Log Out' : 'Revoke'}
              </button>
            </div>
          </div>
        </div>,
        document.body
      )}
    </div>
  );
};

export default ProfileSettings;
