import React, { useContext, useRef, useEffect, useState, useCallback } from 'react';
import { createPortal } from 'react-dom';
import { AudioContext } from '../store/AudioContext';
import './Visualizer.css';

const lerp = (a, b, t) => a + (b - a) * t;
const clamp = (v, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, v));

const MODES = [
  { id: 'aurora',  label: 'Aurora',  icon: 'lens_blur' },
  { id: 'waves',   label: 'Waves',   icon: 'waves' },
  { id: 'nebula',  label: 'Nebula',  icon: 'flare' },
  { id: 'horizon', label: 'Horizon', icon: 'equalizer' },
  { id: 'silk',    label: 'Silk',    icon: 'water' },
];

const PALETTES = [
  { id: 'dynamic', label: 'Dynamic' },
  { id: 'ember',   colors: ['#FF5F1F', '#FF8C42', '#FFB347'] },
  { id: 'arctic',  colors: ['#0EA5E9', '#38BDF8', '#7DD3FC'] },
  { id: 'violet',  colors: ['#A855F7', '#C084FC', '#E9D5FF'] },
  { id: 'rose',    colors: ['#F43F5E', '#FB7185', '#FDA4AF'] },
];

const Visualizer = () => {
  const { analyserRef, isPlaying, currentTrack } = useContext(AudioContext);
  const canvasRef = useRef(null);
  const animFrameRef = useRef(null);
  const smoothedRef = useRef(null);
  const particlesRef = useRef(null);
  const auroraPhaseRef = useRef(null);
  const intensityRef = useRef(1);

  const [mode, setMode] = useState('aurora');
  const [palette, setPalette] = useState('dynamic');
  const [dynamicColor, setDynamicColor] = useState([255, 95, 31]);
  const [isFullscreen, setIsFullscreen] = useState(false);
  const [intensity, setIntensity] = useState(1);

  useEffect(() => {
    if (!currentTrack?.coverArt) { setDynamicColor([255, 95, 31]); return; }
    const img = new Image();
    img.crossOrigin = 'Anonymous';
    img.onload = () => {
      const c = document.createElement('canvas');
      c.width = 64; c.height = 64;
      const cx = c.getContext('2d');
      cx.drawImage(img, 0, 0, 64, 64);
      try {
        const d = cx.getImageData(0, 0, 64, 64).data;
        let rS = 0, gS = 0, bS = 0, n = 0;
        for (let i = 0; i < d.length; i += 16) {
          const r = d[i], g = d[i+1], b = d[i+2];
          const sat = Math.max(r, g, b) - Math.min(r, g, b);
          if (sat > 30) { rS += r; gS += g; bS += b; n++; }
        }
        if (n > 0) setDynamicColor([
          clamp(Math.round(rS/n)+20,0,255),
          clamp(Math.round(gS/n)+20,0,255),
          clamp(Math.round(bS/n)+20,0,255),
        ]);
      } catch { /* cors */ }
    };
    img.src = currentTrack.coverArt;
  }, [currentTrack]);

  const getColor = useCallback((t = 0.5, alpha = 1) => {
    if (palette === 'dynamic') {
      const [r, g, b] = dynamicColor;
      return `rgba(${r},${g},${b},${alpha})`;
    }
    const p = PALETTES.find(x => x.id === palette);
    if (!p) return `rgba(255,95,31,${alpha})`;
    const idx = clamp(t) * (p.colors.length - 1);
    const lo = Math.floor(idx), hi = Math.min(lo + 1, p.colors.length - 1);
    const f = idx - lo;
    const parse = hex => [parseInt(hex.slice(1,3),16), parseInt(hex.slice(3,5),16), parseInt(hex.slice(5,7),16)];
    const [r1,g1,b1] = parse(p.colors[lo]);
    const [r2,g2,b2] = parse(p.colors[hi]);
    return `rgba(${Math.round(lerp(r1,r2,f))},${Math.round(lerp(g1,g2,f))},${Math.round(lerp(b1,b2,f))},${alpha})`;
  }, [palette, dynamicColor]);

  const drawSmoothCurve = useCallback((ctx, points) => {
    if (points.length < 2) return;
    ctx.beginPath();
    ctx.moveTo(points[0].x, points[0].y);
    for (let i = 0; i < points.length - 1; i++) {
      const xc = (points[i].x + points[i + 1].x) / 2;
      const yc = (points[i].y + points[i + 1].y) / 2;
      ctx.quadraticCurveTo(points[i].x, points[i].y, xc, yc);
    }
    ctx.lineTo(points[points.length - 1].x, points[points.length - 1].y);
  }, []);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    let running = true;

    const resize = () => {
      const dpr = window.devicePixelRatio || 1;
      canvas.width = canvas.offsetWidth * dpr;
      canvas.height = canvas.offsetHeight * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };
    resize();
    window.addEventListener('resize', resize);

    const BINS = 64;
    if (!smoothedRef.current || smoothedRef.current.length !== BINS)
      smoothedRef.current = new Float32Array(BINS);

    if (!auroraPhaseRef.current) {
      auroraPhaseRef.current = Array.from({ length: 8 }, (_, i) => ({
        x: 0.1 + i * 0.11,
        swayPhase: Math.random() * Math.PI * 2,
        swaySpeed: 0.3 + Math.random() * 0.4,
        swayAmp: 0.02 + Math.random() * 0.03,
        width: 0.06 + Math.random() * 0.06,
        colorOffset: i / 8,
      }));
    }

    if (!particlesRef.current) {
      particlesRef.current = Array.from({ length: 80 }, () => ({
        angle: Math.random() * Math.PI * 2,
        dist: 0.2 + Math.random() * 0.7,
        speed: 0.0002 + Math.random() * 0.0006,
        size: 1 + Math.random() * 2,
        brightness: 0.4 + Math.random() * 0.6,
        phase: Math.random() * Math.PI * 2,
      }));
    }

    const draw = (timestamp) => {
      if (!running) return;
      animFrameRef.current = requestAnimationFrame(draw);

      const time = timestamp * 0.001;
      const w = canvas.offsetWidth;
      const h = canvas.offsetHeight;
      if (w === 0 || h === 0) return;

      ctx.clearRect(0, 0, w, h);

      const analyser = analyserRef?.current;
      const raw = new Uint8Array(analyser ? analyser.frequencyBinCount : 0);
      if (analyser) analyser.getByteFrequencyData(raw);

      const sm = smoothedRef.current;
      const step = Math.max(1, Math.floor(raw.length / BINS));
      let energy = 0;
      for (let i = 0; i < BINS; i++) {
        let sum = 0;
        for (let j = 0; j < step; j++) sum += (raw[i * step + j] || 0);
        const target = (sum / step) / 255;
        sm[i] = lerp(sm[i], target * intensityRef.current, 0.06);
        energy += sm[i];
      }
      energy /= BINS;

      const cxC = w / 2;
      const cyC = h / 2;

      // ═══════════════════════════════════════════════
      // AURORA — Hanging Flowing Ribbons (Fixed Top Edge)
      // ═══════════════════════════════════════════════
      if (mode === 'aurora') {
        const curtains = auroraPhaseRef.current;
        curtains.forEach((curtain, ci) => {
          const freqBand = Math.floor(ci * BINS / curtains.length);
          const bandEnergy = sm[freqBand];
          
          const sway = Math.sin(time * curtain.swaySpeed + curtain.swayPhase) * curtain.swayAmp;
          const centerX = (curtain.x + sway) * w;
          const curtainW = curtain.width * w * (1 + bandEnergy * 0.5);
          const curtainH = h * (0.4 + bandEnergy * 0.55);
          
          const grad = ctx.createLinearGradient(centerX, 0, centerX, curtainH);
          grad.addColorStop(0, getColor(curtain.colorOffset, 0.02 + bandEnergy * 0.15));
          grad.addColorStop(0.15, getColor(curtain.colorOffset, 0.08 + bandEnergy * 0.25));
          grad.addColorStop(0.4, getColor((curtain.colorOffset + 0.15) % 1, 0.05 + bandEnergy * 0.15));
          grad.addColorStop(0.7, getColor((curtain.colorOffset + 0.3) % 1, 0.02 + bandEnergy * 0.06));
          grad.addColorStop(1, 'transparent');
          
          ctx.beginPath();
          
          for (let y = 0; y <= curtainH; y += 8) {
            const yn = y / curtainH;
            const wave = Math.sin(yn * 6 + time * 1.5 + ci) * (curtainW * 0.15)
                       + Math.sin(yn * 10 + time * 2.3 + ci * 2) * (curtainW * 0.08);
            const x = centerX - curtainW / 2 + wave;
            if (y === 0) ctx.moveTo(x, 0); else ctx.lineTo(x, y);
          }
          
          let waveLast = Math.sin(1 * 6 + time * 1.5 + ci) * (curtainW * 0.15)
                       + Math.sin(1 * 10 + time * 2.3 + ci * 2) * (curtainW * 0.08);
          ctx.lineTo(centerX - curtainW / 2 + waveLast, curtainH);
          
          for (let y = curtainH; y >= 0; y -= 8) {
            const yn = y / curtainH;
            const wave = Math.sin(yn * 6 + time * 1.5 + ci + 1) * (curtainW * 0.15)
                       + Math.sin(yn * 10 + time * 2.3 + ci * 2 + 1) * (curtainW * 0.08);
            const x = centerX + curtainW / 2 + wave;
            ctx.lineTo(x, y);
          }
          
          // Explicitly close exactly at y=0 to prevent upper edge jagged distortion
          let waveTop = Math.sin(0 * 6 + time * 1.5 + ci + 1) * (curtainW * 0.15)
                      + Math.sin(0 * 10 + time * 2.3 + ci * 2 + 1) * (curtainW * 0.08);
          ctx.lineTo(centerX + curtainW / 2 + waveTop, 0);
          
          ctx.closePath();
          ctx.fillStyle = grad;
          ctx.fill();

          ctx.beginPath();
          for (let y = 0; y <= curtainH; y += 6) {
            const yn = y / curtainH;
            const wave = Math.sin(yn * 8 + time * 2 + ci * 1.5) * (curtainW * 0.2);
            const x = centerX + wave;
            if (y === 0) ctx.moveTo(x, 0); else ctx.lineTo(x, y);
          }
          ctx.strokeStyle = getColor(curtain.colorOffset, 0.08 + bandEnergy * 0.3);
          ctx.lineWidth = 1.5;
          ctx.lineCap = 'round';
          ctx.shadowColor = getColor(curtain.colorOffset, 0.4);
          ctx.shadowBlur = 12 + bandEnergy * 15;
          ctx.stroke();
          ctx.shadowBlur = 0;
        });

        // Subtle top edge glow
        const topGrad = ctx.createLinearGradient(0, 0, 0, h * 0.15);
        topGrad.addColorStop(0, getColor(0.5, 0.04 + energy * 0.06));
        topGrad.addColorStop(1, 'transparent');
        ctx.fillStyle = topGrad;
        ctx.fillRect(0, 0, w, h * 0.15);
      }

      // ═══════════════════════════════════════════════
      // WAVES — Bottom-up Flawless Glowing Curtains
      // ═══════════════════════════════════════════════
      if (mode === 'waves') {
        const layers = 5;
        for (let l = 0; l < layers; l++) {
          const points = [];
          const segments = 40;
          for (let i = 0; i <= segments; i++) {
            const xn = i / segments;
            const x = xn * w;
            const freqIdx = Math.floor(xn * (BINS - 1));
            const val = sm[freqIdx];
            
            const wave = Math.sin(xn * 6 + time + l * 1.5) * (h * 0.15) 
                       + Math.cos(xn * 12 - time * 0.8) * (h * 0.05);
            
            const amplitude = val * h * 0.55 + h * 0.15 + wave;
            
            // We allow Y to naturally overshoot negative bounds so the top edges
            // are drawn as perfect bezier curves rather than flat chopped ceilings.
            const y = h - amplitude; 
            points.push({ x, y });
          }

          // Gradient goes up from the bottom
          const grad = ctx.createLinearGradient(0, h, 0, h * 0.3);
          grad.addColorStop(0, getColor(l / layers, 0.6 + energy * 0.3));
          grad.addColorStop(0.6, getColor((l + 0.5) % 1, 0.15 + energy * 0.1));
          grad.addColorStop(1, 'transparent');

          // Draw filled curtain from bottom
          ctx.beginPath();
          ctx.moveTo(0, h);
          ctx.lineTo(points[0].x, points[0].y);
          for (let i = 0; i < points.length - 1; i++) {
            const xc = (points[i].x + points[i + 1].x) / 2;
            const yc = (points[i].y + points[i + 1].y) / 2;
            ctx.quadraticCurveTo(points[i].x, points[i].y, xc, yc);
          }
          ctx.lineTo(points[points.length - 1].x, points[points.length - 1].y);
          ctx.lineTo(w, h);
          ctx.closePath();

          ctx.fillStyle = grad;
          ctx.fill();

          // Draw bright edge
          drawSmoothCurve(ctx, points);
          ctx.strokeStyle = getColor(l / layers, 0.4 + energy * 0.4);
          ctx.lineWidth = 2 + energy * 3;
          ctx.lineCap = 'round';
          ctx.shadowColor = getColor(l / layers, 0.6);
          ctx.shadowBlur = 15;
          ctx.stroke();
          ctx.shadowBlur = 0;
        }
      }

      // ═══════════════════════════════════════════════
      // NEBULA — Radial starburst (clamped strictly to screen)
      // ═══════════════════════════════════════════════
      if (mode === 'nebula') {
        const minDim = Math.min(w, h);
        const maxR = minDim * 0.38;
        const coreR = maxR * 0.15;
        const absoluteMaxR = minDim * 0.48;

        for (let ring = 3; ring >= 0; ring--) {
          const rr = coreR + (maxR - coreR) * ((ring + 1) / 4);
          const re = sm[Math.floor(ring * BINS / 4)] || 0;
          const expandedR = Math.min(rr * (1 + re * 0.4), absoluteMaxR);
          
          const grad = ctx.createRadialGradient(cxC, cyC, rr * 0.4, cxC, cyC, expandedR);
          grad.addColorStop(0, getColor(ring / 4, 0.015 + re * 0.04));
          grad.addColorStop(0.6, getColor((ring + 1) / 4, 0.005 + re * 0.015));
          grad.addColorStop(1, 'transparent');
          
          ctx.beginPath();
          ctx.arc(cxC, cyC, expandedR, 0, Math.PI * 2);
          ctx.fillStyle = grad;
          ctx.fill();
        }

        const beams = 64;
        for (let i = 0; i < beams; i++) {
          const baseAngle = (i / beams) * Math.PI * 2 - Math.PI / 2;
          const wobble = Math.sin(time * 0.5 + i * 0.3) * 0.015;
          const angle = baseAngle + wobble;
          const freqIdx = Math.floor(i * BINS / beams);
          const val = sm[freqIdx];
          if (val < 0.01) continue;
          
          const len = Math.min(coreR * 1.1 + val * maxR * 0.85, absoluteMaxR - 5);
          const x1 = cxC + Math.cos(angle) * coreR;
          const y1 = cyC + Math.sin(angle) * coreR;
          const x2 = cxC + Math.cos(angle) * len;
          const y2 = cyC + Math.sin(angle) * len;

          ctx.beginPath();
          ctx.moveTo(x1, y1);
          ctx.lineTo(x2, y2);
          ctx.strokeStyle = getColor(i / beams, 0.1 + val * 0.6);
          ctx.lineWidth = 2 + val * 3;
          ctx.lineCap = 'round';
          ctx.shadowColor = getColor(i / beams, 0.3 + val * 0.4);
          ctx.shadowBlur = 6 + val * 14;
          ctx.stroke();
          ctx.shadowBlur = 0;
        }

        particlesRef.current.forEach(p => {
          p.angle += p.speed * (1 + energy * 3);
          const wobble = Math.sin(time * 2 + p.phase) * 0.05;
          const r = Math.min(
            coreR + p.dist * (maxR - coreR) * (1 + energy * 0.2 + wobble),
            absoluteMaxR - 5
          );
          const px = cxC + Math.cos(p.angle) * r;
          const py = cyC + Math.sin(p.angle) * r;
          const a = p.brightness * (0.15 + energy * 0.5);
          ctx.beginPath();
          ctx.arc(px, py, p.size * (0.7 + energy * 0.4), 0, Math.PI * 2);
          ctx.fillStyle = getColor(p.dist, a);
          ctx.fill();
        });

        const coreGrad = ctx.createRadialGradient(cxC, cyC, 0, cxC, cyC, coreR * (1 + energy * 0.3));
        coreGrad.addColorStop(0, getColor(0.5, 0.15 + energy * 0.2));
        coreGrad.addColorStop(0.4, getColor(0.6, 0.06 + energy * 0.08));
        coreGrad.addColorStop(1, 'transparent');
        ctx.beginPath();
        ctx.arc(cxC, cyC, coreR * (1 + energy * 0.3), 0, Math.PI * 2);
        ctx.fillStyle = coreGrad;
        ctx.fill();
      }

      // ═══════════════════════════════════════════════
      // HORIZON — Super Low Glass bar EQ
      // ═══════════════════════════════════════════════
      if (mode === 'horizon') {
        const bars = 48;
        const gap = 4;
        const totalW = w * 0.82;
        const barW = (totalW - (bars - 1) * gap) / bars;
        const startX = (w - totalW) / 2;
        
        // Add a subtle liveness vibration to the baseline
        const baseY = h * 0.88 + Math.sin(time * 8) * energy * 4;

        for (let i = 0; i < bars; i++) {
          const freqIdx = Math.floor(i * BINS / bars);
          const val = sm[freqIdx];
          
          const maxBarH = baseY * 0.95;
          const barH = Math.min(val * h * 0.75, maxBarH);
          
          const x = startX + i * (barW + gap);
          const r = Math.min(barW / 2, 3);
          if (barH < 1) continue;

          const grad = ctx.createLinearGradient(0, baseY - barH, 0, baseY);
          grad.addColorStop(0, getColor(i / bars, 0.85 + val * 0.15));
          grad.addColorStop(0.5, getColor((i + 0.3) / bars, 0.55));
          grad.addColorStop(1, getColor((i + 0.5) / bars, 0.2));
          ctx.fillStyle = grad;
          ctx.shadowColor = getColor(i / bars, 0.2 + val * 0.25);
          ctx.shadowBlur = 8 + val * 12;
          roundRect(ctx, x, baseY - barH, barW, barH, r);
          ctx.fill();
          ctx.shadowBlur = 0;

          if (barH > 4) {
            ctx.fillStyle = getColor(i / bars, 0.4 + val * 0.4);
            roundRect(ctx, x, baseY - barH, barW, 2, r);
            ctx.fill();
          }

          // Liveness: Dynamic particles shooting off the tops of active bars
          if (val > 0.2) {
             const sparkTime = time * 1.5 + i * 0.5;
             const sparkHeight = barH + (sparkTime % 1) * val * 80;
             const sparkAlpha = 1 - (sparkTime % 1);
             if (sparkHeight > barH) {
               ctx.beginPath();
               ctx.arc(x + barW / 2, baseY - sparkHeight, 1 + val * 2, 0, Math.PI * 2);
               ctx.fillStyle = getColor(i / bars, sparkAlpha * 0.9);
               ctx.fill();
             }
          }

          const reflH = Math.min(barH * 0.3, h - baseY - 5);
          if (reflH > 0) {
            const rGrad = ctx.createLinearGradient(0, baseY + 3, 0, baseY + 3 + reflH);
            rGrad.addColorStop(0, getColor(i / bars, 0.06 + val * 0.04));
            rGrad.addColorStop(1, 'transparent');
            ctx.fillStyle = rGrad;
            roundRect(ctx, x, baseY + 3, barW, reflH, r);
            ctx.fill();
          }
        }

        const lineGrad = ctx.createLinearGradient(startX, 0, startX + totalW, 0);
        lineGrad.addColorStop(0, 'transparent');
        lineGrad.addColorStop(0.15, getColor(0.3, 0.08 + energy * 0.12));
        lineGrad.addColorStop(0.5, getColor(0.5, 0.15 + energy * 0.35 + Math.sin(time*10)*energy*0.2)); // pulsing center
        lineGrad.addColorStop(0.85, getColor(0.7, 0.08 + energy * 0.12));
        lineGrad.addColorStop(1, 'transparent');
        ctx.beginPath();
        ctx.moveTo(startX - 30, baseY);
        ctx.lineTo(startX + totalW + 30, baseY);
        ctx.strokeStyle = lineGrad;
        ctx.lineWidth = 1 + energy * 2;
        ctx.shadowColor = getColor(0.5, 0.4);
        ctx.shadowBlur = 8 + energy * 10;
        ctx.stroke();
        ctx.shadowBlur = 0;
      }

      // ═══════════════════════════════════════════════
      // SILK — Multi-Pattern Shape-Shifting Threads
      // ═══════════════════════════════════════════════
      if (mode === 'silk') {
        const waves = 8;
        // INCREASE SEGMENTS: 120 prevents low-poly jaggedness on wide desktop screens
        const segments = 120;
        
        // Cycle through 12 distinct beautiful patterns
        const NUM_PATTERNS = 12;
        const CYCLE_DURATION = 5; // seconds
        let safeTime = Math.max(0, time);
        const cycle = (safeTime / CYCLE_DURATION) % NUM_PATTERNS;
        const pIdx = Math.floor(cycle) % NUM_PATTERNS;
        const pNext = (pIdx + 1) % NUM_PATTERNS;
        const rawBlend = cycle % 1;
        
        // Hold pattern for 60% of time, morph smoothly for 40%
        const tProg = Math.max(0, (rawBlend - 0.6) / 0.4);
        const smoothBlend = tProg * tProg * (3 - 2 * tProg);

        // Helper to calculate Y position allowing smooth multi-pattern interpolation
        const getThreadY = (xn, wIdx, amplitude, env) => {
            const spread = (Math.floor(wIdx / 2) / (waves / 2)); // 0 to 1
            const sign = wIdx % 2 === 0 ? -1 : 1;
            const x_mapped = Math.max(-1, Math.min(1, (xn - 0.5) * 2)); // Strictly clamp -1 to 1
            
            // PATTERN 0: Classic sweeping helix
            const y0 = Math.sin(xn * Math.PI * 4 + time * 1.2 + wIdx * (Math.PI / 4)) * amplitude * env;
            
            // PATTERN 1: The Ultimate Mathematical Heart (Flawless Iconic Outline)
            const x_sign = x_mapped >= 0 ? 1 : -1;
            let S = x_sign * Math.pow(Math.abs(x_mapped), 1/3); // parametric transform
            S = Math.max(-1, Math.min(1, S)); // Clamp to prevent NaN in asin
            
            const t_top = Math.asin(S);
            const t_bot = x_sign * Math.PI - Math.asin(S);
            
            // Standard heart curve: 13cos(t) - 5cos(2t) - 2cos(3t) - cos(4t)
            const heartY = (t) => {
                if (Number.isNaN(t)) return 0; // Failsafe
                return -(13 * Math.cos(t) - 5 * Math.cos(2*t) - 2 * Math.cos(3*t) - Math.cos(4*t)) / 17;
            };
            const heartEnv = sign < 0 ? heartY(t_top) : heartY(t_bot);
            const y1 = (heartEnv + 0.1) * amplitude * (0.8 + 0.2 * spread) * env + Math.sin(time * 2 + wIdx) * h * 0.01 * env;
            
            // PATTERN 2: Interference Array (Lissajous)
            const y2 = Math.sin(xn * Math.PI * (2 + wIdx * 0.5) + time * 1.5) * amplitude * env;
            
            // PATTERN 3: DNA Double Helix
            const strand = wIdx % 2 === 0 ? 0 : Math.PI;
            const y3 = Math.sin(xn * Math.PI * 8 + time * -2 + strand) * amplitude * env * 0.5 
                     + (spread - 0.5) * amplitude * 0.6 * env;
                     
            // PATTERN 4: Fluid Orb Bubble
            const y4 = Math.sin(time * 2 + wIdx * (Math.PI / 4)) * Math.sin(xn * Math.PI) * amplitude * 0.8;
            
            // PATTERN 5: Butterfly Wings
            // Math.pow with negative bases can sometimes evaluate poorly. Using trig identity instead.
            const wingEnv = Math.sin(xn * Math.PI) * ((1 - Math.cos(xn * Math.PI * 4)) / 2);
            const y5 = sign * wingEnv * amplitude * (0.7 + 0.3 * spread) + Math.sin(time * 3 + wIdx) * h * 0.015 * env;
            
            // PATTERN 6: Smooth Zig-Zag / Energy Wave
            const y6 = Math.sin(xn * Math.PI * 6 + time * 2) * Math.sin(xn * Math.PI) * amplitude * 0.6 * env;
            
            // PATTERN 7: Portal / Glowing Eye
            const eyeEnv = Math.sin(xn * Math.PI); 
            const eyeDx = (xn - 0.5) * 12;
            const pupil = Math.exp(-(eyeDx * eyeDx)); 
            const y7 = sign * eyeEnv * amplitude * (0.2 + 0.8 * spread) * (1 - pupil * 0.8) + Math.cos(time * 3 + wIdx) * h * 0.01 * env;
            
            // PATTERN 8: Stacked Parallel Waves
            const stackSpread = (wIdx / waves) - 0.5;
            const y8 = Math.sin(xn * Math.PI * 4 + time * 1.5) * amplitude * env * 0.5 + stackSpread * amplitude * 1.5 * env;
            
            // PATTERN 9: Infinity Loop (Figure-8)
            const infEnv = Math.sin(xn * Math.PI * 2);
            const y9 = sign * infEnv * amplitude * (0.4 + 0.6 * spread) * env;
            
            // PATTERN 10: Hourglass Lattice
            const hourEnv = (1 - Math.cos(x_mapped * Math.PI)) / 2; 
            const y10 = sign * hourEnv * amplitude * (0.4 + 0.6 * spread) * env + Math.sin(xn * Math.PI * 12 + time * -1.5) * h * 0.02 * hourEnv * env;
            
            // PATTERN 11: Quantum Core / Nested Orbs
            const orbEnv = Math.sin(xn * Math.PI);
            const corePhase = Math.sin(time * 2 + wIdx * 0.5);
            const y11 = sign * orbEnv * corePhase * amplitude * 1.2 * env;
            
            const yVals = [y0, y1, y2, y3, y4, y5, y6, y7, y8, y9, y10, y11];
            return yVals[pIdx] * (1 - smoothBlend) + yVals[pNext] * smoothBlend;
        };
        
        for (let wIdx = 0; wIdx < waves; wIdx++) {
          const points = [];
          for (let i = 0; i <= segments; i++) {
            const xn = i / segments;
            const x = xn * w;
            
            const distFromCenter = Math.abs(xn - 0.5) * 2; 
            const freqIdx = Math.floor((1 - distFromCenter) * (BINS * 0.6));
            // CRITICAL FIX: Ensure freqIdx NEVER goes out of bounds (-1) due to floating point rounding at xn=1
            const safeFreqIdx = Math.max(0, Math.min(BINS - 1, freqIdx));
            const val = sm[safeFreqIdx] || 0; // Failsafe fallback
            
            const ripple = Math.sin(xn * 20 - time * 3 + wIdx) * (val * h * 0.03);
            let amplitude = h * 0.1 + val * h * 0.3 + ripple; 
            if (Number.isNaN(amplitude)) amplitude = h * 0.1; // Quarantine NaN
            
            const envelope = Math.max(0, 1 - Math.pow(Math.min(1, distFromCenter), 1.5));
            
            let yTarget = getThreadY(xn, wIdx, amplitude, envelope);
            if (Number.isNaN(yTarget) || !isFinite(yTarget)) yTarget = 0; // Quarantine NaN
            
            let rawY = cyC + yTarget;
            
            // Allow waves to naturally exit canvas boundaries without distortion
            
            if (Number.isFinite(rawY) && Number.isFinite(x)) {
               points.push({ x, y: rawY });
            }
          }
          
          if (points.length > 0) {
            drawSmoothCurve(ctx, points);
            // CRITICAL FIX: Add round lineJoin and lineCap to prevent massive geometric miter spikes at tight trigonometric corners!
            ctx.lineJoin = 'round';
            ctx.lineCap = 'round';
            ctx.strokeStyle = getColor(wIdx / waves, 0.15 + energy * 0.35);
            ctx.lineWidth = 3 + energy * 8;
            ctx.shadowColor = getColor(wIdx / waves, 0.5);
            ctx.shadowBlur = 15 + energy * 15;
            ctx.stroke();
            ctx.shadowBlur = 0;

            drawSmoothCurve(ctx, points);
            ctx.lineJoin = 'round';
            ctx.lineCap = 'round';
            ctx.strokeStyle = '#ffffff';
            ctx.globalAlpha = 0.4 + energy * 0.5;
            ctx.lineWidth = 1 + energy * 2;
            ctx.stroke();
            ctx.globalAlpha = 1.0;
          }
          
          if (wIdx % 2 === 0) {
            for (let i = 0; i < 4; i++) {
               const sparkXn = ((safeTime * 0.1 + wIdx * 0.2 + i * 0.25) % 1 + 1) % 1; // Strictly positive 0 to 1
               const sparkDist = Math.abs(sparkXn - 0.5) * 2;
               const sparkFreqIdx = Math.max(0, Math.min(BINS - 1, Math.floor((1 - sparkDist) * (BINS * 0.6))));
               const sVal = sm[sparkFreqIdx] || 0; // Failsafe
               
               const sparkRipple = Math.sin(sparkXn * 20 - time * 3 + wIdx) * (sVal * h * 0.03);
               let sparkAmp = h * 0.1 + sVal * h * 0.3 + sparkRipple;
               if (Number.isNaN(sparkAmp)) sparkAmp = h * 0.1;
               
               const sparkEnv = Math.max(0, 1 - Math.pow(Math.min(1, sparkDist), 1.5));
               
               let threadY = getThreadY(sparkXn, wIdx, sparkAmp, sparkEnv);
               if (Number.isNaN(threadY)) threadY = 0;
               
               let sy = cyC + threadY;
               const sx = sparkXn * w;
               const floatY = Math.sin(time * 3 + i) * 15;
               sy += floatY;
               
               // Allow sparks to float naturally out of bounds
               
               if (Number.isNaN(sy) || Number.isNaN(sx)) continue;
               
               ctx.beginPath();
               ctx.arc(sx, sy, 1.5 + sVal * 2, 0, Math.PI * 2);
               ctx.fillStyle = getColor(wIdx / waves, 0.6 + sVal * 0.4);
               ctx.shadowColor = getColor(wIdx / waves, 0.9);
               ctx.shadowBlur = 10;
               ctx.fill();
               ctx.shadowBlur = 0;
            }
          }
        }
      }

      // IDLE
      if (!analyser) {
        const r = Math.min(w, h) * 0.12;
        const pulse = Math.sin(time * 1.5) * 0.1 + 0.9;
        const grad = ctx.createRadialGradient(cxC, cyC, 0, cxC, cyC, r * pulse + 40);
        grad.addColorStop(0, getColor(0.5, 0.06));
        grad.addColorStop(0.5, getColor(0.5, 0.02));
        grad.addColorStop(1, 'transparent');
        ctx.beginPath();
        ctx.arc(cxC, cyC, r * pulse + 40, 0, Math.PI * 2);
        ctx.fillStyle = grad;
        ctx.fill();

        ctx.beginPath();
        ctx.arc(cxC, cyC, r * 0.45, 0, Math.PI * 2);
        ctx.strokeStyle = getColor(0.5, 0.06 + Math.sin(time * 2) * 0.03);
        ctx.lineWidth = 1;
        ctx.stroke();
      }
    };

    animFrameRef.current = requestAnimationFrame(draw);
    return () => {
      running = false;
      cancelAnimationFrame(animFrameRef.current);
      window.removeEventListener('resize', resize);
    };
  }, [analyserRef, isPlaying, currentTrack, mode, palette, dynamicColor, isFullscreen, getColor, drawSmoothCurve]);

  const content = (
    <div className={`view-container visualizer-view ${isFullscreen ? 'visualizer-fullscreen' : ''}`}>
      <div className="visualizer-content">
        
        {/* Invisible trigger area for lower space hover popup in fullscreen */}
        {isFullscreen && <div className="viz-controls-trigger" />}

        {!isFullscreen && (
          <div className="visualizer-header">
            <div>
              <h1>Visualizer</h1>
              <p className="visualizer-subtitle">Immersive audio experience</p>
            </div>
          </div>
        )}

        <div className={`viz-controls-bar ${isFullscreen ? 'viz-controls-floating' : ''}`}>
          {/* Mode selector */}
          <div className="viz-control-group viz-modes">
            {MODES.map(m => (
              <button
                key={m.id}
                className={`viz-mode-btn ${mode === m.id ? 'active' : ''}`}
                onClick={() => setMode(m.id)}
              >
                <span className="material-symbols-outlined viz-btn-icon">{m.icon}</span>
                <span className="viz-btn-label">{m.label}</span>
              </button>
            ))}
          </div>

          {/* Palette selector */}
          <div className="viz-control-group viz-palettes">
            {PALETTES.map(p => (
              <button
                key={p.id}
                className={`viz-palette-btn ${palette === p.id ? 'active' : ''}`}
                onClick={() => setPalette(p.id)}
                title={p.label || p.id}
              >
                {p.id === 'dynamic' ? (
                  <span className="viz-palette-dynamic" style={{ color: `rgb(${dynamicColor.join(',')})` }}>◆</span>
                ) : (
                  <span className="viz-palette-swatch" style={{
                    background: `linear-gradient(135deg, ${p.colors[0]}, ${p.colors[p.colors.length - 1]})`
                  }} />
                )}
              </button>
            ))}
          </div>

          {/* Intensity */}
          <div className="viz-control-group viz-intensity">
            <span className="material-symbols-outlined viz-intensity-icon">brightness_low</span>
            <input
              type="range" min="0.3" max="2" step="0.05"
              value={intensity}
              onChange={e => { const v = parseFloat(e.target.value); intensityRef.current = v; setIntensity(v); }}
              className="viz-intensity-slider"
            />
            <span className="material-symbols-outlined viz-intensity-icon">brightness_high</span>
          </div>
        </div>

        <div className="canvas-wrapper">
          <canvas ref={canvasRef} className="visualizer-canvas" />
        </div>

        <button
          className={`visualizer-fullscreen-btn ${isFullscreen ? 'fullscreen-btn-floating' : ''}`}
          onClick={() => setIsFullscreen(!isFullscreen)}
          title={isFullscreen ? 'Exit Fullscreen' : 'Enter Fullscreen'}
        >
          <span className="material-symbols-outlined">
            {isFullscreen ? 'fullscreen_exit' : 'fullscreen'}
          </span>
        </button>

      </div>
    </div>
  );

  return isFullscreen ? createPortal(content, document.body) : content;
};

function roundRect(ctx, x, y, w, h, r) {
  if (h <= 0) return;
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.quadraticCurveTo(x + w, y, x + w, y + r);
  ctx.lineTo(x + w, y + h - r);
  ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  ctx.lineTo(x + r, y + h);
  ctx.quadraticCurveTo(x, y + h, x, y + h - r);
  ctx.lineTo(x, y + r);
  ctx.quadraticCurveTo(x, y, x + r, y);
  ctx.closePath();
}

export default Visualizer;
