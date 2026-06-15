import { useState, useEffect } from 'react';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { doc, getDoc, setDoc, updateDoc, arrayUnion, arrayRemove, onSnapshot, serverTimestamp } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './MusicWishlist.css';

const MusicWishlist = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const [wishlist, setWishlist] = useState([]);
  const [newItem, setNewItem] = useState('');
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!user) return;

    const fetchWishlist = async () => {
      setLoading(true);
      try {
        const wishlistDoc = await getDoc(doc(db, 'users', user.uid, 'wishlist', 'items'));
        if (wishlistDoc.exists()) {
          setWishlist(wishlistDoc.data().items || []);
        } else {
          setWishlist([]);
        }
      } catch (error) {
        console.error('Error fetching wishlist:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchWishlist();

    // Set up real-time listener
    const unsubscribe = onSnapshot(doc(db, 'users', user.uid, 'wishlist', 'items'), (doc) => {
      if (doc.exists()) {
        setWishlist(doc.data().items || []);
      } else {
        setWishlist([]);
      }
      setLoading(false);
    });

    return () => unsubscribe();
  }, [user]);

  const addItem = async (e) => {
    e.preventDefault();
    if (!newItem.trim() || !user) return;

    try {
      const newItemObj = {
        id: Date.now().toString(),
        name: newItem.trim(),
        type: 'song', // Could be 'song' or 'artist'
        added: false,
        createdAt: serverTimestamp()
      };

      await setDoc(doc(db, 'users', user.uid, 'wishlist', 'items'), {
        items: arrayUnion(newItemObj),
        updatedAt: serverTimestamp()
      }, { merge: true });

      setNewItem('');
    } catch (error) {
      console.error('Error adding item to wishlist:', error);
    }
  };

  const removeItem = async (itemId) => {
    if (!user) return;

    try {
      const itemToRemove = wishlist.find(item => item.id === itemId);
      if (itemToRemove) {
        await updateDoc(doc(db, 'users', user.uid, 'wishlist', 'items'), {
          items: arrayRemove(itemToRemove),
          updatedAt: serverTimestamp()
        });
      }
    } catch (error) {
      console.error('Error removing item from wishlist:', error);
    }
  };

  const markAsAdded = async (itemId) => {
    if (!user) return;

    try {
      const updatedWishlist = wishlist.map(item =>
        item.id === itemId ? { ...item, added: true } : item
      );

      await setDoc(doc(db, 'users', user.uid, 'wishlist', 'items'), {
        items: updatedWishlist,
        updatedAt: serverTimestamp()
      }, { merge: true });
    } catch (error) {
      console.error('Error marking item as added:', error);
    }
  };

  const shareWithFriend = async () => {
    if (!friend || !user) return;

    try {
      // In a real implementation, this would send the wishlist to the friend
      console.log('Sharing wishlist with friend:', friend.friendUid);
      alert('Wishlist shared with ' + friend.profile?.displayName || 'friend');
    } catch (error) {
      console.error('Error sharing wishlist:', error);
    }
  };

  if (loading) {
    return (
      <div className="music-wishlist">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Loading wishlist...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="music-wishlist">
      <h3>
        <span className="material-symbols-outlined">favorite</span>
        Music Wishlist
      </h3>

      <form className="add-item-form" onSubmit={addItem}>
        <input
          type="text"
          value={newItem}
          onChange={(e) => setNewItem(e.target.value)}
          placeholder="Add song or artist name..."
          maxLength={100}
        />
        <button type="submit" className="add-btn">
          <span className="material-symbols-outlined">add</span>
          Add
        </button>
      </form>

      {wishlist.length === 0 ? (
        <div className="empty-state">
          <span className="material-symbols-outlined">playlist_add</span>
          <p>Your wishlist is empty. Add songs or artists you want to listen to!</p>
        </div>
      ) : (
        <>
          <div className="wishlist-items">
            {wishlist.map((item) => (
              <div key={item.id} className={`wishlist-item ${item.added ? 'added' : ''}`}>
                <div className="item-info">
                  <span className="item-type-icon">
                    <span className="material-symbols-outlined">
                      {item.type === 'artist' ? 'person' : 'music_note'}
                    </span>
                  </span>
                  <span className="item-name">{item.name}</span>
                  {item.added && (
                    <span className="added-badge">
                      <span className="material-symbols-outlined">check_circle</span>
                      Added
                    </span>
                  )}
                </div>
                <div className="item-actions">
                  {!item.added && (
                    <button
                      className="mark-added-btn"
                      onClick={() => markAsAdded(item.id)}
                      title="Mark as added to library"
                    >
                      <span className="material-symbols-outlined">check</span>
                    </button>
                  )}
                  <button
                    className="remove-btn"
                    onClick={() => removeItem(item.id)}
                    title="Remove from wishlist"
                  >
                    <span className="material-symbols-outlined">delete</span>
                  </button>
                </div>
              </div>
            ))}
          </div>

          {friend && (
            <button className="share-btn" onClick={shareWithFriend}>
              <span className="material-symbols-outlined">share</span>
              Share with {friend.profile?.displayName || 'Friend'}
            </button>
          )}
        </>
      )}
    </div>
  );
};

export default MusicWishlist;
