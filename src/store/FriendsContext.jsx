import React, { createContext, useContext, useEffect, useState } from 'react';
import { AuthContext } from './AuthContext';
import { supabase } from '../utils/supabase';

export const FriendsContext = createContext();

export const FriendsProvider = ({ children }) => {
  const { user } = useContext(AuthContext);
  const [friends, setFriends] = useState([]);
  const [pendingRequests, setPendingRequests] = useState([]);
  const [sentRequests, setSentRequests] = useState([]);
  const [notifications, setNotifications] = useState([]);
  const [loading, setLoading] = useState(true);

  // Helper to fetch full profiles for a list of relationships (single batch query)
  const enrichWithProfiles = async (list, foreignKey, profileKey) => {
    if (!list || list.length === 0) return [];
    const ids = [...new Set(list.map(item => item[foreignKey]).filter(Boolean))];
    if (ids.length === 0) return list.map(item => ({ ...item, [profileKey]: null }));

    try {
      const { data: profiles } = await supabase
        .from('profiles')
        .select()
        .in('id', ids);

      const profileMap = new Map((profiles || []).map(p => [p.id, p]));
      return list.map(item => ({
        ...item,
        [profileKey]: profileMap.get(item[foreignKey]) || null
      }));
    } catch (error) {
      console.error('Error batch-fetching profiles:', error);
      return list.map(item => ({ ...item, [profileKey]: null }));
    }
  };

  // Listen for incoming friend requests
  useEffect(() => {
    if (!user?.uid) return;

    const fetchPending = async () => {
      const { data } = await supabase
        .from('friend_requests')
        .select()
        .eq('to_uid', user.uid)
        .eq('status', 'pending')
        .order('created_at', { ascending: false });

      if (data) {
        const enriched = await enrichWithProfiles(data, 'from_uid', 'senderProfile');
        setPendingRequests(enriched);
      }
    };

    fetchPending();

    const channel = supabase
      .channel(`pending-requests-${user.uid}`)
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'friend_requests',
        filter: `to_uid=eq.${user.uid}`
      }, () => {
        fetchPending();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [user?.uid]);

  // Listen for sent friend requests
  useEffect(() => {
    if (!user?.uid) return;

    const fetchSent = async () => {
      const { data } = await supabase
        .from('friend_requests')
        .select()
        .eq('from_uid', user.uid)
        .eq('status', 'pending')
        .order('created_at', { ascending: false });

      if (data) {
        const enriched = await enrichWithProfiles(data, 'to_uid', 'recipientProfile');
        setSentRequests(enriched);
      }
    };

    fetchSent();

    const channel = supabase
      .channel(`sent-requests-${user.uid}`)
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'friend_requests',
        filter: `from_uid=eq.${user.uid}`
      }, () => {
        fetchSent();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [user?.uid]);

  // Listen for friends list
  useEffect(() => {
    if (!user?.uid) return;

    const fetchFriends = async () => {
      const { data } = await supabase
        .from('friends')
        .select()
        .eq('user_id', user.uid)
        .order('created_at', { ascending: false });

      if (data) {
        const enriched = await enrichWithProfiles(data, 'friend_uid', 'profile');
        setFriends(enriched);
        setLoading(false);
      } else {
        setLoading(false);
      }
    };

    fetchFriends();

    const channel = supabase
      .channel(`friends-${user.uid}`)
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'friends',
        filter: `user_id=eq.${user.uid}`
      }, () => {
        fetchFriends();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [user?.uid]);

  // Listen for notifications
  useEffect(() => {
    if (!user?.uid) return;

    const fetchNotifications = async () => {
      const { data } = await supabase
        .from('notifications')
        .select()
        .eq('to_uid', user.uid)
        .order('created_at', { ascending: false });

      if (data) {
        setNotifications(data);
      }
    };

    fetchNotifications();

    const channel = supabase
      .channel(`notifications-${user.uid}`)
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'notifications',
        filter: `to_uid=eq.${user.uid}`
      }, () => {
        fetchNotifications();
      })
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [user?.uid]);

  // Search user by username
  const searchUserByUsername = async (username) => {
    try {
      const { data } = await supabase
        .from('profiles')
        .select()
        .eq('handle', username.toLowerCase())
        .maybeSingle();

      if (!data) return null;

      return {
        uid: data.id,
        ...data
      };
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
      // Check existing
      const { data: existing } = await supabase
        .from('friend_requests')
        .select()
        .eq('from_uid', user.uid)
        .eq('to_uid', toUid)
        .eq('status', 'pending');

      if (existing && existing.length > 0) {
        throw new Error('Friend request already sent');
      }

      // Check if already friends
      const { data: alreadyFriends } = await supabase
        .from('friends')
        .select()
        .eq('user_id', user.uid)
        .eq('friend_uid', toUid);

      if (alreadyFriends && alreadyFriends.length > 0) {
        throw new Error('Already friends');
      }

      // Create request
      await supabase.from('friend_requests').insert({
        from_uid: user.uid,
        to_uid: toUid,
        status: 'pending',
        created_at: new Date().toISOString()
      });

      // Create notification
      await supabase.from('notifications').insert({
        to_uid: toUid,
        from_uid: user.uid,
        type: 'friend_request',
        read: false,
        created_at: new Date().toISOString()
      });

      return true;
    } catch (error) {
      console.error('Error in sendFriendRequest:', error);
      throw error;
    }
  };

  // Accept friend request
  const acceptFriendRequest = async (requestId, fromUid) => {
    if (!user?.uid) return;

    try {
      await supabase
        .from('friend_requests')
        .update({ status: 'accepted' })
        .eq('id', requestId);

      await supabase.from('friends').insert({
        user_id: user.uid,
        friend_uid: fromUid,
        created_at: new Date().toISOString()
      });

      await supabase.from('friends').insert({
        user_id: fromUid,
        friend_uid: user.uid,
        created_at: new Date().toISOString()
      });

      await supabase.from('notifications').insert({
        to_uid: fromUid,
        from_uid: user.uid,
        type: 'friend_accepted',
        read: false,
        created_at: new Date().toISOString()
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
      await supabase
        .from('friend_requests')
        .delete()
        .eq('id', requestId);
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
      await supabase
        .from('friends')
        .delete()
        .eq('user_id', user.uid)
        .eq('friend_uid', friendUid);

      await supabase
        .from('friends')
        .delete()
        .eq('user_id', friendUid)
        .eq('friend_uid', user.uid);

      return true;
    } catch (error) {
      console.error('Error removing friend:', error);
      throw error;
    }
  };

  // Get friend profile
  const getFriendProfile = async (friendUid) => {
    try {
      const { data } = await supabase
        .from('profiles')
        .select()
        .eq('id', friendUid)
        .maybeSingle();

      if (data) {
        return {
          uid: data.id,
          ...data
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
      await supabase
        .from('notifications')
        .update({ read: true })
        .eq('id', notificationId);
    } catch (error) {
      console.error('Error marking notification as read:', error);
    }
  };

  // Send Together invite
  const sendTogetherInvite = async (toUid, roomCode) => {
    if (!user?.uid) return;

    try {
      await supabase.from('notifications').insert({
        to_uid: toUid,
        from_uid: user.uid,
        type: 'together_invite',
        data: { roomCode },
        read: false,
        created_at: new Date().toISOString()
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
