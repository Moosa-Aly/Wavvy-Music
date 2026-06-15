import { useState, useEffect } from 'react';
import { createPortal } from 'react-dom';
import './EQPresetModal.css';

const EQPresetModal = ({ isOpen, onClose, onSave, currentEqVals, existingPresets = [] }) => {
  const [presetName, setPresetName] = useState('');
  const [error, setError] = useState('');

  useEffect(() => {
    if (isOpen) {
      setPresetName('');
      setError('');
    }
  }, [isOpen]);

  const handleSubmit = (e) => {
    e.preventDefault();
    
    const trimmedName = presetName.trim();
    
    if (!trimmedName) {
      setError('Please enter a preset name');
      return;
    }
    
    if (existingPresets.includes(trimmedName)) {
      setError('A preset with this name already exists');
      return;
    }
    
    onSave(trimmedName, currentEqVals);
    onClose();
  };

  const handleCancel = () => {
    setPresetName('');
    setError('');
    onClose();
  };

  if (!isOpen) return null;

  return createPortal(
    <div className="eq-preset-modal-overlay" onClick={handleCancel}>
      <div className="eq-preset-modal" onClick={(e) => e.stopPropagation()}>
        <div className="eq-preset-modal-header">
          <h2>Save Atmospheric Preset</h2>
          <button 
            className="eq-preset-modal-close" 
            onClick={handleCancel}
            aria-label="Close"
          >
            <span className="material-symbols-outlined">close</span>
          </button>
        </div>
        
        <div className="eq-preset-modal-body">
          <p className="eq-preset-modal-description">
            Save your current EQ settings as a custom atmospheric preset for quick access later.
          </p>
          
          <form onSubmit={handleSubmit} className="eq-preset-modal-form">
            <div className="eq-preset-form-group">
              <label htmlFor="preset-name">Preset Name</label>
              <input
                id="preset-name"
                type="text"
                value={presetName}
                onChange={(e) => setPresetName(e.target.value)}
                placeholder="e.g., My Bass Boost"
                maxLength={30}
                autoFocus
              />
              {error && <span className="eq-preset-error">{error}</span>}
            </div>
            
            <div className="eq-preset-modal-actions">
              <button type="button" className="eq-preset-btn-cancel" onClick={handleCancel}>
                Cancel
              </button>
              <button type="submit" className="eq-preset-btn-save">
                <span className="material-symbols-outlined">save</span>
                Save Preset
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>,
    document.body
  );
};

export default EQPresetModal;
