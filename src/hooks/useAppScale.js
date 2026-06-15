import { useEffect } from 'react';

export const APP_BASE_WIDTH = 1920;
export const APP_BASE_HEIGHT = 1080;

function applyScales(payload) {
  const scaleX = payload?.scaleX ?? 1;
  const scaleY = payload?.scaleY ?? scaleX;
  const mode = payload?.mode ?? 'uniform';
  document.documentElement.style.setProperty('--ui-scale-x', String(scaleX));
  document.documentElement.style.setProperty('--ui-scale-y', String(scaleY));
  document.documentElement.style.setProperty('--ui-scale-mode', mode);
  if (document.body.classList.contains('is-electron')) {
    document.body.setAttribute('data-ui-scale-mode', mode);
  }
}

export function useAppScale(enabled) {
  useEffect(() => {
    if (!enabled) return;

    // Disabled: Using fluid responsive layout instead of fixed canvas scaling
    // The layout now adapts naturally to viewport size without CSS transforms
    return () => {};
  }, [enabled]);
}
