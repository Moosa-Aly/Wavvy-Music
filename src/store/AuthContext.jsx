import React, { createContext, useState, useEffect, useCallback, useRef } from 'react';
import { signInWithPopup, signInWithCredential, onAuthStateChanged, signOut, GoogleAuthProvider, updateProfile } from 'firebase/auth';
import { auth, googleProvider, db } from '../utils/firebase';
import { supabase } from '../utils/supabase';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import {
  cacheDriveQuota,
  persistDriveAccessToken,
  requestGoogleDriveToken,
  DRIVE_FILE_SCOPE,
} from '../utils/googleDriveAuth';

// Request Google Drive access
googleProvider.addScope('https://www.googleapis.com/auth/drive.file');

const PROFILE_CACHE_KEY = 'wavvy_user_profile_cache';

// ─── localStorage Cache Helpers ───────────────────────────────────────────────

const getCachedProfile = (uid) => {
  if (!uid) return null;
  try {
    const raw = localStorage.getItem(`${PROFILE_CACHE_KEY}_${uid}`);
    if (raw) {
      const cached = JSON.parse(raw);
      if (cached && cached.uid === uid) return cached;
    }
    // Fallback to legacy key if exists
    const legacyRaw = localStorage.getItem(PROFILE_CACHE_KEY);
    if (legacyRaw) {
      const legacyCached = JSON.parse(legacyRaw);
      if (legacyCached && legacyCached.uid === uid) return legacyCached;
    }
  } catch { /* ignore */ }
  return null;
};

const setCachedProfile = (profileObj) => {
  try {
    if (profileObj?.uid) {
      localStorage.setItem(`${PROFILE_CACHE_KEY}_${profileObj.uid}`, JSON.stringify(profileObj));
    }
  } catch { /* ignore */ }
};

const clearCachedProfile = (uid) => {
  if (uid) {
    localStorage.removeItem(`${PROFILE_CACHE_KEY}_${uid}`);
  }
  localStorage.removeItem(PROFILE_CACHE_KEY);
};

// ─── Supabase Auth Bridge ─────────────────────────────────────────────────

const ensureSupabaseAuth = async (googleIdToken, googleAccessToken, firebaseUser) => {
  try {
    const { data: sessionData } = await supabase.auth.getSession();
    if (sessionData?.session) return sessionData.session;

    let token = googleIdToken;
    if (!token && firebaseUser?.getIdToken) {
      try {
        token = await firebaseUser.getIdToken();
      } catch (e) {
        console.warn('Could not get idToken from firebaseUser:', e);
      }
    }
    if (!token && auth.currentUser?.getIdToken) {
      try {
        token = await auth.currentUser.getIdToken();
      } catch (e) {
        console.warn('Could not get idToken from auth.currentUser:', e);
      }
    }
    if (!token) return null;

    const { data, error } = await supabase.auth.signInWithIdToken({
      provider: 'google',
      token,
      access_token: googleAccessToken || undefined,
    });
    if (error) {
      console.warn('Supabase Auth sign-in failed:', error.message);
      return null;
    }
    console.log('✅ Supabase Auth session established');
    return data?.session;
  } catch (e) {
    console.error('Supabase Auth bridge error:', e);
    return null;
  }
};

// ─── Context ──────────────────────────────────────────────────────────────────

export const AuthContext = createContext();

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [hasSkippedAuth, setHasSkippedAuth] = useState(false);
  const [loading, setLoading] = useState(true);
  const [loginInProgress, setLoginInProgress] = useState(false);
  const [isSignInModalOpen, setIsSignInModalOpen] = useState(false);
  const mountedRef = useRef(true);
  const driveTokenPromiseRef = useRef(null);

  const openSignInModal = useCallback(() => setIsSignInModalOpen(true), []);
  const closeSignInModal = useCallback(() => {
    setIsSignInModalOpen(false);
    setLoginInProgress(false);
    if (window.wavvyElectron?.cancelLogin) {
      window.wavvyElectron.cancelLogin().catch(() => {});
    }
  }, []);

  const cancelLogin = useCallback(async () => {
    setLoginInProgress(false);
    if (window.wavvyElectron?.cancelLogin) {
      try {
        await window.wavvyElectron.cancelLogin();
      } catch {}
    }
  }, []);

  useEffect(() => {
    mountedRef.current = true;
    return () => { mountedRef.current = false; };
  }, []);

  // Build a normalized user object from any combination of sources
  const buildUserObj = useCallback((uid, firebaseData, dbData, cachedData, firestoreData) => ({
    uid,
    displayName: dbData?.display_name || cachedData?.displayName || firebaseData?.displayName || 'Guest',
    email: firebaseData?.email || cachedData?.email || '',
    photoURL: dbData?.avatar_url || dbData?.photo_url || cachedData?.photoURL || firebaseData?.photoURL || null,
    handle: firestoreData?.handle || dbData?.handle || cachedData?.handle || '',
    bio: dbData?.bio || cachedData?.bio || '',
    usernameLastChanged: dbData?.username_last_changed || cachedData?.usernameLastChanged || null,
    profilePhotoLastChanged: dbData?.profile_photo_last_changed || cachedData?.profilePhotoLastChanged || null,
  }), []);

  // ─── Background Supabase Sync ─────────────────────────────────────────────

  const syncProfileFromDB = useCallback(async (firebaseUser) => {
    try {
      // 1. Fetch from Firestore (100% Source of Truth for Login/Auth)
      let firestoreData = null;
      try {
        const userDocRef = doc(db, 'users', firebaseUser.uid);
        const userDocSnap = await getDoc(userDocRef);
        if (userDocSnap.exists()) {
          firestoreData = userDocSnap.data();
        } else {
          // Initialize empty handle in Firestore for new users
          firestoreData = { handle: '' };
          await setDoc(userDocRef, firestoreData);
        }
      } catch (err) {
        console.error("Firestore fetch error:", err);
      }

      // 2. Ensure Supabase Auth session is active and fetch profile
      let dbData = null;
      try {
        await ensureSupabaseAuth(null, null, firebaseUser);
        const { data, error } = await supabase
          .from('profiles')
          .select('*')
          .eq('id', firebaseUser.uid)
          .maybeSingle();
        if (error) {
          console.warn("Supabase profile fetch error in syncProfileFromDB:", error.message);
        } else {
          dbData = data;
        }
      } catch (err) {
        console.error("Supabase profile fetch exception:", err);
      }

      // Immediately set user state from Firebase/Firestore/Supabase
      const freshUser = buildUserObj(firebaseUser.uid, firebaseUser, dbData, null, firestoreData);
      if (mountedRef.current) {
        setUser(freshUser);
        setCachedProfile(freshUser);
      }

      // 3. Fire-and-forget background sync to Supabase (so social features don't break)
      const { data: sessionData } = await supabase.auth.getSession();
      const supabaseUid = sessionData?.session?.user?.id || null;

      const newProfile = {
        id: firebaseUser.uid,
        display_name: dbData?.display_name || firebaseUser.displayName || 'Guest',
        email: firebaseUser.email || null,
        handle: firestoreData?.handle || dbData?.handle || '',
        photo_url: dbData?.photo_url || firebaseUser.photoURL || null,
        avatar_url: dbData?.avatar_url || firebaseUser.photoURL || null,
        status: 'online',
        last_active: new Date().toISOString(),
      };
      if (dbData?.bio !== undefined && dbData?.bio !== null) {
        newProfile.bio = dbData.bio;
      }
      if (supabaseUid) {
        newProfile.supabase_uid = supabaseUid;
      }
      
      // We don't await this so it doesn't block login
      supabase.from('profiles').upsert(newProfile).then(({ error }) => {
        if (error) {
          console.error("Supabase profile sync error in syncProfileFromDB:", error.message, error.details);
        }
      });

    } catch (e) {
      console.error("Error syncing profile from DB:", e);
      // ALWAYS set user from Firebase — never leave user as null after login
      const fallbackUser = buildUserObj(firebaseUser.uid, firebaseUser, null, null, null);
      if (mountedRef.current) {
        setUser(fallbackUser);
        setCachedProfile(fallbackUser);
      }
    }
  }, [buildUserObj]);

  // ─── Public: Central Profile Update ───────────────────────────────────────
  // Call this from ProfileSetup, ProfileSettings, etc.
  // Updates Firebase Auth + localStorage Cache + Supabase (all three at once)

  const updateUserProfile = useCallback(async (updates) => {
    const currentUser = auth.currentUser;
    if (!currentUser) return;

    // 1. Update Firebase Auth native fields (displayName, photoURL)
    //    These sync across ALL devices automatically via Firebase
    const fbUpdates = {};
    if (updates.displayName !== undefined) fbUpdates.displayName = updates.displayName;
    if (updates.photoURL !== undefined) fbUpdates.photoURL = updates.photoURL;
    if (Object.keys(fbUpdates).length > 0) {
      try {
        await updateProfile(currentUser, fbUpdates);
      } catch (e) {
        console.error("Firebase updateProfile error:", e);
      }
    }

    // 2. Update local state + cache immediately (instant UI update)
    setUser(prev => {
      const updated = { ...prev, ...updates };
      setCachedProfile(updated);
      return updated;
    });

    // 3. Update Firestore (Primary Source of Truth for Handle)
    if (updates.handle !== undefined) {
      try {
        const userDocRef = doc(db, 'users', currentUser.uid);
        await setDoc(userDocRef, { handle: updates.handle }, { merge: true });
      } catch (e) {
        console.error("Firestore handle update error:", e);
      }
    }

    // 4. Sync to Supabase (upsert — creates row if missing, updates if exists)
    const { data: sessionData } = await supabase.auth.getSession();
    const supabaseUid = sessionData?.session?.user?.id || null;

    const dbUpdates = { id: currentUser.uid };
    if (supabaseUid) dbUpdates.supabase_uid = supabaseUid;
    if (updates.displayName !== undefined) dbUpdates.display_name = updates.displayName;
    if (updates.handle !== undefined) dbUpdates.handle = updates.handle;
    if (updates.bio !== undefined) dbUpdates.bio = updates.bio;
    if (updates.photoURL !== undefined) {
      dbUpdates.avatar_url = updates.photoURL;
      dbUpdates.photo_url = updates.photoURL;
    }
    if (updates.usernameLastChanged !== undefined) dbUpdates.username_last_changed = updates.usernameLastChanged;
    if (updates.profilePhotoLastChanged !== undefined) dbUpdates.profile_photo_last_changed = updates.profilePhotoLastChanged;

    try {
      // Always include required display info so if this acts as an insert, it's not empty
      if (!dbUpdates.display_name && currentUser.displayName) dbUpdates.display_name = currentUser.displayName;
      if (!dbUpdates.email && currentUser.email) dbUpdates.email = currentUser.email;
      if (!dbUpdates.avatar_url && currentUser.photoURL) {
        dbUpdates.avatar_url = currentUser.photoURL;
        dbUpdates.photo_url = currentUser.photoURL;
      }
      
      const { error } = await supabase.from('profiles').upsert(dbUpdates);
      if (error) {
        console.error("Supabase profile upsert error in updateUserProfile:", error.message, error.details);
      }
    } catch (e) {
      console.error("Exception upserting Supabase profile:", e);
    }
  }, []);

  // ─── Public: Re-fetch from Supabase ───────────────────────────────────────

  const refreshProfile = useCallback(async () => {
    const currentUser = auth.currentUser;
    if (currentUser) {
      await syncProfileFromDB(currentUser);
    }
  }, [syncProfileFromDB]);

  // ─── Auth State Listener ──────────────────────────────────────────────────

  useEffect(() => {
    const skipped = localStorage.getItem('wavvy_skip_auth');
    if (skipped === 'true') {
      setHasSkippedAuth(true);
    }

    const unsubscribe = onAuthStateChanged(auth, async (firebaseUser) => {
      if (firebaseUser) {
        const cached = getCachedProfile(firebaseUser.uid);

        if (cached) {
          // ⚡ FAST PATH: Cache hit — instant login, zero network delay
          // Also merge latest Firebase Auth data (displayName/photoURL may have changed)
          const mergedUser = {
            ...cached,
            displayName: firebaseUser.displayName || cached.displayName,
            email: firebaseUser.email || cached.email,
            photoURL: cached.photoURL || firebaseUser.photoURL,
          };
          if (mountedRef.current) {
            setUser(mergedUser);
            setCachedProfile(mergedUser);
            setHasSkippedAuth(true);
            localStorage.setItem('wavvy_skip_auth', 'true');
            setLoading(false);
          }
          // Background sync to keep cache & Supabase fresh
          syncProfileFromDB(firebaseUser);

        } else {
          // 🔄 SLOW PATH: Fresh login / no cache
          setLoading(true);
          // Wait for profile to load from DB before revealing main UI
          await syncProfileFromDB(firebaseUser);
          if (mountedRef.current) {
            setHasSkippedAuth(true);
            localStorage.setItem('wavvy_skip_auth', 'true');
            setLoading(false);
          }
        }
      } else {
        if (mountedRef.current) {
          setUser(null);
          setLoading(false);
        }
      }
    });

    return () => unsubscribe();
  }, [syncProfileFromDB, buildUserObj]);

  // ─── Login / Logout / Skip ────────────────────────────────────────────────

  const loginWithGoogle = async () => {
    if (loginInProgress) return;
    setLoginInProgress(true);
    try {
      if (window.wavvyElectron?.loginWithBrowser) {
        // ── 🌐 SYSTEM BROWSER OAUTH (Electron Desktop) ──
        const result = await window.wavvyElectron.loginWithBrowser();
        if (!result.success) {
          throw new Error(result.error || 'Google Sign-In failed');
        }

        const credential = GoogleAuthProvider.credential(result.id_token, result.access_token);
        const userCredential = await signInWithCredential(auth, credential);

        persistDriveAccessToken(result.access_token, result.expires_in || 3600);
        cacheDriveQuota(result.access_token);
        if (result.refresh_token) {
          // Electron encrypts refresh_token natively via safeStorage (DPAPI).
          // Only fallback to localStorage on web builds.
          if (!window.wavvyElectron) {
            localStorage.setItem('wavvy_google_refresh_token', result.refresh_token);
          } else {
            localStorage.removeItem('wavvy_google_refresh_token');
          }
        }

        const session = await ensureSupabaseAuth(result.id_token, result.access_token, userCredential.user);
        if (session?.user?.id && auth.currentUser) {
          await supabase.from('profiles').update({ supabase_uid: session.user.id }).eq('id', auth.currentUser.uid);
        }
      } else {
        // ── 📱 WEB POPUP FLOW (Fallback for non-Electron web browsers) ──
        const result = await signInWithPopup(auth, googleProvider);
        const credential = GoogleAuthProvider.credentialFromResult(result);
        if (credential) {
          persistDriveAccessToken(credential.accessToken, 3600);
          cacheDriveQuota(credential.accessToken);
          // Establish Supabase Auth session with Google idToken
          const session = await ensureSupabaseAuth(credential.idToken, credential.accessToken, result.user);
          if (session?.user?.id && auth.currentUser) {
            await supabase.from('profiles').update({ supabase_uid: session.user.id }).eq('id', auth.currentUser.uid);
          }
        }
      }

      if (auth.currentUser) {
        await syncProfileFromDB(auth.currentUser);
      }
      setHasSkippedAuth(true);
      localStorage.setItem('wavvy_skip_auth', 'true');
    } catch (error) {
      if (
        error?.code !== 'auth/popup-closed-by-user' &&
        error?.code !== 'auth/cancelled-popup-request' &&
        error?.message !== 'Sign-in cancelled'
      ) {
        console.error("Google Sign-In failed:", error);
      }
    } finally {
      setLoginInProgress(false);
    }
  };

  const getDriveToken = async (force = false, allowPopup = true) => {
    try {
      const cachedToken = localStorage.getItem('wavvy_drive_token');
      const expiresAt = localStorage.getItem('wavvy_drive_token_expires_at');
      const isExpired = expiresAt ? Date.now() > (Number(expiresAt) - 60000) : !cachedToken;

      if (!force && cachedToken && !isExpired) {
        return cachedToken;
      }

      if (driveTokenPromiseRef.current) {
        return await driveTokenPromiseRef.current;
      }

      const email = auth.currentUser?.email || user?.email || '';

      driveTokenPromiseRef.current = (async () => {
        try {
          const persistFromGis = (response) => {
            persistDriveAccessToken(response.access_token, Number(response.expires_in) || 3600);
            cacheDriveQuota(response.access_token);
            return response.access_token;
          };

          // 0. High priority silent refresh: Refresh Token via Electron loopback engine
          const storedRefreshToken = localStorage.getItem('wavvy_google_refresh_token');
          if (window.wavvyElectron?.refreshGoogleToken) {
            try {
              const refreshed = await window.wavvyElectron.refreshGoogleToken(storedRefreshToken || undefined);
              if (refreshed?.success && refreshed.access_token) {
                return persistFromGis(refreshed);
              }
            } catch (e) {
              console.warn('Silent refresh_token failed, falling back to GIS/Popup:', e);
            }
          }

          // Silent path: reuse the existing Google session (no account picker).
          // Firebase Auth persistence is independent of Drive access tokens (~1h TTL).
          try {
            const silent = await requestGoogleDriveToken({ email, prompt: 'none' });
            if (silent?.access_token) return persistFromGis(silent);
          } catch {
            /* interaction required or GIS unavailable */
          }

          if (!allowPopup) return null;

          // Interactive GIS with login hint — still skips "Choose an account" when possible.
          try {
            const interactive = await requestGoogleDriveToken({ email, prompt: '' });
            if (interactive?.access_token) return persistFromGis(interactive);
          } catch {
            /* fall through to Firebase popup */
          }

          const refreshProvider = new GoogleAuthProvider();
          refreshProvider.addScope(DRIVE_FILE_SCOPE);
          if (email) {
            refreshProvider.setCustomParameters({ login_hint: email });
          }

          const result = await signInWithPopup(auth, refreshProvider);
          const credential = GoogleAuthProvider.credentialFromResult(result);
          if (credential?.accessToken) {
            persistDriveAccessToken(credential.accessToken, 3600);
            cacheDriveQuota(credential.accessToken);
            if (credential.idToken) {
              ensureSupabaseAuth(credential.idToken, credential.accessToken, result.user).catch(() => {});
            }
            return credential.accessToken;
          }
          return null;
        } finally {
          driveTokenPromiseRef.current = null;
        }
      })();

      return await driveTokenPromiseRef.current;
    } catch (err) {
      if (err.code !== 'auth/popup-closed-by-user' && err.code !== 'auth/cancelled-popup-request') {
        console.error("Failed to get drive token", err);
      }
    }
    return null;
  };

  const getDriveTokenRef = useRef(getDriveToken);
  getDriveTokenRef.current = getDriveToken;

  useEffect(() => {
    if (!user?.uid) return undefined;
    getDriveTokenRef.current(false, false).catch(() => {});
    return undefined;
  }, [user?.uid]);

  const skipAuth = async () => {
    try { await supabase.auth.signOut(); } catch { /* ignore */ }
    try { await signOut(auth); } catch { /* ignore */ }
    setUser(null);
    setHasSkippedAuth(true);
    localStorage.setItem('wavvy_skip_auth', 'true');
  };

  const logout = async () => {
    window.dispatchEvent(new CustomEvent('user-logout'));
    if (window.wavvyElectron?.clearSecureToken) {
      window.wavvyElectron.clearSecureToken().catch(() => {});
    }
    try { await supabase.auth.signOut(); } catch { /* ignore */ }
    try { await signOut(auth); } catch { /* ignore */ }
    setUser(null);
    setHasSkippedAuth(false);
    setLoading(false);
    clearCachedProfile();
    localStorage.removeItem('wavvy_skip_auth');
    localStorage.removeItem('wavvy_drive_token');
    localStorage.removeItem('wavvy_drive_token_expires_at');
    localStorage.removeItem('wavvy_google_refresh_token');
    localStorage.removeItem('wavvy_profile_settings');
    localStorage.removeItem('wavvy_profile_completed');
    localStorage.removeItem('wavvy_drive_quota');
    localStorage.removeItem('wavvy_active_sessions');
    localStorage.removeItem('wavvy_current_session_id');
    localStorage.removeItem('wavvy_downloaded_drive_tracks');
  };

  return (
    <AuthContext.Provider value={{
      user, hasSkippedAuth, loading, loginInProgress,
      loginWithGoogle, cancelLogin, skipAuth, logout,
      getDriveToken, refreshProfile, updateUserProfile,
      isSignInModalOpen, openSignInModal, closeSignInModal,
    }}>
      {children}
    </AuthContext.Provider>
  );
};
