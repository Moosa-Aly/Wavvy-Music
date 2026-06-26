import { initializeApp } from 'firebase/app';
import { getAuth, setPersistence, browserLocalPersistence, GoogleAuthProvider } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

const firebaseConfig = {
  apiKey: "AIzaSyBcdFLTeuheH6nZotTRztna06jFKK8MvKM",
  authDomain: "wavvy-music-app-2026.firebaseapp.com",
  projectId: "wavvy-music-app-2026",
  storageBucket: "wavvy-music-app-2026.firebasestorage.app",
  messagingSenderId: "421681742261",
  appId: "1:421681742261:web:d4f69ac4633083db30d9fc"
};

const app = initializeApp(firebaseConfig);

export const auth = getAuth(app);
setPersistence(auth, browserLocalPersistence).catch(console.error);

export const googleProvider = new GoogleAuthProvider();
googleProvider.setCustomParameters({ prompt: 'select_account' });

export const db = getFirestore(app);
