import { useContext, useEffect, useState } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useFriends } from '../store/FriendsContext';
import { AudioContext } from '../store/AudioContext';
import './NotificationToast.css';

const NotificationToast = () => {
  const { user } = useContext(AuthContext);
  const { notifications, markNotificationRead } = useFriends();
  const { joinRoom } = useContext(AudioContext);
  const [visibleNotification, setVisibleNotification] = useState(null);
  const [unreadCount, setUnreadCount] = useState(0);

  useEffect(() => {
    if (!user?.uid) return;

    const unread = notifications.filter(n => !n.read && n.toUid === user.uid);
    setUnreadCount(unread.length);

    // Show the most recent unread notification
    if (unread.length > 0 && !visibleNotification) {
      const latest = unread[0];
      setVisibleNotification(latest);
      
      // Auto-dismiss after 5 seconds
      setTimeout(() => {
        markNotificationRead(latest.id);
        setVisibleNotification(null);
      }, 5000);
    }
  }, [notifications, user?.uid, visibleNotification, markNotificationRead]);

  const handleDismiss = () => {
    if (visibleNotification) {
      markNotificationRead(visibleNotification.id);
      setVisibleNotification(null);
    }
  };

  const handleTogetherInvite = async () => {
    if (visibleNotification?.type === 'together_invite' && visibleNotification.data?.roomCode) {
      try {
        await joinRoom(visibleNotification.data.roomCode);
        handleDismiss();
      } catch (error) {
        console.error('Error joining room:', error);
      }
    }
  };

  if (!visibleNotification) return null;

  const getNotificationContent = () => {
    switch (visibleNotification.type) {
      case 'friend_request':
        return {
          icon: 'person_add',
          title: 'New Friend Request',
          message: 'Someone wants to be your friend!',
          action: null
        };
      case 'friend_accepted':
        return {
          icon: 'check_circle',
          title: 'Friend Request Accepted',
          message: 'Your friend request was accepted!',
          action: null
        };
      case 'together_invite':
        return {
          icon: 'headphones',
          title: 'Together Invite',
          message: `You're invited to join a listening room!`,
          action: 'Join Room'
        };
      default:
        return {
          icon: 'notifications',
          title: 'Notification',
          message: 'You have a new notification',
          action: null
        };
    }
  };

  const content = getNotificationContent();

  return (
    <div className="notification-toast">
      <div className="notification-content">
        <span className="material-symbols-outlined notification-icon">{content.icon}</span>
        <div className="notification-text">
          <strong>{content.title}</strong>
          <span>{content.message}</span>
        </div>
        <button className="notification-dismiss" onClick={handleDismiss}>
          <span className="material-symbols-outlined">close</span>
        </button>
      </div>
      {content.action && (
        <button className="notification-action" onClick={handleTogetherInvite}>
          {content.action}
        </button>
      )}
    </div>
  );
};

export default NotificationToast;
