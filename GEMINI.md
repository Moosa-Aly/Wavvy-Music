# Wavvy Music — Agent Guidelines & Architecture Rules

Welcome to the **Wavvy Music** repository. This document serves as the persistent project instruction manual for AI coding assistants operating within this workspace.

---

## 🏛️ Central Documentation Hub (Obsidian Vault)

All architectural standards, technical decisions, engine designs, bug fix post-mortems, and historical daily logs are formally documented inside the local **Obsidian Vault**:

> **Vault Root**: `D:\Wavvy Music\Wavvy Docs\Wavvy`  
> **Entry Hub**: [`D:\Wavvy Music\Wavvy Docs\Wavvy\Home.md`](file:///D:/Wavvy%20Music/Wavvy%20Docs/Wavvy/Home.md)  
> **Feature Roadmap**: [`D:\Wavvy Music\Wavvy Docs\Wavvy\Roadmap.md`](file:///D:/Wavvy%20Music/Wavvy%20Docs/Wavvy/Roadmap.md)

---

## 🧭 Standard Operating Procedure (SOP) for Every Conversation

When tasked with debugging, reviewing, or extending any part of the Wavvy codebase:

### 1. Mandatory Pre-Flight Reading
Before making assumptions or modifying code, consult the relevant documentation in `Wavvy Docs\Wavvy\`:
* **General Architecture**: Read `Architecture/Full Project Architecture Review.md` and `Architecture/Audio Engine Pipeline.md`.
* **Audio Engine & DSP**: Read `Architecture/Crossfade & Gapless Playback Engine.md` and `Architecture/Volume Normalization & Audio Effects.md`.
* **Cloud Sync**: Read `Architecture/Google Drive Cloud Sync Architecture.md`.
* **Database & Auth Security**: Read `Architecture/Supabase RLS Security Architecture.md` and `Architecture/Supabase RLS Migration Script.md`.
* **Desktop IPC & Notifications**: Read `Architecture/Desktop Notifications & Electron IPC.md`.
* **Known Regressions & Past Fixes**: Read `Bug Fixes/Initial Audit 49 Issues Tracker.md`.

### 2. Implementation Rules & Constraints
* **Audio Engine**: Never replace the dual-deck A/B model with a single `<audio>` element; preserve equal-power trigonometric crossfading ($\cos^2\theta + \sin^2\theta = 1.0$) and idle-slot preloading (`preloadNextTrack`).
* **Supabase Queries**: All database queries must run under the `authenticated` role using the Google ID Token bridge. Never revert policies to permissive `TO anon`.
* **Google Drive Sync**: All uploads and comparisons must perform triple-tier matching (`preferredName`, `originalName`, and `Title & Artist`) against live Drive files; downloads must strictly compare against the `Downloads` folder.
* **Profile Sync**: Respect the 30-second debounced quiet buffer, dirty checking, and character limits (32 for name, 160 for bio) in `ProfileSettings.jsx`.
* **Guest Mode**: Keep guest mode clean (read-only placeholders for `@guest` and `Guest`, no leaked Gmail addresses, no spinning loaders in `AnonymousMusicStats`).

### 3. Post-Task Documentation Obligation
After completing any feature or fixing any bug:
1. Document the solution in a dedicated note inside `Bug Fixes/` or `Architecture/` if significant.
2. Update the tracking status in `Bug Fixes/Initial Audit 49 Issues Tracker.md`.
3. Add a log entry to today's file in `Daily Logs/YYYY-MM-DD.md`.
4. Keep `Home.md` and `Roadmap.md` in sync.
5. Create a descriptive, semantic Git commit with clear bullet points documenting the work accomplished.

---

## 📂 Vault Map Quick Reference

| Directory | Purpose | Key Files |
| :--- | :--- | :--- |
| `Architecture/` | Technical design specifications | `Crossfade & Gapless Playback Engine.md`<br>`Volume Normalization & Audio Effects.md`<br>`Desktop Notifications & Electron IPC.md`<br>`Supabase RLS Security Architecture.md`<br>`Google Drive Cloud Sync Architecture.md` |
| `Bug Fixes/` | Root-cause analysis and post-mortems | `Initial Audit 49 Issues Tracker.md`<br>`Critical Bugs 2, 3, and 4 Resolution.md`<br>`Auth, Profile Sync & Guest Mode Polish.md`<br>`Google Drive Token Expiry & Storage Auto-Sync.md`<br>`Library Rescan Infinite Spinner.md`<br>`Desktop Notification Regression.md` |
| `Daily Logs/` | Chronological session journals | `2026-09-26.md`, `2026-09-27.md`, `2026-09-28.md` |
