import { useContext, useState } from 'react';
import { AuthContext } from '../store/AuthContext';
import { AudioContext } from '../store/AudioContext';
import { useFriends } from '../store/FriendsContext';
import { useAppSettings } from '../store/AppSettingsContext';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import ConfirmModal from '../components/ConfirmModal';
import FriendProfileModal from '../components/FriendProfileModal';
import FriendActivityFeed from '../components/FriendActivityFeed';
import './Friends.css';

const Friends = () => {
  const { user } = useContext(AuthContext);
  const { roomCode, joinRoom } = useContext(AudioContext);
  const { settings } = useAppSettings();
  const {
    friends,
    pendingRequests,
    sentRequests,
    searchUserByUsername,
    sendFriendRequest,
    acceptFriendRequest,
    declineFriendRequest,
    removeFriend,
    sendTogetherInvite
  } = useFriends();

  const [searchQuery, setSearchQuery] = useState('');
  const [searchResult, setSearchResult] = useState(null);
  const [searchError, setSearchError] = useState('');
  const [selectedFriend, setSelectedFriend] = useState(null);
  const [activeTab, setActiveTab] = useState('friends'); // 'friends', 'requests', 'sent'
  const [showDebug, setShowDebug] = useState(false);
  const [showRemoveModal, setShowRemoveModal] = useState(false);
  const [friendToRemove, setFriendToRemove] = useState(null);
  const [showTogetherModal, setShowTogetherModal] = useState(false);
  const [inviteMessage, setInviteMessage] = useState('');

  const handleSearch = async () => {
    if (!searchQuery.trim()) return;

    setSearchError('');
    setSearchResult(null);

    const result = await searchUserByUsername(searchQuery.trim());

    if (!result) {
      setSearchError('User not found');
    } else if (result.uid === user?.uid) {
      setSearchError("That's you!");
    } else {
      // Check if already friends
      const alreadyFriends = friends.some(f => f.friendUid === result.uid);
      const alreadySent = sentRequests.some(r => r.toUid === result.uid);

      // Always show the search result, but track the state
      setSearchResult({
        ...result,
        alreadyFriends,
        alreadySent
      });

      if (alreadyFriends) {
        setSearchError('Already friends');
      } else if (alreadySent) {
        setSearchError('Friend request already sent');
      }
    }
  };

  const handleSendRequest = async () => {
    if (!searchResult) return;

    try {
      console.log('Sending friend request to user:', searchResult.uid, searchResult.handle);
      await sendFriendRequest(searchResult.uid);
      setSearchResult(null);
      setSearchQuery('');
      setSearchError('Friend request sent!');
    } catch (error) {
      console.error('Error in handleSendRequest:', error);
      setSearchError(error.message);
    }
  };

  const handleAcceptRequest = async (requestId, fromUid) => {
    try {
      await acceptFriendRequest(requestId, fromUid);
    } catch (error) {
      console.error('Error accepting request:', error);
    }
  };

  const handleDeclineRequest = async (requestId) => {
    try {
      await declineFriendRequest(requestId);
    } catch (error) {
      console.error('Error declining request:', error);
    }
  };

  const handleRemoveFriend = async (friendUid) => {
    setFriendToRemove(friendUid);
    setShowRemoveModal(true);
  };

  const confirmRemoveFriend = async () => {
    try {
      await removeFriend(friendToRemove);
      if (selectedFriend?.uid === friendToRemove) {
        setSelectedFriend(null);
      }
      setShowRemoveModal(false);
      setFriendToRemove(null);
    } catch (error) {
      console.error('Error removing friend:', error);
    }
  };

  const handleTogetherInvite = async (friendUid) => {
    if (!roomCode) {
      setInviteMessage('Please create a Together room first');
      setShowTogetherModal(true);
      return;
    }

    try {
      await sendTogetherInvite(friendUid, roomCode);
      setInviteMessage('Together invite sent!');
      setShowTogetherModal(true);
    } catch (error) {
      console.error('Error sending invite:', error);
      setInviteMessage('Failed to send invite');
      setShowTogetherModal(true);
    }
  };

  const getListeningStatus = (friend) => {
    if (!friend.profile?.is_listening || !friend.profile?.current_track || !settings.showNowPlaying) {
      return null;
    }
    // Check if the last update was more than 5 minutes ago
    if (friend.profile.last_updated) {
      const lastUpdated = new Date(friend.profile.last_updated).getTime();
      const now = Date.now();
      if (now - lastUpdated > 5 * 60 * 1000) {
        return null;
      }
    }
    return friend.profile.current_track;
  };

  return (
    <div className="view-container friends-view">
      <WavvyCornerBrand />
      <div className="friends-content">
        <header className="friends-header">
          <span className="friends-eyebrow">Social</span>
          <h1>Friends</h1>
          <p>Connect with friends and listen together.</p>
        </header>

        {/* Add Friend Section */}
        <section className="friends-section">
          <div className="add-friend-card">
            <h2>Add Friend</h2>
            <div className="search-input-wrapper">
              <span className="search-prefix">@</span>
              <input
                type="text"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value.replace(/[^a-zA-Z0-9_]/g, ''))}
                placeholder="username"
                onKeyDown={(e) => e.key === 'Enter' && handleSearch()}
                maxLength={20}
              />
              <button className="search-button" onClick={handleSearch}>
                <span className="material-symbols-outlined">search</span>
              </button>
            </div>
            
            {searchError && <p className="search-error">{searchError}</p>}
            
            {searchResult && (
              <div className="search-result-card">
                <img
                  src={searchResult.avatar_url || '/stitch-profile-avatar-small.png'}
                  alt={searchResult.display_name}
                  referrerPolicy="no-referrer"
                />
                <div className="search-result-info">
                  <strong>@{searchResult.handle}</strong>
                  <span>{searchResult.display_name}</span>
                </div>
                {searchResult.alreadyFriends ? (
                  <button className="add-friend-button" disabled style={{ opacity: 0.5, cursor: 'not-allowed' }}>
                    <span className="material-symbols-outlined">check</span>
                    Already Friends
                  </button>
                ) : searchResult.alreadySent ? (
                  <button className="add-friend-button" disabled style={{ opacity: 0.5, cursor: 'not-allowed' }}>
                    <span className="material-symbols-outlined">send</span>
                    Request Sent
                  </button>
                ) : (
                  <button className="add-friend-button" onClick={handleSendRequest}>
                    <span className="material-symbols-outlined">person_add</span>
                    Add Friend
                  </button>
                )}
              </div>
            )}
          </div>
        </section>


        {/* Friend Activity Feed */}
        <section className="friends-section">
          <FriendActivityFeed />
        </section>

        {/* Tabs */}
        <div className="friends-tabs">
          <button
            className={`friends-tab ${activeTab === 'friends' ? 'active' : ''}`}
            onClick={() => setActiveTab('friends')}
          >
            <span className="material-symbols-outlined">group</span>
            Friends ({friends.length})
          </button>
          <button
            className={`friends-tab ${activeTab === 'requests' ? 'active' : ''}`}
            onClick={() => setActiveTab('requests')}
          >
            <span className="material-symbols-outlined">person_add</span>
            Requests ({pendingRequests.length})
          </button>
          <button
            className={`friends-tab ${activeTab === 'sent' ? 'active' : ''}`}
            onClick={() => setActiveTab('sent')}
          >
            <span className="material-symbols-outlined">send</span>
            Sent ({sentRequests.length})
          </button>
        </div>

        {/* Friends List */}
        {activeTab === 'friends' && (
          <section className="friends-section">
            {friends.length === 0 ? (
              <div className="empty-state">
                <span className="material-symbols-outlined">group_add</span>
                <p>No friends yet. Add friends by username to get started!</p>
              </div>
            ) : (
              <div className="friends-list">
                {friends.map((friend) => (
                  <div key={friend.id} className="friend-card">
                    <img 
                      src={friend.profile?.avatar_url || '/stitch-profile-avatar-small.png'} 
                      alt={friend.profile?.display_name}
                      referrerPolicy="no-referrer"
                      onClick={() => setSelectedFriend(friend)}
                    />
                    <div className="friend-info">
                      <strong>@{friend.profile?.handle}</strong>
                      <span>{friend.profile?.display_name}</span>
                      {getListeningStatus(friend) && (
                        <div className="listening-status">
                          <div className="listening-status-icon">
                            <span className="material-symbols-outlined">equalizer</span>
                          </div>
                          <div className="listening-status-text">
                            <span className="listening-label">Listening to</span>
                            <span className="listening-track">{getListeningStatus(friend)}</span>
                          </div>
                          <div className="listening-status-indicator">
                            <span className="listening-dot"></span>
                          </div>
                        </div>
                      )}
                    </div>
                    <div className="friend-actions">
                      <button 
                        className="friend-action-button together-button"
                        onClick={() => handleTogetherInvite(friend.friendUid)}
                        title="Invite to Together"
                      >
                        <span className="material-symbols-outlined">headphones</span>
                      </button>
                      <button 
                        className="friend-action-button remove-button"
                        onClick={() => handleRemoveFriend(friend.friendUid)}
                        title="Remove friend"
                      >
                        <span className="material-symbols-outlined">person_remove</span>
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>
        )}

        {/* Pending Requests */}
        {activeTab === 'requests' && (
          <section className="friends-section">
            {pendingRequests.length === 0 ? (
              <div className="empty-state">
                <span className="material-symbols-outlined">inbox</span>
                <p>No pending friend requests.</p>
              </div>
            ) : (
              <div className="friends-list">
                {pendingRequests.map((request) => (
                  <div key={request.id} className="friend-card request-card">
                    <img
                      src={request.senderProfile?.avatar_url || '/stitch-profile-avatar-small.png'}
                      alt={request.senderProfile?.display_name || 'User'}
                      referrerPolicy="no-referrer"
                    />
                    <div className="friend-info">
                      <strong>@{request.senderProfile?.handle || 'Unknown'}</strong>
                      <span>
                        {request.senderProfile?.display_name || 'Unknown User'}
                        {!request.senderProfile && (
                          <small style={{ display: 'block', color: 'var(--color-primary)', marginTop: '4px' }}>
                            (Sender hasn't completed profile setup)
                          </small>
                        )}
                      </span>
                    </div>
                    <div className="request-actions">
                      <button
                        className="accept-button"
                        onClick={() => handleAcceptRequest(request.id, request.fromUid)}
                      >
                        <span className="material-symbols-outlined">check</span>
                        Accept
                      </button>
                      <button
                        className="decline-button"
                        onClick={() => handleDeclineRequest(request.id)}
                      >
                        <span className="material-symbols-outlined">close</span>
                        Decline
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>
        )}

        {/* Sent Requests */}
        {activeTab === 'sent' && (
          <section className="friends-section">
            {sentRequests.length === 0 ? (
              <div className="empty-state">
                <span className="material-symbols-outlined">send</span>
                <p>No sent friend requests.</p>
              </div>
            ) : (
              <div className="friends-list">
                {sentRequests.map((request) => (
                  <div key={request.id} className="friend-card request-card">
                    <img
                      src={request.recipientProfile?.avatar_url || '/stitch-profile-avatar-small.png'}
                      alt={request.recipientProfile?.display_name || 'User'}
                      referrerPolicy="no-referrer"
                    />
                    <div className="friend-info">
                      <strong>@{request.recipientProfile?.handle || 'Unknown'}</strong>
                      <span>
                        {request.recipientProfile?.display_name || 'Unknown User'}
                        {!request.recipientProfile && (
                          <small style={{ display: 'block', color: 'var(--color-primary)', marginTop: '4px' }}>
                            (Recipient hasn't completed profile setup)
                          </small>
                        )}
                      </span>
                    </div>
                    <div className="request-actions">
                      <button
                        className="decline-button"
                        onClick={() => handleDeclineRequest(request.id)}
                      >
                        <span className="material-symbols-outlined">close</span>
                        Cancel
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>
        )}

        <FriendProfileModal
          isOpen={!!selectedFriend}
          onClose={() => setSelectedFriend(null)}
          friend={selectedFriend}
          onInviteTogether={handleTogetherInvite}
          onRemoveFriend={handleRemoveFriend}
        />
      </div>

      <ConfirmModal
        isOpen={showRemoveModal}
        onClose={() => {
          setShowRemoveModal(false);
          setFriendToRemove(null);
        }}
        onConfirm={confirmRemoveFriend}
        title="Remove Friend"
        message="Are you sure you want to remove this friend? This action cannot be undone."
        confirmText="Remove Friend"
        cancelText="Cancel"
      />

      <ConfirmModal
        isOpen={showTogetherModal}
        onClose={() => {
          setShowTogetherModal(false);
          setInviteMessage('');
        }}
        onConfirm={() => {
          setShowTogetherModal(false);
          setInviteMessage('');
        }}
        title="Together Room"
        message={inviteMessage}
        confirmText="OK"
        cancelText=""
      />
    </div>
  );
};

export default Friends;
