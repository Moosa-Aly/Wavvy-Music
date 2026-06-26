import { useState, useEffect } from 'react';
import { useFriends } from '../store/FriendsContext';
import { supabase } from '../utils/supabase';
import './FriendActivityFeed.css';

const FriendActivityFeed = () => {
  const { friends } = useFriends();
  const [activities, setActivities] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (friends.length === 0) {
      setLoading(false);
      return;
    }

    const friendUids = friends.map(f => f.friendUid);
    
    const fetchActivities = async () => {
      const { data } = await supabase
        .from('activities')
        .select()
        .in('user_id', friendUids)
        .order('created_at', { ascending: false })
        .limit(20);

      if (data) {
        // Enrich activities with friend profile info
        const enrichedActivities = data.map(activity => {
          const friend = friends.find(f => f.friendUid === activity.user_id);
          return {
            ...activity,
            friendProfile: friend?.profile
          };
        });

        setActivities(enrichedActivities);
      }
      setLoading(false);
    };

    fetchActivities();

    const channel = supabase
      .channel('activities-feed')
      .on('postgres_changes', {
        event: '*',
        schema: 'public',
        table: 'activities'
      }, (payload) => {
        if (payload.new && friendUids.includes(payload.new.user_id)) {
          fetchActivities();
        }
      })
      .subscribe();

    return () => supabase.removeChannel(channel);
  }, [friends]);

  const getActivityIcon = (type) => {
    switch (type) {
      case 'song_added':
        return 'music_note';
      case 'milestone_unlocked':
        return 'military_tech';
      case 'goal_completed':
        return 'emoji_events';
      case 'genre_discovered':
        return 'category';
      case 'artist_discovered':
        return 'person';
      default:
        return 'activity';
    }
  };

  const getActivityMessage = (activity) => {
    const friendName = activity.friendProfile?.displayName || activity.friendProfile?.handle || 'A friend';
    
    switch (activity.type) {
      case 'song_added':
        return `${friendName} added a new song to their library`;
      case 'milestone_unlocked':
        return `${friendName} unlocked the "${activity.milestone_name}" milestone`;
      case 'goal_completed':
        return `${friendName} completed their listening goal`;
      case 'genre_discovered':
        return `${friendName} discovered the ${activity.genre} genre`;
      case 'artist_discovered':
        return `${friendName} discovered ${activity.artist_name}`;
      default:
        return `${friendName} was active`;
    }
  };

  const formatTime = (timestamp) => {
    if (!timestamp) return '';
    const date = new Date(timestamp);
    const now = new Date();
    const diffMs = now - date;
    const diffMins = Math.floor(diffMs / 60000);
    const diffHours = Math.floor(diffMs / 3600000);
    const diffDays = Math.floor(diffMs / 86400000);

    if (diffMins < 1) return 'Just now';
    if (diffMins < 60) return `${diffMins}m ago`;
    if (diffHours < 24) return `${diffHours}h ago`;
    if (diffDays < 7) return `${diffDays}d ago`;
    return date.toLocaleDateString();
  };

  if (loading) {
    return null;
  }

  if (activities.length === 0) {
    return null;
  }

  return (
    <div className="friend-activity-feed">
      <h3>
        <span className="material-symbols-outlined">feed</span>
        Friend Activity
      </h3>

      <div className="activity-list">
        {activities.map((activity) => (
          <div key={activity.id} className="activity-item">
            <div className="activity-avatar">
              <img
                src={activity.friendProfile?.photoURL || activity.friendProfile?.avatar_url || '/stitch-profile-avatar-small.png'}
                alt={activity.friendProfile?.displayName}
                referrerPolicy="no-referrer"
              />
            </div>
            <div className="activity-content">
              <div className="activity-header">
                <div className="activity-icon">
                  <span className="material-symbols-outlined">
                    {getActivityIcon(activity.type)}
                  </span>
                </div>
                <span className="activity-message">
                  {getActivityMessage(activity)}
                </span>
              </div>
              <span className="activity-time">
                {formatTime(activity.created_at || activity.timestamp)}
              </span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

export default FriendActivityFeed;
