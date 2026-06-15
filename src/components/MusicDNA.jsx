import { useState, useEffect } from 'react';
import { useAudio } from '../store/AudioContext';
import { AuthContext } from '../store/AuthContext';
import { useContext } from 'react';
import { doc, getDoc, setDoc, serverTimestamp } from 'firebase/firestore';
import { db } from '../utils/firebase';
import './MusicDNA.css';

const MusicDNA = ({ friend }) => {
  const { user } = useContext(AuthContext);
  const { categorizedLibrary } = useAudio();
  const [dnaPattern, setDnaPattern] = useState(null);
  const [loading, setLoading] = useState(true);

  const genreColors = {
    'Rock': '#ef4444',
    'Pop': '#f97316',
    'Hip-Hop': '#eab308',
    'Jazz': '#22c55e',
    'Blues': '#06b6d4',
    'Classical': '#8b5cf6',
    'Electronic': '#ec4899',
    'Country': '#f59e0b',
    'R&B': '#6366f1',
    'Metal': '#dc2626',
    'Folk': '#84cc16',
    'Soul': '#a855f7',
    'Reggae': '#10b981',
    'Punk': '#f43f5e',
    'Indie': '#14b8a6',
    'Dance': '#d946ef',
    'Alternative': '#0ea5e9',
    'Unknown': '#6b7280'
  };

  useEffect(() => {
    generateDNA();
  }, [friend, categorizedLibrary]);

  const generateDNA = async () => {
    if (!categorizedLibrary?.all || categorizedLibrary.all.length === 0) {
      setLoading(false);
      return;
    }

    setLoading(true);

    try {
      // Get genre distribution from library
      const genreCounts = {};
      categorizedLibrary.all.forEach(track => {
        const genre = track.genre || 'Unknown';
        genreCounts[genre] = (genreCounts[genre] || 0) + 1;
      });

      const totalTracks = categorizedLibrary.all.length;
      const genreDistribution = Object.entries(genreCounts).map(([genre, count]) => ({
        genre,
        percentage: Math.round((count / totalTracks) * 100),
        color: genreColors[genre] || genreColors['Unknown']
      })).sort((a, b) => b.percentage - a.percentage);

      // Generate DNA pattern based on genre distribution
      const pattern = generateDNAPattern(genreDistribution);

      setDnaPattern({
        distribution: genreDistribution,
        pattern,
        totalTracks
      });

      // Save to Firestore if it's the current user
      if (user && !friend) {
        await setDoc(doc(db, 'users', user.uid, 'library', 'dna'), {
          distribution: genreDistribution,
          pattern,
          totalTracks,
          updatedAt: serverTimestamp()
        }, { merge: true });
      }
    } catch (error) {
      console.error('Error generating Music DNA:', error);
    } finally {
      setLoading(false);
    }
  };

  const generateDNAPattern = (distribution) => {
    // Generate a 8x8 grid pattern based on genre distribution
    const gridSize = 8;
    const pattern = [];

    for (let row = 0; row < gridSize; row++) {
      for (let col = 0; col < gridSize; col++) {
        // Use genre distribution to determine cell color
        const index = (row * gridSize + col) % distribution.length;
        const genreData = distribution[index] || distribution[0];
        
        // Add some randomness based on position to make it unique
        const randomFactor = ((row * col) % 10) / 10;
        const opacity = 0.3 + (randomFactor * 0.7);

        pattern.push({
          row,
          col,
          color: genreData.color,
          opacity,
          genre: genreData.genre
        });
      }
    }

    return pattern;
  };

  if (loading) {
    return (
      <div className="music-dna">
        <div className="loading-state">
          <span className="material-symbols-outlined">hourglass_empty</span>
          <p>Generating Music DNA...</p>
        </div>
      </div>
    );
  }

  if (!dnaPattern) {
    return (
      <div className="music-dna">
        <div className="empty-state">
          <span className="material-symbols-outlined">fingerprint</span>
          <p>Add music to your library to generate your Music DNA</p>
        </div>
      </div>
    );
  }

  return (
    <div className="music-dna">
      <h3>
        <span className="material-symbols-outlined">fingerprint</span>
        Music DNA
      </h3>

      <div className="dna-container">
        <div className="dna-grid">
          {dnaPattern.pattern.map((cell, index) => (
            <div
              key={index}
              className="dna-cell"
              style={{
                backgroundColor: cell.color,
                opacity: cell.opacity,
                animationDelay: `${index * 20}ms`
              }}
              title={`${cell.genre} - ${Math.round(cell.opacity * 100)}%`}
            />
          ))}
        </div>

        <div className="dna-legend">
          <h4>Genre Breakdown</h4>
          <div className="legend-items">
            {dnaPattern.distribution.slice(0, 8).map((item, index) => (
              <div key={index} className="legend-item">
                <div 
                  className="legend-color"
                  style={{ backgroundColor: item.color }}
                />
                <span className="legend-name">{item.genre}</span>
                <span className="legend-percentage">{item.percentage}%</span>
              </div>
            ))}
          </div>
        </div>
      </div>

      <div className="dna-info">
        <p>
          <span className="material-symbols-outlined">info</span>
          This visual fingerprint represents your unique music taste based on {dnaPattern.totalTracks} tracks
        </p>
      </div>
    </div>
  );
};

export default MusicDNA;
