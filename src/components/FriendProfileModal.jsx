import { useState, useRef, useEffect } from 'react';
import { createPortal } from 'react-dom';
import MusicTasteMatch from './MusicTasteMatch';
import './FriendProfileModal.css';

const FriendProfileModal = ({ isOpen, onClose, friend, onInviteTogether, onRemoveFriend }) => {
  const [showScrollIndicator, setShowScrollIndicator] = useState(false);
  const modalRef = useRef(null);

  useEffect(() => {
    if (isOpen && modalRef.current) {
      const checkScroll = () => {
        if (!modalRef.current) return;
        const { scrollTop, scrollHeight, clientHeight } = modalRef.current;
        setShowScrollIndicator(scrollHeight > clientHeight && scrollTop < scrollHeight - clientHeight - 20);
      };
      
      // Small delay to allow content (like MusicTasteMatch) to render and calculate height
      setTimeout(checkScroll, 100);
      window.addEventListener('resize', checkScroll);
      return () => window.removeEventListener('resize', checkScroll);
    }
  }, [isOpen, friend]);

  const handleScroll = () => {
    if (!modalRef.current) return;
    const { scrollTop, scrollHeight, clientHeight } = modalRef.current;
    setShowScrollIndicator(scrollTop < scrollHeight - clientHeight - 20);
  };

  if (!isOpen) return null;

  const getListeningStatus = (friend) => {
    if (!friend.profile?.is_listening || !friend.profile?.current_track) return null;
    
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

  return createPortal(
    <div className="friend-profile-modal-overlay" onClick={onClose}>
      <div 
        className="friend-profile-modal" 
        onClick={(e) => e.stopPropagation()}
        ref={modalRef}
        onScroll={handleScroll}
      >
        <button className="modal-close" onClick={onClose}>
          <span className="material-symbols-outlined">close</span>
        </button>
        
        <div className="modal-header">
          <div className="modal-avatar-wrapper">
            <img 
              src={friend.profile?.avatar_url || '/stitch-profile-avatar-small.png'} 
              alt={friend.profile?.display_name}
              referrerPolicy="no-referrer"
            />
          </div>
          <div className="modal-header-info">
            <h2>@{friend.profile?.handle}</h2>
            <span className="modal-display-name">{friend.profile?.display_name}</span>
            <div className="friend-since-badge">
              <span className="material-symbols-outlined">auto_awesome</span>
              Friends since {new Date(friend.since?.toDate?.() || friend.since).toLocaleDateString(undefined, { month: 'short', year: 'numeric' })}
            </div>
          </div>
        </div>

        <div className="modal-body">
          {friend.profile?.bio && (
            <div className="modal-section">
              <h3>Bio</h3>
              <p>{friend.profile.bio}</p>
            </div>
          )}

          {getListeningStatus(friend) && (
            <div className="modal-section">
              <h3>Currently Listening</h3>
              <div className="now-playing">
                <span className="material-symbols-outlined">music_note</span>
                <span>{getListeningStatus(friend)}</span>
              </div>
            </div>
          )}

          <MusicTasteMatch friend={friend} />
        </div>

        <div className="modal-footer">
          <button 
            className="modal-primary-button"
            onClick={() => {
              onInviteTogether(friend.friendUid);
              onClose();
            }}
          >
            <span className="material-symbols-outlined">headphones</span>
            Invite to Together
          </button>
          <button 
            className="modal-danger-button"
            onClick={() => {
              onRemoveFriend(friend.friendUid);
              onClose();
            }}
          >
            <span className="material-symbols-outlined">person_remove</span>
            Remove Friend
          </button>
        </div>

        {showScrollIndicator && (
          <div className="scroll-indicator-wrapper">
            <div className="scroll-indicator">
              <span className="material-symbols-outlined">expand_more</span>
            </div>
          </div>
        )}
      </div>
    </div>,
    document.body
  );
};

export default FriendProfileModal;
