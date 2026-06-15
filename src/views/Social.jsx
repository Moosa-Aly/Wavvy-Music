import React, { useContext, useState } from 'react';
import { AudioContext } from '../store/AudioContext';
import { AuthContext } from '../store/AuthContext';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import './Social.css';

const Social = () => {
  const { roomCode, isHosting, roomSettings, hostRoom, joinRoom, leaveRoom, currentTrack } = useContext(AudioContext);
  const { user } = useContext(AuthContext);
  const [joinCode, setJoinCode] = useState('');
  const [generatedCode, setGeneratedCode] = useState(null);

  const handleHost = async () => {
    if (!user) return alert('Please log in to host a room!');
    const code = await hostRoom();
    setGeneratedCode(code);
  };

  const handleJoin = async () => {
    if (joinCode.length !== 4) return alert('Room code must be 4 digits.');
    try {
      await joinRoom(joinCode);
    } catch (error) {
      alert(error.message || 'Could not join this room.');
    }
  };

  return (
    <div className="view-container social-view">
      <WavvyCornerBrand />
      <div className="social-content">
        <div className="social-header">
          <h1 className="font-headline-lg text-on-background">Listen Together</h1>
          <p className="font-body-lg text-tertiary">Create a room or join a friend's session to listen in sync.</p>
        </div>

        {roomCode ? (
          <div className="room-active-card glow-card">
            <div className="room-active-header">
              <span className="material-symbols-outlined text-primary" style={{ fontSize: 40, fontVariationSettings: "'FILL' 1" }}>
                {isHosting ? 'cell_tower' : 'headphones'}
              </span>
              <div>
                <h2>{isHosting ? 'You are hosting' : 'Listening with a friend'}</h2>
                <p className="text-tertiary">Room Code: <span className="room-code-display">{roomCode}</span></p>
              </div>
            </div>

            {currentTrack && roomSettings.showNowPlaying && (
              <div className="room-now-playing">
                <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>music_note</span>
                <span>{currentTrack.title}</span>
              </div>
            )}

            <div className="room-status-badges">
              <span className="status-badge live-badge">
                <span className="live-dot"></span> Live
              </span>
              <span className="status-badge">
                {roomSettings.allowQueueControl ? 'Listener controls on' : 'Host controls only'}
              </span>
              <span className="status-badge">
                {roomSettings.permission === 'friends' ? 'Signed-in listeners' : 'Code access'}
              </span>
              {isHosting && (
                <span className="status-badge">Share code <strong>{roomCode}</strong> with your friend!</span>
              )}
            </div>

            <button className="btn-leave-room" onClick={leaveRoom}>
              <span className="material-symbols-outlined">logout</span>
              Leave Room
            </button>
          </div>
        ) : (
          <div className="room-actions-grid">
            {/* Host a room */}
            <div className="room-action-card glow-card">
              <div className="room-action-icon">
                <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>cell_tower</span>
              </div>
              <h3>Host a Room</h3>
              <p>Start a session and share the 4-digit code with a friend.</p>
              <button className="primary-btn glow-effect" onClick={handleHost}>
                <span className="material-symbols-outlined">add</span>
                Create Room
              </button>
            </div>

            {/* Join a room */}
            <div className="room-action-card glow-card">
              <div className="room-action-icon">
                <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>headphones</span>
              </div>
              <h3>Join a Room</h3>
              <p>Enter a friend's 4-digit room code to sync up.</p>
              <div className="join-input-row">
                <input
                  type="text"
                  maxLength={4}
                  placeholder="0000"
                  value={joinCode}
                  onChange={(e) => setJoinCode(e.target.value.replace(/\D/g, ''))}
                  className="room-code-input"
                />
                <button className="primary-btn glow-effect" onClick={handleJoin} disabled={joinCode.length !== 4}>
                  <span className="material-symbols-outlined">login</span>
                  Join
                </button>
              </div>
            </div>
          </div>
        )}

        {generatedCode && !roomCode && (
          <div className="code-generated-toast">
            Room created! Share code: <strong>{generatedCode}</strong>
          </div>
        )}
      </div>
    </div>
  );
};

export default Social;
