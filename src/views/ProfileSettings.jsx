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

const getQuotaLabel = (quota, driveConnected) => {
  if (!driveConnected) return 'Not connected';

  const usage = Number(quota?.storageQuota?.usage);
  const limit = Number(quota?.storageQuota?.limit);

  if (Number.isFinite(usage) && Number.isFinite(limit) && limit > 0) {
    return `${formatBytes(usage)} / ${formatBytes(limit)}`;
  }
  
  if (Number.isFinite(usage)) return `${formatBytes(usage)} used`;

  return 'Syncing...';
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
  const { user, getDriveToken, logout, updateUserProfile, refreshProfile, loginWithGoogle, openSignInModal } = useContext(AuthContext);
  const { settings, updateSetting } = useAppSettings();
  const isGuest = !user;
  const profileKey = user?.uid ? `wavvy_profile_settings_${user.uid}` : PROFILE_STORAGE_KEY;
  const savedProfile = isGuest ? {} : readJson(profileKey, {});
  const savedPrivacy = savedProfile.privacy || {};
  const cachedQuota = isGuest ? null : readJson(DRIVE_QUOTA_STORAGE_KEY, null);

  const [displayName, setDisplayName] = useState(user?.displayName || 'Guest');
  const [bio, setBio] = useState(user?.bio || '');
  const [username, setUsername] = useState(user?.handle || '');
  const [usernameLoading, setUsernameLoading] = useState(false);
  const [listeningActivity, setListeningActivity] = useState(savedPrivacy.listeningActivity ?? settings.showNowPlaying);
  const [recentlyPlayed, setRecentlyPlayed] = useState(savedPrivacy.recentlyPlayed ?? settings.showRecentlyPlayed);
  const [discoveryMode, setDiscoveryMode] = useState(savedPrivacy.discoveryMode ?? true);
  const [driveConnected, setDriveConnected] = useState(() => isGuest ? false : Boolean(localStorage.getItem('wavvy_drive_token')));
  const [storageQuota, setStorageQuota] = useState(cachedQuota);
  const [lastSynced, setLastSynced] = useState(formatSavedTime(cachedQuota?.fetchedAt));
  const [confirmSessionId, setConfirmSessionId] = useState(null);
  const [saveStatus, setSaveStatus] = useState('');
  const [showGuestSigninPrompt, setShowGuestSigninPrompt] = useState(false);
  const [showPhotoAccountHint, setShowPhotoAccountHint] = useState(false);

  const guestSession = [
    {
      id: 'guest-session',
      name: getDeviceInfo().name,
      kind: getDeviceInfo().kind,
      detail: `${getBrowserName()} — Local Guest Session`,
      account: 'Guest Mode',
      lastActive: new Date().toISOString(),
    }
  ];

  const [sessions, setSessions] = useState(() => isGuest ? guestSession : upsertCurrentSession(user));
  const [localAvatarUrl, setLocalAvatarUrl] = useState(user?.photoURL || null);
  const photoInputRef = useRef(null);

  const pendingSyncTimerRef = useRef(null);
  const pendingUpdatesRef = useRef(null);
  const userRef = useRef(user);
  const updateUserProfileRef = useRef(updateUserProfile);
  const dbBaselineProfileRef = useRef({
    displayName: user?.displayName || '',
    bio: user?.bio || '',
    photoURL: user?.photoURL || null,
    handle: user?.handle || '',
  });

  useEffect(() => {
    userRef.current = user;
    updateUserProfileRef.current = updateUserProfile;
  }, [user, updateUserProfile]);

  useEffect(() => {
    if (!isGuest) {
      refreshProfile?.();
    }
  }, [isGuest, refreshProfile]);

  useEffect(() => {
    if (user) {
      if (user.handle) {
        setUsername(user.handle);
      }
      setDisplayName(user.displayName || 'Guest');
      setBio(user.bio || '');
      setLocalAvatarUrl(user.photoURL || null);
      setSessions(upsertCurrentSession(user));
      dbBaselineProfileRef.current = {
        displayName: user.displayName || '',
        bio: user.bio || '',
        photoURL: user.photoURL || null,
        handle: user.handle || '',
      };
    } else {
      setDisplayName('Guest');
      setBio('');
      setLocalAvatarUrl(null);
      setUsername('');
      setSessions(guestSession);
      setStorageQuota(null);
      setDriveConnected(false);
    }
  }, [user]);

  const currentSessionId = isGuest ? 'guest-session' : getCurrentSessionId();
  const avatarSrc = localAvatarUrl || '/stitch-profile-avatar-small.png';
  const email = isGuest 
    ? 'Guest Mode' 
    : (storageQuota?.user?.emailAddress || user?.email || (driveConnected ? 'Google Drive connected' : 'Google Drive not connected'));
  const storageLabel = isGuest ? 'Not connected' : getQuotaLabel(storageQuota, driveConnected);
  const storagePercent = isGuest ? 0 : getQuotaPercent(storageQuota);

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
    if (isGuest) return undefined;

    const token = localStorage.getItem('wavvy_drive_token');
    if (!token) return undefined;

    const expiresAt = localStorage.getItem('wavvy_drive_token_expires_at');
    const isExpired = expiresAt ? Date.now() > Number(expiresAt) : false;

    let cancelled = false;
    if (!isExpired) {
      getDriveStorageQuota(token)
        .then((quota) => {
          if (cancelled) return;
          const nextQuota = { ...quota, fetchedAt: new Date().toISOString() };
          writeJson(DRIVE_QUOTA_STORAGE_KEY, nextQuota);
          setStorageQuota(nextQuota);
          setDriveConnected(true);
          setLastSynced(formatSavedTime(nextQuota.fetchedAt));
        })
        .catch(() => {
          if (!cancelled) setDriveConnected(true);
        });
    } else {
      setDriveConnected(true);
    }

    return () => {
      cancelled = true;
    };
  }, [isGuest]);

  const flushPendingSync = async () => {
    if (pendingSyncTimerRef.current) {
      clearTimeout(pendingSyncTimerRef.current);
      pendingSyncTimerRef.current = null;
    }

    const updates = pendingUpdatesRef.current;
    const currentUser = userRef.current;
    const updateFn = updateUserProfileRef.current;

    if (!updates || !currentUser?.uid || !updateFn) return;

    const baseline = dbBaselineProfileRef.current;
    const hasNameChanged = updates.displayName && updates.displayName !== baseline.displayName;
    const hasBioChanged = updates.bio !== undefined && updates.bio !== baseline.bio;
    const hasPhotoChanged = updates.photoURL && updates.photoURL !== baseline.photoURL;
    const hasHandleChanged = updates.handle && updates.handle !== baseline.handle;

    if (!hasNameChanged && !hasBioChanged && !hasPhotoChanged && !hasHandleChanged) {
      pendingUpdatesRef.current = null;
      return;
    }

    try {
      await updateFn(updates);
      dbBaselineProfileRef.current = {
        ...baseline,
        ...updates,
      };
      pendingUpdatesRef.current = null;
    } catch (error) {
      console.error('Error in debounced profile sync:', error);
    }
  };

  useEffect(() => {
    return () => {
      if (pendingSyncTimerRef.current) {
        flushPendingSync();
      }
    };
  }, []);

  const handleSaveChanges = async () => {
    const nextProfile = {
      displayName: displayName.trim().slice(0, 32) || 'Guest',
      bio: bio.trim().slice(0, 160),
      avatarUrl: localAvatarUrl,
      privacy: {
        listeningActivity,
        recentlyPlayed,
        discoveryMode,
      },
      updatedAt: new Date().toISOString(),
    };

    writeJson(profileKey, nextProfile);
    updateSetting('showNowPlaying', listeningActivity);
    updateSetting('showRecentlyPlayed', recentlyPlayed);
    window.dispatchEvent(new CustomEvent('wavvy_profile_updated', { detail: nextProfile }));
    setDisplayName(nextProfile.displayName);

    // Update via central profile manager with 30s debounce buffer
    if (user?.uid && updateUserProfile) {
      const profileUpdates = {
        displayName: nextProfile.displayName,
        bio: nextProfile.bio,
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

      pendingUpdatesRef.current = profileUpdates;

      if (pendingSyncTimerRef.current) {
        clearTimeout(pendingSyncTimerRef.current);
      }

      // 30-second quiet window before sending to Supabase
      pendingSyncTimerRef.current = setTimeout(() => {
        flushPendingSync();
      }, 30000);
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

  const handleToggleRecentlyPlayed = (newVal) => {
    setRecentlyPlayed(newVal);
    updateSetting('showRecentlyPlayed', newVal);
    const nextProfile = readJson(profileKey, {});
    nextProfile.privacy = { ...(nextProfile.privacy || {}), recentlyPlayed: newVal };
    writeJson(profileKey, nextProfile);
  };

  const handlePhotoUpload = () => {
    if (isGuest) {
      setShowPhotoAccountHint(true);
      return;
    }
    photoInputRef.current?.click();
  };

  const handleGuestSignIn = () => {
    setShowGuestSigninPrompt(false);
    if (openSignInModal) {
      openSignInModal();
    } else {
      logout();
    }
  };

  const handlePhotoChange = (e) => {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('image/')) {
      setSaveStatus('Please select a valid image file');
      window.setTimeout(() => setSaveStatus(''), 2500);
      return;
    }

    const reader = new FileReader();
    reader.onload = (loadEvent) => {
      const img = new Image();
      img.onload = () => {
        const MAX_DIM = 256;
        let { width, height } = img;

        if (width > height) {
          if (width > MAX_DIM) {
            height = Math.round((height * MAX_DIM) / width);
            width = MAX_DIM;
          }
        } else {
          if (height > MAX_DIM) {
            width = Math.round((width * MAX_DIM) / height);
            height = MAX_DIM;
          }
        }

        const canvas = document.createElement('canvas');
        canvas.width = width;
        canvas.height = height;
        const ctx = canvas.getContext('2d');
        ctx.drawImage(img, 0, 0, width, height);

        // Compress avatar to JPEG 82% quality to keep size under ~30KB (avoiding localStorage 5MB quota)
        const compressedDataUrl = canvas.toDataURL('image/jpeg', 0.82);
        setLocalAvatarUrl(compressedDataUrl);
        setSaveStatus('Photo updated');
        window.setTimeout(() => setSaveStatus(''), 1800);
      };

      img.onerror = () => {
        setSaveStatus('Failed to load image');
        window.setTimeout(() => setSaveStatus(''), 2500);
      };

      img.src = loadEvent.target.result;
    };

    reader.onerror = () => {
      setSaveStatus('Failed to read image file');
      window.setTimeout(() => setSaveStatus(''), 2500);
    };

    reader.readAsDataURL(file);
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

          {isGuest && (
            <div className="guest-profile-banner">
              <div className="guest-banner-left">
                <div className="guest-banner-icon">
                  <span className="material-symbols-outlined">person</span>
                </div>
                <div className="guest-banner-text">
                  <span className="guest-banner-tag">Guest Mode</span>
                  <h3>Create your Wavvy profile</h3>
                  <p>Personalize your experience with a unique handle, bio, and cloud sync.</p>
                </div>
              </div>
              <button type="button" className="profile-primary-button guest-signin-btn" onClick={() => setShowGuestSigninPrompt(true)}>
                <span className="material-symbols-outlined" style={{ fontSize: '18px' }}>login</span>
                Get Started
              </button>
            </div>
          )}

          <div className="profile-public-layout">
            <div className="profile-photo-stack">
              <button 
                type="button" 
                className="profile-photo-button" 
                aria-label="Change profile photo" 
                onClick={handlePhotoUpload}
                disabled={!isGuest && !canChangePhoto}
                style={{ opacity: isGuest ? 0.85 : (canChangePhoto ? 1 : 0.6) }}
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
                disabled={!isGuest && !canChangePhoto}
              >
                Change Photo
              </button>
              {showPhotoAccountHint && (
                <small style={{ color: 'var(--color-primary)', fontSize: '11px', textAlign: 'center' }}>
                  Requires account
                </small>
              )}
              {!isGuest && !canChangePhoto && (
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
                    value={isGuest ? '' : username} 
                    placeholder={isGuest ? 'guest' : ''}
                    onChange={(event) => setUsername(event.target.value.replace(/[^a-zA-Z0-9_]/g, ''))}
                    disabled={isGuest || usernameLoading || !canChangeUsername}
                    maxLength={20}
                  />
                </div>
                {isGuest ? (
                  <small style={{ color: 'var(--color-on-surface-variant)' }}>Sign in to claim your @handle</small>
                ) : !canChangeUsername ? (
                  <small style={{ color: 'var(--color-text-dim)' }}>
                    Can change on {nextUsernameChangeDate}
                  </small>
                ) : (
                  <small>Your unique @handle for friends to find you</small>
                )}
              </label>

              <label>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span>Display Name</span>
                  {!isGuest && (
                    <span style={{ fontSize: '11px', color: 'var(--color-on-surface-variant)' }}>
                      {displayName.length}/32
                    </span>
                  )}
                </div>
                <input 
                  value={isGuest ? '' : displayName} 
                  placeholder={isGuest ? 'Guest' : 'Display name'}
                  onChange={(event) => setDisplayName(event.target.value.slice(0, 32))} 
                  disabled={isGuest}
                  maxLength={32}
                />
              </label>

              <label>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span>Bio</span>
                  {!isGuest && (
                    <span style={{ fontSize: '11px', color: 'var(--color-on-surface-variant)' }}>
                      {bio.length}/160
                    </span>
                  )}
                </div>
                <textarea
                  rows="3"
                  value={isGuest ? '' : bio}
                  onChange={(event) => setBio(event.target.value.slice(0, 160))}
                  disabled={isGuest}
                  maxLength={160}
                  style={{ resize: 'none' }}
                  placeholder={isGuest ? "Sign in to personalize your profile..." : "Tell the world about your taste in music..."}
                />
              </label>
            </div>
          </div>
        </section>

        <div className="profile-settings-grid">
          <section className="profile-stack">
            <div className="profile-section-heading">
              <h2>Cloud Storage</h2>
              <p>{isGuest ? 'Sign in with Google to enable cloud library backup.' : 'Manage your Google Drive connection and sync status.'}</p>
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
                  <p>{isGuest ? 'Sign in with Google to sync your library across devices.' : (driveConnected ? 'Connected via Google Drive' : 'Connect Google Drive to sync your library')}</p>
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
              </div>

              <div className="drive-actions-row">
                <p>
                  <span className="material-symbols-outlined" style={{ fontSize: '18px', color: isGuest ? 'inherit' : 'var(--color-primary)' }}>
                    {isGuest ? 'cloud_off' : 'cloud_done'}
                  </span>
                  Last synced: {isGuest ? 'Not synced yet' : lastSynced}
                </p>
                {!isGuest && (
                  <div className="drive-sync-badge">
                    <span className="drive-sync-indicator-dot" />
                    Auto-sync active
                  </div>
                )}
              </div>
            </div>

            <div className="profile-section-heading sessions-heading">
              <h2>Active Sessions</h2>
              <p>{isGuest ? 'Sign in to manage devices connected to your Wavvy account.' : 'Devices currently logged into your Wavvy account.'}</p>
            </div>

            <div className="profile-panel sessions-panel" style={{ overflow: 'visible' }}>
              {isGuest ? (
                <div className="session-row">
                  <span className="material-symbols-outlined">desktop_windows</span>
                  <div>
                    <h3>
                      Windows Workstation
                      <em>Current Session</em>
                    </h3>
                    <p>Local Guest Session</p>
                  </div>
                </div>
              ) : sessions.length === 0 ? (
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

            <div className={`profile-panel privacy-panel ${isGuest ? 'is-guest' : ''}`}>
              <div className="privacy-row">
                <div>
                  <h3>Public Listening Activity</h3>
                  <p>{isGuest ? 'Available when signed in with a Wavvy account.' : 'Allow friends to see what you\'re currently listening to.'}</p>
                </div>
                <ToggleSwitch 
                  checked={isGuest ? false : listeningActivity} 
                  onChange={() => !isGuest && setListeningActivity(!listeningActivity)} 
                  label="Public listening activity" 
                />
              </div>

              <div className="profile-divider" />

              <div className="privacy-row">
                <div>
                  <h3>Recently Played</h3>
                  <p>Display your recently played tracks on the Home and Player view.</p>
                </div>
                <ToggleSwitch 
                  checked={recentlyPlayed} 
                  onChange={() => handleToggleRecentlyPlayed(!recentlyPlayed)} 
                  label="Recently played" 
                />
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
          <button 
            type="button" 
            className="profile-save-button" 
            onClick={isGuest ? (openSignInModal || (() => setShowGuestSigninPrompt(true))) : handleSaveChanges}
            disabled={!isGuest && usernameLoading}
          >
            {isGuest ? 'Sign In with Google' : (saveStatus || 'Save Changes')}
          </button>
        </div>
      </div>

      {showGuestSigninPrompt && createPortal(
        <div className="profile-modal-overlay" onClick={() => setShowGuestSigninPrompt(false)}>
          <div className="profile-modal" onClick={e => e.stopPropagation()}>
            <h3>Sign In to Wavvy</h3>
            <p>Signing in unlocks your personalized profile, @handle, cloud backup, and library sync across devices.</p>
            <div className="profile-modal-actions">
              <button type="button" className="profile-secondary-button" onClick={() => setShowGuestSigninPrompt(false)}>
                Stay as Guest
              </button>
              <button type="button" className="profile-primary-button" onClick={handleGuestSignIn}>
                Go to Sign In
              </button>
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
                    logout();
                  } else if (id) {
                    handleRevokeSession(sessions.find(s => s.id === id));
                  }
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
