import React, { createContext, useState, useEffect } from 'react';
import { signInWithPopup, onAuthStateChanged, signOut, GoogleAuthProvider } from 'firebase/auth';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { auth, googleProvider, db } from '../utils/firebase';

// Request Google Drive access
googleProvider.addScope('https://www.googleapis.com/auth/drive.file');

export const AuthContext = createContext();

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [hasSkippedAuth, setHasSkippedAuth] = useState(false);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Check local storage for skip flag
    const skipped = localStorage.getItem('wavvy_skip_auth');
    if (skipped === 'true') {
      setHasSkippedAuth(true);
    }

    // Listen for real Firebase auth state changes
    const unsubscribe = onAuthStateChanged(auth, async (firebaseUser) => {
      if (firebaseUser) {
        try {
          const userRef = doc(db, 'users', firebaseUser.uid);
          const userDoc = await getDoc(userRef);
          let profileData = {};
          
          if (!userDoc.exists()) {
            profileData = {
              displayName: firebaseUser.displayName || 'Guest',
              email: firebaseUser.email,
              photoURL: firebaseUser.photoURL || null,
              handle: '',
              createdAt: new Date().toISOString(),
              usernameLastChanged: null,
              profilePhotoLastChanged: null
            };
            await setDoc(userRef, profileData, { merge: true });
          } else {
            profileData = userDoc.data();
          }

          setUser({
            uid: firebaseUser.uid,
            displayName: profileData.displayName || firebaseUser.displayName,
            email: firebaseUser.email,
            photoURL: profileData.avatarUrl || profileData.photoURL || firebaseUser.photoURL,
            handle: profileData.handle || '',
            bio: profileData.bio || '',
            usernameLastChanged: profileData.usernameLastChanged || null,
            profilePhotoLastChanged: profileData.profilePhotoLastChanged || null
          });
        } catch (e) {
          console.error("Error fetching user profile:", e);
          setUser({
            uid: firebaseUser.uid,
            displayName: firebaseUser.displayName,
            email: firebaseUser.email,
            photoURL: firebaseUser.photoURL
          });
        }
        setHasSkippedAuth(true);
        localStorage.setItem('wavvy_skip_auth', 'true');
      } else {
        setUser(null);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, []);

  const [loginInProgress, setLoginInProgress] = useState(false);

  const loginWithGoogle = async () => {
    if (loginInProgress) return;
    setLoginInProgress(true);
    try {
      const result = await signInWithPopup(auth, googleProvider);
      const credential = GoogleAuthProvider.credentialFromResult(result);
      if (credential) {
        localStorage.setItem('wavvy_drive_token', credential.accessToken);
      }
      
      const firebaseUser = result.user;
      
      try {
        const userRef = doc(db, 'users', firebaseUser.uid);
        const userDoc = await getDoc(userRef);
        let profileData = {};
        
        if (!userDoc.exists()) {
          profileData = {
            displayName: firebaseUser.displayName || 'Guest',
            email: firebaseUser.email,
            photoURL: firebaseUser.photoURL || null,
            handle: '',
            createdAt: new Date().toISOString(),
            usernameLastChanged: null,
            profilePhotoLastChanged: null
          };
          await setDoc(userRef, profileData, { merge: true });
        } else {
          profileData = userDoc.data();
        }

        setUser({
          uid: firebaseUser.uid,
          displayName: profileData.displayName || firebaseUser.displayName,
          email: firebaseUser.email,
          photoURL: profileData.avatarUrl || profileData.photoURL || firebaseUser.photoURL,
          handle: profileData.handle || '',
          bio: profileData.bio || '',
          usernameLastChanged: profileData.usernameLastChanged || null,
          profilePhotoLastChanged: profileData.profilePhotoLastChanged || null
        });
      } catch (e) {
        console.error("Error setting user profile on login:", e);
        setUser({
          uid: firebaseUser.uid,
          displayName: firebaseUser.displayName,
          email: firebaseUser.email,
          photoURL: firebaseUser.photoURL
        });
      }

      setHasSkippedAuth(true);
      localStorage.setItem('wavvy_skip_auth', 'true');
    } catch (error) {
      console.error("Google Sign-In failed:", error);
    } finally {
      setLoginInProgress(false);
    }
  };

  const getDriveToken = async () => {
    try {
      // Return cached token if we have one
      const cachedToken = localStorage.getItem('wavvy_drive_token');
      if (cachedToken) {
        return cachedToken;
      }

      // If no token, prompt to get a fresh one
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
    try {
      await signOut(auth);
    } catch (error) {
      console.error("Sign out failed during skip:", error);
    }
    setUser(null);
    setHasSkippedAuth(true);
    localStorage.setItem('wavvy_skip_auth', 'true');
  };

  const logout = async () => {
    // Notify app to fade out audio or do cleanup before actually destroying the token
    window.dispatchEvent(new CustomEvent('user-logout'));
    
    try {
      await signOut(auth);
    } catch (error) {
      console.error("Logout failed:", error);
    }
    setUser(null);
    setHasSkippedAuth(false);
    localStorage.removeItem('wavvy_skip_auth');
    localStorage.removeItem('wavvy_drive_token');
  };

  return (
    <AuthContext.Provider value={{ user, hasSkippedAuth, loading, loginWithGoogle, skipAuth, logout, getDriveToken }}>
      {children}
    </AuthContext.Provider>
  );
};
