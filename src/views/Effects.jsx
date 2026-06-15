import React, { useContext, useEffect, useRef, useState } from 'react';
import { AudioContext, EQ_PRESETS } from '../store/AudioContext';
import WavvyCornerBrand from '../components/WavvyCornerBrand';
import EQPresetModal from '../components/EQPresetModal';
import ConfirmModal from '../components/ConfirmModal';
import './Effects.css';

const CUSTOM_PRESETS_KEY = 'wavvy_custom_eq_presets';

const Effects = () => {
  const { analyserRef, isPlaying, activePreset, changePreset, eqVals, updateCustomEq, setActivePreset } = useContext(AudioContext);
  const barsRef = useRef([]);
  const [showSaveModal, setShowSaveModal] = useState(false);
  const [customPresets, setCustomPresets] = useState([]);
  const [presetToDelete, setPresetToDelete] = useState(null);

  useEffect(() => {
    const saved = localStorage.getItem(CUSTOM_PRESETS_KEY);
    if (saved) {
      try {
        setCustomPresets(JSON.parse(saved));
      } catch (e) {
        console.error('Failed to load custom presets:', e);
      }
    }
  }, []);

  const handleSavePreset = (name, values) => {
    const newPreset = {
      id: Date.now().toString(),
      name,
      vals: values,
      createdAt: new Date().toISOString()
    };
    
    const updatedPresets = [...customPresets, newPreset];
    setCustomPresets(updatedPresets);
    localStorage.setItem(CUSTOM_PRESETS_KEY, JSON.stringify(updatedPresets));
    handleLoadCustomPreset(newPreset);
  };

  const handleLoadCustomPreset = (preset) => {
    updateCustomEq(preset.vals);
    setActivePreset(`custom_${preset.id}`);
  };

  const handleDeletePreset = (presetId) => {
    const updatedPresets = customPresets.filter(p => p.id !== presetId);
    setCustomPresets(updatedPresets);
    localStorage.setItem(CUSTOM_PRESETS_KEY, JSON.stringify(updatedPresets));
  };

  // Helper to map 3-band EQ values to the 5 visual sliders in the design (0 to 100% scale)
  const mapEqToPercent = (val) => {
    return Math.min(Math.max(((val + 12) / 24) * 100, 10), 90);
  };

  const handleSliderChange = (e, index) => {
    const percent = parseFloat(e.target.value);
    const rawVal = (percent / 100) * 24 - 12;
    
    const newVals = [...(eqVals?.vals || [0,0,0,0,0,0,0,0,0,0])];
    newVals[index] = rawVal;

    updateCustomEq(newVals);
  };

  const frequencies = ['32', '64', '125', '250', '500', '1K', '2K', '4K', '8K', '16K'];
  const sliders = frequencies.map((label, i) => ({
    label,
    val: mapEqToPercent((eqVals?.vals || [])[i] || 0)
  }));

  useEffect(() => {
    let animFrame;
    const draw = () => {
      animFrame = requestAnimationFrame(draw);
      if (!analyserRef?.current || !isPlaying) return;
      
      const analyser = analyserRef.current;
      const dataArray = new Uint8Array(analyser.frequencyBinCount);
      analyser.getByteFrequencyData(dataArray);

      const step = Math.floor(dataArray.length / 15);
      
      barsRef.current.forEach((bar, i) => {
        if (!bar) return;
        const val = dataArray[2 + i * step] || 0;
        const percent = 10 + (val / 255) * 90;
        bar.style.height = `${percent}%`;
      });
    };
    draw();
    return () => cancelAnimationFrame(animFrame);
  }, [analyserRef, isPlaying]);

  // We filter out flat/custom for the cards
  const presetKeys = Object.keys(EQ_PRESETS).filter(k => k !== 'flat' && k !== 'custom');
  
  const allPresets = [
    ...presetKeys.map(key => ({ key, ...EQ_PRESETS[key], isBuiltIn: true })),
    ...customPresets.map(preset => ({ key: `custom_${preset.id}`, ...preset, isBuiltIn: false }))
  ];
  
  const getIconForPreset = (key, isBuiltIn) => {
    if (!isBuiltIn) return 'library_music';
    const icons = {
      acoustic: 'speaker', electronic: '3d_rotation', bass_boost: 'graphic_eq',
      vocal: 'mic', lofi: 'coffee', concert: 'stadium', deep_space: 'rocket_launch'
    };
    return icons[key] || 'equalizer';
  };

  return (
    <div className="view-container effects-view">
      <WavvyCornerBrand />
      <div className="effects-content">

        {/* Header */}
        <div className="effects-header">
          <h1 className="font-headline-lg text-on-background">Sound Architecture</h1>
          <p className="font-body-lg text-tertiary">Sculpt your listening experience with high-fidelity acoustic presets and analog warmth simulation.</p>
        </div>

        {/* Visualizer Section */}
        <section className="visualizer-section">
          <div className="visualizer-card glow-card">
            <div className="visualizer-badge">
              <span>Live Signature</span>
            </div>
            
            <div className="visualizer-bars">
              {[0,1,2,3,4,5,6,7,8,9,10].map(i => {
                const classes = [
                  "v-bar v-bar-inactive",
                  "v-bar v-bar-inactive",
                  "v-bar v-bar-primary active-eq-bar eq-bar-1",
                  "v-bar v-bar-secondary active-eq-bar eq-bar-2",
                  "v-bar v-bar-inactive active-eq-bar eq-bar-3",
                  "v-bar v-bar-primary active-eq-bar eq-bar-4 glow-bar",
                  "v-bar v-bar-secondary active-eq-bar eq-bar-5",
                  "v-bar v-bar-inactive active-eq-bar eq-bar-6",
                  "v-bar v-bar-primary active-eq-bar eq-bar-7",
                  "v-bar v-bar-inactive active-eq-bar eq-bar-8",
                  "v-bar v-bar-inactive"
                ];
                const defaultHeights = [30, 45, 80, 60, 90, 100, 75, 50, 65, 40, 20];
                return (
                  <div 
                    key={i}
                    ref={el => barsRef.current[i] = el}
                    className={classes[i]} 
                    style={{ height: `${defaultHeights[i]}%`, transition: 'height 0.05s ease-out' }}
                  ></div>
                );
              })}
            </div>

            <div className="fader-grid"></div>
          </div>
        </section>

        {/* Presets Grid */}
        <section className="presets-section">
          <div className="presets-header">
            <h2 className="font-headline-md text-on-background">Atmospheric Presets</h2>
            <button className="view-all-btn">
              View All <span className="material-symbols-outlined text-[16px]">chevron_right</span>
            </button>
          </div>

          <div className="presets-grid">
            {allPresets.map(preset => (
              <button 
                key={preset.key}
                className={`preset-card glow-card ${activePreset === preset.key ? 'active' : ''}`}
                onClick={() => preset.isBuiltIn ? changePreset(preset.key) : handleLoadCustomPreset(preset)}
              >
                <div className="preset-glow"></div>
                <div className="preset-card-header">
                  <div className="preset-icon">
                    <span className="material-symbols-outlined" style={{ fontVariationSettings: "'FILL' 1" }}>
                      {getIconForPreset(preset.key, preset.isBuiltIn)}
                    </span>
                  </div>
                  <div className="radio-circle">
                    <div className="radio-dot"></div>
                  </div>
                </div>
                {!preset.isBuiltIn && (
                  <button 
                    className="preset-delete-btn"
                    onClick={(e) => {
                      e.stopPropagation();
                      setPresetToDelete(preset);
                    }}
                    aria-label="Delete preset"
                  >
                    <span className="material-symbols-outlined">delete</span>
                  </button>
                )}
                <div className="preset-info">
                  <h3>{preset.name}</h3>
                  <p>{preset.isBuiltIn ? `Atmospheric tuning for ${preset.name.toLowerCase()} vibes.` : 'Custom atmospheric preset.'}</p>
                </div>
              </button>
            ))}
          </div>
        </section>

        {/* Custom Equalizer Bento Section */}
        <section className="eq-bento-section">
          <div className="eq-bento-card">
            <div className="eq-texture-bg"></div>
            
            <div className="eq-bento-content">
              <div className="eq-sliders-area">
                <div className="eq-title-wrap">
                  <span className="material-symbols-outlined text-tertiary">tune</span>
                  <h2 className="font-headline-md text-on-background">10-Band Parametric EQ</h2>
                </div>

                <div className="sliders-container" style={{ gap: '8px' }}>
                  {sliders.map((slider, i) => {
                    const isPrimary = i >= 3 && i <= 6;
                    const fillColor = isPrimary ? 'var(--color-primary)' : 'var(--color-on-surface-variant)';
                    return (
                      <div key={i} className="slider-col" style={{ flex: 1, alignItems: 'center' }}>
                        <div style={{ position: 'relative', width: '4px', flex: 1, background: 'var(--color-surface-container-high)', borderRadius: '2px', overflow: 'visible' }}>
                          {/* Fill line from bottom */}
                          <div style={{ position: 'absolute', bottom: 0, left: 0, width: '100%', height: `${slider.val}%`, background: fillColor, borderRadius: '2px', transition: 'height 0.15s ease' }} />
                          {/* Thumb line */}
                          <div style={{ position: 'absolute', bottom: `${slider.val}%`, left: '50%', transform: 'translate(-50%, 50%)', width: '18px', height: '4px', borderRadius: '2px', background: isPrimary ? 'var(--color-primary-container)' : 'var(--color-on-surface)', boxShadow: isPrimary ? '0 0 8px rgba(255,95,31,0.5)' : '0 1px 3px rgba(0,0,0,0.3)', pointerEvents: 'none', zIndex: 5 }} />
                          {/* Invisible range input for interaction */}
                          <input 
                            type="range" 
                            min="10" 
                            max="90" 
                            value={slider.val}
                            onChange={(e) => handleSliderChange(e, i)}
                            style={{
                              position: 'absolute',
                              bottom: 0, left: '-12px', width: '28px', height: '100%',
                              writingMode: 'bt-lr',
                              WebkitAppearance: 'slider-vertical',
                              opacity: 0,
                              cursor: 'pointer',
                              zIndex: 10
                            }}
                          />
                        </div>
                        <span className="slider-label" style={{ fontSize: '10px', marginTop: '8px' }}>{slider.label}</span>
                      </div>
                    );
                  })}
                </div>
              </div>

              <div className="eq-actions">
                <button className="btn-save" onClick={() => setShowSaveModal(true)}>
                  <span className="material-symbols-outlined text-[18px]">save</span>
                  Save Profile
                </button>
                <button className="btn-reset" onClick={() => changePreset('flat')}>
                  <span className="material-symbols-outlined text-[18px]">restart_alt</span>
                  Reset
                </button>
              </div>
            </div>
          </div>
        </section>

      </div>

      <EQPresetModal
        isOpen={showSaveModal}
        onClose={() => setShowSaveModal(false)}
        onSave={handleSavePreset}
        currentEqVals={eqVals.vals}
        existingPresets={customPresets.map(p => p.name)}
      />

      <ConfirmModal 
        isOpen={!!presetToDelete}
        onClose={() => setPresetToDelete(null)}
        onConfirm={() => presetToDelete && handleDeletePreset(presetToDelete.id)}
        title="Delete Preset"
        message={`Are you sure you want to delete the atmospheric preset "${presetToDelete?.name}"?`}
        confirmText="Delete"
        cancelText="Keep"
      />
    </div>
  );
};

export default Effects;
