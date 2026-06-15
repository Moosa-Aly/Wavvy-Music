import { useEffect, useLayoutEffect, useRef } from 'react';

const DEGREES_PER_SECOND = 200;
const REWIND_DURATION_MS = 360;
const DEFAULT_ROTATION_KEY = 'wavvy-vinyl';
const savedAngles = new Map();
const savedResetSignals = new Map();

const readSavedAngle = (rotationKey) => savedAngles.get(rotationKey) || 0;

export const useVinylRotation = ({ rotationKey = DEFAULT_ROTATION_KEY, isCurrent, isPlaying, resetSignal }) => {
  const stableRotationKey = rotationKey || DEFAULT_ROTATION_KEY;
  const recordRef = useRef(null);
  const angleRef = useRef(readSavedAngle(stableRotationKey));
  const frameRef = useRef(null);
  const rewindFrameRef = useRef(null);
  const lastFrameTimeRef = useRef(null);
  const isRewindingRef = useRef(false);
  const playbackStateRef = useRef({ isCurrent, isPlaying });
  const appliedResetSignalRef = useRef(savedResetSignals.get(stableRotationKey));

  const setRecordAngle = (angle) => {
    // Keep an "unwrapped" angle so rewind direction never jumps when we cross 360deg.
    angleRef.current = angle;
    savedAngles.set(stableRotationKey, angle);

    if (recordRef.current) {
      recordRef.current.style.setProperty('--record-rotation', `${angle}deg`);
    }
  };

  useEffect(() => {
    playbackStateRef.current = { isCurrent, isPlaying };
  }, [isCurrent, isPlaying]);

  useLayoutEffect(() => {
    const savedAngle = readSavedAngle(stableRotationKey);
    angleRef.current = savedAngle;
    appliedResetSignalRef.current = savedResetSignals.get(stableRotationKey);
    setRecordAngle(savedAngle);
  }, [stableRotationKey]);

  useLayoutEffect(() => {
    if (!isCurrent || resetSignal == null || appliedResetSignalRef.current === resetSignal) {
      return;
    }

    if (frameRef.current) {
      window.cancelAnimationFrame(frameRef.current);
      frameRef.current = null;
    }
    if (rewindFrameRef.current) {
      window.cancelAnimationFrame(rewindFrameRef.current);
      rewindFrameRef.current = null;
    }

    lastFrameTimeRef.current = null;
    appliedResetSignalRef.current = resetSignal;
    savedResetSignals.set(stableRotationKey, resetSignal);

    const startAngle = angleRef.current;
    if (startAngle === 0) {
      isRewindingRef.current = false;
      setRecordAngle(0);
      return;
    }

    const targetAngle = 0; // "initial" rest point
    const distanceToTarget = targetAngle - startAngle;
    const rewindStart = performance.now();
    isRewindingRef.current = true;

    const rewindTick = (timestamp) => {
      const progress = Math.min(1, (timestamp - rewindStart) / REWIND_DURATION_MS);
      const eased = 1 - (1 - progress) ** 3;
      const nextAngle = startAngle + distanceToTarget * eased;
      setRecordAngle(nextAngle);

      if (progress < 1) {
        rewindFrameRef.current = window.requestAnimationFrame(rewindTick);
        return;
      }

      isRewindingRef.current = false;
      rewindFrameRef.current = null;
      setRecordAngle(0);

      const { isCurrent: shouldSpin, isPlaying: shouldPlay } = playbackStateRef.current;
      if (shouldSpin && shouldPlay) {
        lastFrameTimeRef.current = null;
        frameRef.current = window.requestAnimationFrame((timestamp) => {
          lastFrameTimeRef.current = timestamp;
          const tick = (nextTimestamp) => {
            const { isCurrent: stillCurrent, isPlaying: stillPlaying } = playbackStateRef.current;
            if (!stillCurrent || !stillPlaying || isRewindingRef.current) {
              frameRef.current = null;
              lastFrameTimeRef.current = null;
              return;
            }

            const elapsedSeconds = Math.min(0.05, (nextTimestamp - lastFrameTimeRef.current) / 1000);
            lastFrameTimeRef.current = nextTimestamp;
            setRecordAngle(angleRef.current + elapsedSeconds * DEGREES_PER_SECOND);
            frameRef.current = window.requestAnimationFrame(tick);
          };
          frameRef.current = window.requestAnimationFrame(tick);
        });
      }
    };

    rewindFrameRef.current = window.requestAnimationFrame(rewindTick);
  }, [isCurrent, resetSignal, stableRotationKey]);

  useEffect(() => {
    // Cancel any existing animation frames when isPlaying changes
    if (frameRef.current) {
      window.cancelAnimationFrame(frameRef.current);
      frameRef.current = null;
    }

    if (!isCurrent || !isPlaying || isRewindingRef.current) {
      lastFrameTimeRef.current = null;
      return undefined;
    }

    const tick = (timestamp) => {
      // If a rewind was triggered, stop the spin loop immediately.
      const { isCurrent: stillCurrent, isPlaying: stillPlaying } = playbackStateRef.current;
      if (isRewindingRef.current || !stillCurrent || !stillPlaying) {
        frameRef.current = null;
        lastFrameTimeRef.current = null;
        return;
      }

      if (lastFrameTimeRef.current == null) {
        lastFrameTimeRef.current = timestamp;
      }

      const elapsedSeconds = Math.min(0.05, (timestamp - lastFrameTimeRef.current) / 1000);
      lastFrameTimeRef.current = timestamp;
      setRecordAngle(angleRef.current + elapsedSeconds * DEGREES_PER_SECOND);

      frameRef.current = window.requestAnimationFrame(tick);
    };

    // Start fresh.
    lastFrameTimeRef.current = null;
    frameRef.current = window.requestAnimationFrame(tick);

    return () => {
      if (frameRef.current) {
        window.cancelAnimationFrame(frameRef.current);
      }
      if (rewindFrameRef.current) {
        window.cancelAnimationFrame(rewindFrameRef.current);
      }
      frameRef.current = null;
      rewindFrameRef.current = null;
      isRewindingRef.current = false;
      lastFrameTimeRef.current = null;
    };
  }, [isCurrent, isPlaying, stableRotationKey]);

  return {
    ref: recordRef,
    style: { '--record-rotation': `${angleRef.current}deg` },
  };
};
