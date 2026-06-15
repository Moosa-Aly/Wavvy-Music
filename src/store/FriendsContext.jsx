import { createContext, useContext, useEffect, useState } from 'react';
import { AuthContext } from './AuthContext';
import { db } from '../utils/firebase';
import {
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
  updateDoc,
  deleteDoc,
  query,
  where,
  onSnapshot,
  orderBy,
  addDoc,
  serverTimestamp,
  arrayUnion,
  arrayRemove
} from 'firebase/firestore';

export const FriendsContext = createContext();

export const FriendsProvider = ({ children }) => {
  const { user } = useContext(AuthContext);
  const [friends, setFriends] = useState([]);
  const [pendingRequests, setPendingRequests] = useState([]);
  const [sentRequests, setSentRequests] = useState([]);
  const [notifications, setNotifications] = useState([]);
  const [loading, setLoading] = useState(true);

  // Listen for incoming friend requests
  useEffect(() => {
    if (!user?.uid) return;

    console.log('Setting up listener for incoming friend requests for user:', user.uid);

    const requestsQuery = query(
      collection(db, 'friendRequests'),
      where('toUid', '==', user.uid),
      where('status', '==', 'pending')
    );

    const unsubscribe = onSnapshot(requestsQuery, async (snapshot) => {
      console.log('[DEBUG] Pending requests snapshot received');
      console.log('[DEBUG] Snapshot size:', snapshot.docs.length);
      console.log('[DEBUG] Snapshot metadata:', snapshot.metadata);

      const requests = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));

      console.log('[DEBUG] Raw pending requests:', JSON.stringify(requests, null, 2));
      console.log('[DEBUG] Number of raw requests:', requests.length);

      if (requests.length === 0) {
        console.log('[DEBUG] No pending requests found in Firestore');
      }

      // Fetch sender profiles for each request
      const profilePromises = requests.map(async (request) => {
        try {
          console.log('[DEBUG] Fetching profile for sender:', request.fromUid);
          const senderDoc = await getDoc(doc(db, 'users', request.fromUid));
          if (senderDoc.exists()) {
            const profile = senderDoc.data();
            console.log('[DEBUG] Sender profile found for', request.fromUid, ':', profile.displayName || profile.handle);
            return {
              ...request,
              senderProfile: profile
            };
          } else {
            console.log('[DEBUG] Sender profile not found for:', request.fromUid, '- user may not have completed profile setup');
            return {
              ...request,
              senderProfile: null
            };
          }
        } catch (error) {
          console.error('[DEBUG] Error fetching sender profile for', request.fromUid, ':', error);
          return {
            ...request,
            senderProfile: null
          };
        }
      });
      
      const requestsWithProfiles = (await Promise.all(profilePromises)).sort((a, b) => {
        // Sort by timestamp if available, otherwise by document ID
        if (a.timestamp && b.timestamp) {
          return b.timestamp.toDate() - a.timestamp.toDate();
        }
        return b.id.localeCompare(a.id);
      });

      console.log('[DEBUG] Pending requests after profile fetching:', JSON.stringify(requestsWithProfiles.map(r => ({
        id: r.id,
        fromUid: r.fromUid,
        hasProfile: !!r.senderProfile,
        displayName: r.senderProfile?.displayName || 'Unknown'
      })), null, 2));
      console.log('[DEBUG] Final pending requests count:', requestsWithProfiles.length);
      console.log('[DEBUG] Calling setPendingRequests with', requestsWithProfiles.length, 'requests');
      setPendingRequests(requestsWithProfiles);
    }, (error) => {
      console.error('[DEBUG] Error listening for pending requests:', error);
      console.error('[DEBUG] Error code:', error.code);
      console.error('[DEBUG] Error message:', error.message);
      if (error.code === 'failed-precondition') {
        console.error('[DEBUG] This error typically means a Firestore index is missing. Create a composite index on friendRequests collection for toUid and status fields.');
      }
    });

    return () => unsubscribe();
  }, [user?.uid]);

  // Listen for sent friend requests
  useEffect(() => {
    if (!user?.uid) return;

    console.log('[DEBUG] Setting up listener for sent friend requests');
    console.log('[DEBUG] Current user UID:', user.uid);
    console.log('[DEBUG] Query filters: fromUid ==', user.uid, ', status == pending');

    const sentQuery = query(
      collection(db, 'friendRequests'),
      where('fromUid', '==', user.uid),
      where('status', '==', 'pending')
    );

    console.log('[DEBUG] Firestore query created for sent requests');

    const unsubscribe = onSnapshot(sentQuery, async (snapshot) => {
      console.log('[DEBUG] Sent requests snapshot received');
      console.log('[DEBUG] Snapshot size:', snapshot.docs.length);
      console.log('[DEBUG] Snapshot metadata:', snapshot.metadata);

      const requests = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));

      console.log('[DEBUG] Raw sent requests:', JSON.stringify(requests, null, 2));
      console.log('[DEBUG] Number of raw requests:', requests.length);

      if (requests.length === 0) {
        console.log('[DEBUG] No sent requests found in Firestore');
      }

      // Fetch recipient profiles for each request
      const profilePromises = requests.map(async (request) => {
        try {
          console.log('[DEBUG] Fetching profile for recipient:', request.toUid);
          const recipientDoc = await getDoc(doc(db, 'users', request.toUid));
          if (recipientDoc.exists()) {
            const profile = recipientDoc.data();
            console.log('[DEBUG] Recipient profile found for', request.toUid, ':', profile.displayName || profile.handle);
            return {
              ...request,
              recipientProfile: profile
            };
          } else {
            console.log('[DEBUG] Recipient profile not found for:', request.toUid, '- user may not have completed profile setup');
            // Return request without profile - UI will show "Unknown"
            return {
              ...request,
              recipientProfile: null
            };
          }
        } catch (error) {
          console.error('[DEBUG] Error fetching recipient profile for', request.toUid, ':', error);
          return {
            ...request,
            recipientProfile: null
          };
        }
      });
      
      const requestsWithProfiles = (await Promise.all(profilePromises)).sort((a, b) => {
        // Sort by timestamp if available, otherwise by document ID
        if (a.timestamp && b.timestamp) {
          return b.timestamp.toDate() - a.timestamp.toDate();
        }
        return b.id.localeCompare(a.id);
      });

      console.log('[DEBUG] Sent requests after profile fetching:', JSON.stringify(requestsWithProfiles.map(r => ({
        id: r.id,
        toUid: r.toUid,
        hasProfile: !!r.recipientProfile,
        displayName: r.recipientProfile?.displayName || 'Unknown'
      })), null, 2));
      console.log('[DEBUG] Final sent requests count:', requestsWithProfiles.length);
      console.log('[DEBUG] Calling setSentRequests with', requestsWithProfiles.length, 'requests');
      setSentRequests(requestsWithProfiles);
    }, (error) => {
      console.error('[DEBUG] Error listening for sent requests:', error);
      console.error('[DEBUG] Error code:', error.code);
      console.error('[DEBUG] Error message:', error.message);
      if (error.code === 'failed-precondition') {
        console.error('[DEBUG] This error typically means a Firestore index is missing. Create a composite index on friendRequests collection for fromUid and status fields.');
      }
    });

    console.log('[DEBUG] Sent requests listener setup complete');
    return () => {
      console.log('[DEBUG] Cleaning up sent requests listener');
      unsubscribe();
    };
  }, [user?.uid]);

  // Listen for friends list
  useEffect(() => {
    if (!user?.uid) return;

    const friendsQuery = query(
      collection(db, 'friends'),
      where('userUid', '==', user.uid),
      orderBy('since', 'desc')
    );

    const profileListeners = [];

    const unsubscribe = onSnapshot(friendsQuery, (snapshot) => {
      const friendsList = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      
      // Clean up old profile listeners
      profileListeners.forEach(unsub => unsub());
      profileListeners.length = 0;

      // Set up real-time listeners for each friend's profile
      friendsList.forEach(friend => {
        const profileUnsub = onSnapshot(doc(db, 'users', friend.friendUid), (profileDoc) => {
          if (profileDoc.exists()) {
            setFriends(prevFriends => {
              const updatedFriends = prevFriends.map(f => 
                f.friendUid === friend.friendUid 
                  ? { ...f, profile: profileDoc.data() }
                  : f
              );
              return updatedFriends;
            });
          }
        });
        profileListeners.push(profileUnsub);
      });

      // Initialize friends with existing data
      const fetchProfiles = async () => {
        const friendsWithProfiles = await Promise.all(
          friendsList.map(async (friend) => {
            const friendDoc = await getDoc(doc(db, 'users', friend.friendUid));
            if (friendDoc.exists()) {
              return {
                ...friend,
                profile: friendDoc.data()
              };
            }
            return friend;
          })
        );
        setFriends(friendsWithProfiles);
        setLoading(false);
      };

      fetchProfiles();
    }, (error) => {
      console.error('Error listening for friends:', error);
      setLoading(false);
    });

    return () => {
      unsubscribe();
      profileListeners.forEach(unsub => unsub());
    };
  }, [user?.uid]);

  // Listen for notifications
  useEffect(() => {
    if (!user?.uid) return;

    const notificationsQuery = query(
      collection(db, 'notifications'),
      where('toUid', '==', user.uid),
      orderBy('timestamp', 'desc')
    );

    const unsubscribe = onSnapshot(notificationsQuery, (snapshot) => {
      const notifs = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data()
      }));
      setNotifications(notifs);
    }, (error) => {
      console.error('Error listening for notifications:', error);
    });

    return () => unsubscribe();
  }, [user?.uid]);

  // Search user by username
  const searchUserByUsername = async (username) => {
    try {
      console.log('Searching for user with username:', username);
      const usersQuery = query(
        collection(db, 'users'),
        where('handle', '==', username.toLowerCase())
      );
      const snapshot = await getDocs(usersQuery);

      if (snapshot.empty) {
        console.log('No user found with username:', username);
        return null;
      }

      const userDoc = snapshot.docs[0];
      const result = {
        uid: userDoc.id,
        ...userDoc.data()
      };
      console.log('User found:', result.uid, 'handle:', result.handle);
      return result;
    } catch (error) {
      console.error('Error searching user:', error);
      return null;
    }
  };

  // Send friend request
  const sendFriendRequest = async (toUid) => {
    if (!user?.uid) return;
    if (toUid === user.uid) {
      throw new Error('You cannot add yourself as a friend');
    }

    try {
      console.log('[DEBUG] ===== Starting sendFriendRequest =====');
      console.log('[DEBUG] From UID:', user.uid);
      console.log('[DEBUG] To UID:', toUid);

      // Check if pending request already exists
      console.log('[DEBUG] Checking for existing pending request...');
      const existingQuery = query(
        collection(db, 'friendRequests'),
        where('fromUid', '==', user.uid),
        where('toUid', '==', toUid),
        where('status', '==', 'pending')
      );
      const existingSnapshot = await getDocs(existingQuery);
      console.log('[DEBUG] Existing requests found:', existingSnapshot.size);

      if (!existingSnapshot.empty) {
        console.log('[DEBUG] Friend request already exists');
        throw new Error('Friend request already sent');
      }

      // Check if already friends
      console.log('[DEBUG] Checking if already friends...');
      const friendsQuery = query(
        collection(db, 'friends'),
        where('userUid', '==', user.uid),
        where('friendUid', '==', toUid)
      );
      const friendsSnapshot = await getDocs(friendsQuery);
      console.log('[DEBUG] Existing friendship found:', !friendsSnapshot.empty);

      if (!friendsSnapshot.empty) {
        console.log('[DEBUG] Already friends');
        throw new Error('Already friends');
      }

      // Create friend request
      console.log('[DEBUG] Creating new friend request in Firestore...');
      const requestRef = await addDoc(collection(db, 'friendRequests'), {
        fromUid: user.uid,
        toUid: toUid,
        status: 'pending',
        timestamp: serverTimestamp()
      });

      console.log('[DEBUG] Friend request created with ID:', requestRef.id);
      console.log('[DEBUG] Request document path:', requestRef.path);

      // Verify the request was created
      console.log('[DEBUG] Verifying request was created in Firestore...');
      const createdRequest = await getDoc(requestRef);
      console.log('[DEBUG] Request exists in Firestore:', createdRequest.exists());
      if (createdRequest.exists()) {
        const requestData = createdRequest.data();
        console.log('[DEBUG] Request data:', JSON.stringify(requestData, null, 2));
        console.log('[DEBUG] Request fromUid matches current user:', requestData.fromUid === user.uid);
        console.log('[DEBUG] Request toUid matches target:', requestData.toUid === toUid);
        console.log('[DEBUG] Request status:', requestData.status);
      } else {
        console.error('[DEBUG] ERROR: Request was not created in Firestore!');
      }

      // Create notification
      console.log('[DEBUG] Creating notification for recipient...');
      const notificationRef = await addDoc(collection(db, 'notifications'), {
        toUid: toUid,
        fromUid: user.uid,
        type: 'friend_request',
        read: false,
        timestamp: serverTimestamp()
      });

      console.log('[DEBUG] Notification created with ID:', notificationRef.id, 'for user:', toUid);
      console.log('[DEBUG] ===== sendFriendRequest completed successfully =====');
      console.log('[DEBUG] The sent requests listener should now detect this new request');

      return true;
    } catch (error) {
      console.error('[DEBUG] ERROR in sendFriendRequest:', error);
      console.error('[DEBUG] Error code:', error.code);
      console.error('[DEBUG] Error message:', error.message);
      console.error('[DEBUG] ===== sendFriendRequest failed =====');
      throw error;
    }
  };

  // Accept friend request
  const acceptFriendRequest = async (requestId, fromUid) => {
    if (!user?.uid) return;

    try {
      // Update request status
      await updateDoc(doc(db, 'friendRequests', requestId), {
        status: 'accepted'
      });

      // Add to friends list for both users
      await setDoc(doc(db, 'friends', `${user.uid}_${fromUid}`), {
        userUid: user.uid,
        friendUid: fromUid,
        since: serverTimestamp()
      });

      await setDoc(doc(db, 'friends', `${fromUid}_${user.uid}`), {
        userUid: fromUid,
        friendUid: user.uid,
        since: serverTimestamp()
      });

      // Send notification
      await addDoc(collection(db, 'notifications'), {
        toUid: fromUid,
        fromUid: user.uid,
        type: 'friend_accepted',
        read: false,
        timestamp: serverTimestamp()
      });

      return true;
    } catch (error) {
      console.error('Error accepting friend request:', error);
      throw error;
    }
  };

  // Decline friend request
  const declineFriendRequest = async (requestId) => {
    try {
      await deleteDoc(doc(db, 'friendRequests', requestId));
      return true;
    } catch (error) {
      console.error('Error declining friend request:', error);
      throw error;
    }
  };

  // Remove friend
  const removeFriend = async (friendUid) => {
    if (!user?.uid) return;

    try {
      await deleteDoc(doc(db, 'friends', `${user.uid}_${friendUid}`));
      await deleteDoc(doc(db, 'friends', `${friendUid}_${user.uid}`));
      return true;
    } catch (error) {
      console.error('Error removing friend:', error);
      throw error;
    }
  };

  // Get friend profile
  const getFriendProfile = async (friendUid) => {
    try {
      const friendDoc = await getDoc(doc(db, 'users', friendUid));
      if (friendDoc.exists()) {
        return {
          uid: friendDoc.id,
          ...friendDoc.data()
        };
      }
      return null;
    } catch (error) {
      console.error('Error getting friend profile:', error);
      return null;
    }
  };

  // Mark notification as read
  const markNotificationRead = async (notificationId) => {
    try {
      await updateDoc(doc(db, 'notifications', notificationId), {
        read: true
      });
    } catch (error) {
      console.error('Error marking notification as read:', error);
    }
  };

  // Send Together invite
  const sendTogetherInvite = async (toUid, roomCode) => {
    if (!user?.uid) return;

    try {
      await addDoc(collection(db, 'notifications'), {
        toUid: toUid,
        fromUid: user.uid,
        type: 'together_invite',
        data: { roomCode },
        read: false,
        timestamp: serverTimestamp()
      });
      return true;
    } catch (error) {
      console.error('Error sending Together invite:', error);
      throw error;
    }
  };

  const value = {
    friends,
    pendingRequests,
    sentRequests,
    notifications,
    loading,
    searchUserByUsername,
    sendFriendRequest,
    acceptFriendRequest,
    declineFriendRequest,
    removeFriend,
    getFriendProfile,
    markNotificationRead,
    sendTogetherInvite
  };

  return (
    <FriendsContext.Provider value={value}>
      {children}
    </FriendsContext.Provider>
  );
};

export const useFriends = () => useContext(FriendsContext);
