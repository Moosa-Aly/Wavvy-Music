import React, { createContext, useState, useEffect, useCallback, useRef } from 'react';
import { signInWithPopup, onAuthStateChanged, signOut, GoogleAuthProvider, updateProfile } from 'firebase/auth';
import { auth, googleProvider, db } from '../utils/firebase';
import { supabase } from '../utils/supabase';
import { doc, getDoc, setDoc } from 'firebase/firestore';

// Request Google Drive access
googleProvider.addScope('https://www.googleapis.com/auth/drive.file');

const PROFILE_CACHE_KEY = 'wavvy_user_profile_cache';

// ─── localStorage Cache Helpers ───────────────────────────────────────────────

const getCachedProfile = (uid) => {
  try {
    const raw = localStorage.getItem(PROFILE_CACHE_KEY);
    if (!raw) return null;
    const cached = JSON.parse(raw);
    if (cached && cached.uid === uid) return cached;
  } catch { /* ignore */ }
  return null;
};

const setCachedProfile = (profileObj) => {
  try {
    localStorage.setItem(PROFILE_CACHE_KEY, JSON.stringify(profileObj));
  } catch { /* ignore */ }
};

const clearCachedProfile = () => {
  localStorage.removeItem(PROFILE_CACHE_KEY);
};

// ─── Context ──────────────────────────────────────────────────────────────────

export const AuthContext = createContext();

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [hasSkippedAuth, setHasSkippedAuth] = useState(false);
  const [loading, setLoading] = useState(true);
  const [loginInProgress, setLoginInProgress] = useState(false);
  const mountedRef = useRef(true);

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

      // Immediately set user state from Firebase/Firestore (FAST)
      const freshUser = buildUserObj(firebaseUser.uid, firebaseUser, null, null, firestoreData);
      if (mountedRef.current) {
        setUser(freshUser);
        setCachedProfile(freshUser);
      }

      // 2. Fire-and-forget background sync to Supabase (so social features don't break)
      const newProfile = {
        id: firebaseUser.uid,
        display_name: firebaseUser.displayName || 'Guest',
        email: firebaseUser.email || null,
        handle: firestoreData?.handle || '',
        photo_url: firebaseUser.photoURL || null,
        avatar_url: firebaseUser.photoURL || null,
        status: 'online',
        last_active: new Date().toISOString(),
      };
      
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
    const dbUpdates = { id: currentUser.uid };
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
          // 🔄 SLOW PATH: New device — no cache
          // Set user immediately from Firebase Auth data (name + photo available)
          const firebaseBasicUser = buildUserObj(firebaseUser.uid, firebaseUser, null, null, null);
          if (mountedRef.current) {
            setUser(firebaseBasicUser);
            setCachedProfile(firebaseBasicUser);
            setHasSkippedAuth(true);
            localStorage.setItem('wavvy_skip_auth', 'true');
          }
          // Now try to enrich from Supabase (handle, bio, etc.) — shown during splash
          await syncProfileFromDB(firebaseUser);
          if (mountedRef.current) {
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
      const result = await signInWithPopup(auth, googleProvider);
      const credential = GoogleAuthProvider.credentialFromResult(result);
      if (credential) {
        localStorage.setItem('wavvy_drive_token', credential.accessToken);
      }
      // onAuthStateChanged handles profile loading
      setHasSkippedAuth(true);
      localStorage.setItem('wavvy_skip_auth', 'true');
    } catch (error) {
      if (error.code !== 'auth/popup-closed-by-user' && error.code !== 'auth/cancelled-popup-request') {
        console.error("Google Sign-In failed:", error);
      }
    } finally {
      setLoginInProgress(false);
    }
  };

  const getDriveToken = async () => {
    try {
      const cachedToken = localStorage.getItem('wavvy_drive_token');
      if (cachedToken) return cachedToken;
      const result = await signInWithPopup(auth, googleProvider);
      const credential = GoogleAuthProvider.credentialFromResult(result);
      if (credential) {
        localStorage.setItem('wavvy_drive_token', credential.accessToken);
        return credential.accessToken;
      }
    } catch (err) {
      console.error("Failed to get drive token", err);
    }
    return null;
  };

  const skipAuth = async () => {
    try { await signOut(auth); } catch { /* ignore */ }
    setUser(null);
    setHasSkippedAuth(true);
    localStorage.setItem('wavvy_skip_auth', 'true');
  };

  const logout = async () => {
    window.dispatchEvent(new CustomEvent('user-logout'));
    try { await signOut(auth); } catch { /* ignore */ }
    setUser(null);
    setHasSkippedAuth(false);
    setLoading(false);
    // NOTE: Do NOT clear profile cache here!
    // Cache is UID-keyed — if same user re-logs in, FAST PATH uses it instantly.
    // If a different user logs in, getCachedProfile(uid) won't match and returns null.
    localStorage.removeItem('wavvy_skip_auth');
    localStorage.removeItem('wavvy_drive_token');
  };

  return (
    <AuthContext.Provider value={{
      user, hasSkippedAuth, loading,
      loginWithGoogle, skipAuth, logout,
      getDriveToken, refreshProfile, updateUserProfile,
    }}>
      {children}
    </AuthContext.Provider>
  );
};
