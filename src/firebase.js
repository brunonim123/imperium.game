import { initializeApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import {
  getFirestore,
  initializeFirestore,
  persistentLocalCache,
  persistentMultipleTabManager
} from 'firebase/firestore';

const firebaseConfig = {
  apiKey: "AIzaSyDkLQ5cFMpeviz1-kR5ZKdl59PfXByJYas",
  authDomain: "imperiumgame-c45a6.firebaseapp.com",
  projectId: "imperiumgame-c45a6",
  storageBucket: "imperiumgame-c45a6.firebasestorage.app",
  messagingSenderId: "454420281444",
  appId: "1:454420281444:web:4f1134c1f906cd99f78771",
  measurementId: "G-RJGJB1NLST"
};

const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);

// Keep a local Firestore cache so previously loaded world data remains available
// during temporary connection loss. Pending writes sync when the connection returns.
let firestore;
try {
  firestore = initializeFirestore(app, {
    localCache: persistentLocalCache({
      tabManager: persistentMultipleTabManager()
    })
  });
} catch (error) {
  // Fall back to the standard in-memory cache if IndexedDB is unavailable
  // (for example, in some private-browsing or restricted browser contexts).
  firestore = getFirestore(app);
}
export const db = firestore;
