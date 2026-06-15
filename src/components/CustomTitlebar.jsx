import { useState, useEffect } from 'react';
import './CustomTitlebar.css';

const CustomTitlebar = () => {
  const [isMaximized, setIsMaximized] = useState(false);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.wavvyElectron) return;

    const syncState = () => {
      window.wavvyElectron.isMaximized().then(setIsMaximized);
    };

    syncState();
    const cleanupMaximize = window.wavvyElectron.onMaximizeChange(setIsMaximized);
    return () => {
      cleanupMaximize?.();
    };
  }, []);

  const handleMinimize = (event) => {
    event.preventDefault();
    event.stopPropagation();
    window.wavvyElectron?.minimize();
  };
  const handleToggleMaximize = async (event) => {
    event.preventDefault();
    event.stopPropagation();
    if (!window.wavvyElectron) return;
    const nextMaximized = await window.wavvyElectron.toggleMaximized();
    setIsMaximized(nextMaximized);
  };

  const handleTitlebarDoubleClick = (event) => {
    if (event.target.closest('.titlebar-controls')) return;
    handleToggleMaximize(event);
  };
  const handleClose = (event) => {
    event.preventDefault();
    event.stopPropagation();
    window.wavvyElectron?.close();
  };

  return (
    <div className="custom-titlebar" id="custom-titlebar">
      <div className="titlebar-drag-region" onDoubleClick={handleTitlebarDoubleClick}>
        <div className="titlebar-brand">
          <img src="./wavvy_logo.svg" alt="" className="titlebar-logo" draggable="false" />
          <span className="titlebar-title">Wavvy</span>
        </div>
      </div>

      <div className="titlebar-controls">
        {/* Minimize */}
        <button
          type="button"
          className="titlebar-btn titlebar-btn--minimize"
          onClick={handleMinimize}
          onMouseDown={(event) => event.stopPropagation()}
          aria-label="Minimize"
        >
          <svg width="10" height="10" viewBox="0 0 10 10" fill="none">
            <line x1="0" y1="5" x2="10" y2="5" stroke="currentColor" strokeWidth="1.5" />
          </svg>
        </button>

        {/* Maximize / Restore */}
        <button
          type="button"
          className="titlebar-btn titlebar-btn--maximize"
          onClick={handleToggleMaximize}
          onMouseDown={(event) => event.stopPropagation()}
          aria-label={isMaximized ? 'Restore' : 'Maximize'}
        >
          {isMaximized ? (
            /* Restore icon (overlapping squares) */
            <svg width="10" height="10" viewBox="0 0 10 10" fill="none">
              <rect x="2.5" y="3.5" width="5" height="5" stroke="currentColor" strokeWidth="1.5" />
              <polyline points="3.5,3.5 3.5,1.5 8.5,1.5 8.5,6.5 7.5,6.5" stroke="currentColor" strokeWidth="1.5" fill="none" />
            </svg>
          ) : (
            /* Maximize icon (single square) */
            <svg width="10" height="10" viewBox="0 0 10 10" fill="none">
              <rect x="1" y="1" width="8" height="8" stroke="currentColor" strokeWidth="1.5" />
            </svg>
          )}
        </button>

        {/* Close */}
        <button
          type="button"
          className="titlebar-btn titlebar-btn--close"
          onClick={handleClose}
          onMouseDown={(event) => event.stopPropagation()}
          aria-label="Close"
        >
          <svg width="10" height="10" viewBox="0 0 10 10" fill="none">
            <line x1="1" y1="1" x2="9" y2="9" stroke="currentColor" strokeWidth="1.5" />
            <line x1="9" y1="1" x2="1" y2="9" stroke="currentColor" strokeWidth="1.5" />
          </svg>
        </button>
      </div>
    </div>
  );
};

export default CustomTitlebar;
