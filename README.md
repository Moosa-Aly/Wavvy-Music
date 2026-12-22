<div align="center">
  <img src="public/wavvy_logo.svg" alt="Wavvy Music logo" width="84" />
  <h1>Wavvy Music</h1>
  <p><strong>A local-first, cross-platform music player for Windows desktop and mobile — built around owning your library, with optional Google Drive sync.</strong></p>
  <p>
    <img src="https://img.shields.io/badge/status-early%20development-orange" alt="Status: Early Development" />
    <img src="https://img.shields.io/badge/desktop-Electron%2042%20%2B%20React%2019-1f2937" alt="Desktop: Electron 42 + React 19" />
    <img src="https://img.shields.io/badge/mobile-Flutter%20%2B%20SQLite%20WAL%2FFTS5-02569B" alt="Mobile: Flutter + SQLite WAL/FTS5" />
    <img src="https://img.shields.io/badge/cloud%20sync-Google%20Drive%20(optional)-34A853" alt="Optional Google Drive Sync" />
    <img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0" />
  </p>
</div>

---

## Why Wavvy?

Most modern music players force a trade-off between polished playback and owning your music. Streaming apps lock listening behind subscriptions, catalogs that disappear, and constant connectivity; lightweight offline players often lack cross-device sync, modern audio tuning, or refined UX.

**Wavvy Music** is a solo-maintained project focused on a **local-first** workflow:
- Play your own audio files (`MP3`, `FLAC`, `WAV`, `OGG`, `M4A`, `AAC`, `WMA`) directly from disk — offline, with no account required.
- Optionally connect your own **Google Drive** account to back up, download, and keep tracks synced across devices without uploading your library to a third-party media server.
- Enjoy a unified dark interface with real DSP audio controls, synced lyrics, and responsive high-refresh playback across desktop and mobile.

---

## Features

### Desktop (`src/` + `electron/`)
- **Dual-Deck A/B Audio Engine**: Equal-power trigonometric crossfading, gapless playback, and idle-slot preloading of the next track through the Web Audio API.
- **10-Band EQ & Audio Processing**: Biquad peaking/shelf filters (`32 Hz`–`16 kHz`) with built-in and custom presets, `DynamicsCompressor` volume normalization, make-up gain, and mono downmix.
- **Procedural Audio Visualizers**: 5 real-time canvas modes (`Aurora`, `Waves`, `Nebula`, `Horizon`, `Silk`).
- **Synced Lyrics**: Live LRC lyrics fetched from [LRCLIB](https://lrclib.net) with click-to-seek timestamps and abortable fetches on rapid track skips.
- **Local Library & Tagging**: Multi-folder scanning, metadata extraction, ID3 tag editing (guarded to `.mp3` so non-MP3 containers are not corrupted), cross-folder deduplication, and playlists backed by IndexedDB.
- **Selective Google Drive Cloud Sync**: Pick specific folders or individual tracks to upload, compare downloads strictly against the `Downloads` folder, and authenticate via RFC 8252 loopback OAuth (`127.0.0.1:0` + PKCE S256) in the system browser.
- **Desktop Polish**: Frameless custom titlebar, compact always-on-top mini player, native desktop track notifications, reduce-motion preference, and Windows NSIS/portable packaging via `electron-builder`.

### Mobile (`mobile/` — Flutter)
- **Local-First Playback & Hardware EQ**: Powered by `just_audio` and Android hardware equalizer support, featuring 10 ISO-calibrated atmospheric presets, 5/10-band toggle, serialized hardware debounce, and up to 6 custom SQLite-persisted presets.
- **Hardened SQLite Storage Engine** (`sqflite`):
  - `WAL` journal mode, `synchronous=NORMAL`, `32 MB` RAM page cache, `temp_store=MEMORY`, `busy_timeout=5000 ms`, `foreign_keys=ON`, and `auto_vacuum=INCREMENTAL`.
  - Explicit column projections (zero `SELECT *`), covering indexes, partial index for downloaded tracks, and foreign-key cascade indexes.
  - Atomic transaction batching and `O(log N)` compound keyset cursor pagination with zero BLOB columns (Android `CursorWindow` safe).
  - Two-tier playback persistence: 60fps in-memory progress ticks, SQLite flushes throttled to `>= 20s` (plus pause/lifecycle/track-end flushes), and a 15-second audition threshold to prevent write storms on rapid skipping.
- **FTS5 Trigram Multi-Script Search**: `tracks_fts` virtual table with auto-sync triggers, query sanitization for English, accented Latin, and Urdu/Arabic scripts, 3-tier query routing, 250ms debounce, and monotonic epoch cancellation.
- **4-Tier Caching & Safe Downloads**: Bounded L1 RAM LRU cache (150 tracks), L2 SQLite lookup, L3 atomic `.tmp` disk audio cache with active-playback eviction immunity, and L4 `300x300` disk artwork cache.
- **Drive Mode & Adaptive UI**: High-contrast driving UI with wakelock, hold-to-scrub seeking HUD, Chameleon album-art palette extraction, Smart Metadata Fixer (MusicBrainz / AcoustID / CoverArt Archive), and guest mode with no mandatory sign-in.
- **Automated Verification**: `86/86` passing Flutter unit and widget tests covering schema migrations (`v1`→`v7`), FTS5 sanitization, keyset pagination, caching invariants, and concurrency edge cases.

> **Architectural Direction (Strategic Pivot):** Wavvy is actively moving away from social features and server-hosted databases toward a pure local-first + user-owned Google Drive (`appDataFolder`) architecture. Social features, Supabase, and Cloud Firestore have already been stripped from the Flutter mobile app; desktop parity removal is queued next.

---

## Tech Stack

| Layer | Technologies |
| :--- | :--- |
| **Desktop** | Electron `42`, React `19`, Vite `8`, Web Audio API, IndexedDB (`idb-keyval`), `music-metadata`, `node-id3`, `lucide-react`, `framer-motion` |
| **Mobile** | Flutter (Dart `^3.12.1`), `just_audio`, `sqflite` (WAL + FTS5), `provider`, `flutter_secure_storage`, `google_sign_in`, `palette_generator`, `wakelock_plus` |
| **Cloud & Services** | Google Drive API (optional backup/sync), LRCLIB (lyrics), MusicBrainz / AcoustID (mobile metadata repair) |
| **Legacy (being phased out on Desktop)** | Supabase & Firebase Firestore (removed on mobile; scheduled for removal on desktop during the local-first pivot) |

---

## Project Structure

```text
Wavvy-Music/
├── electron/          # Electron main process, IPC handlers, preload, OAuth loopback, window controls
├── src/
│   ├── components/    # Shared UI (MediaBar, Sidebar, QueuePanel, CustomTitlebar, modals)
│   ├── hooks/         # Custom React hooks
│   ├── store/         # Context providers (Audio, Auth, Settings, Playlist, etc.)
│   ├── utils/         # Drive sync, Electron bridge, audio/metadata helpers
│   └── views/         # Home, Search, FolderBrowser, Effects, Lyrics, Visualizer, Settings, etc.
├── mobile/
│   ├── lib/           # Flutter screens, services (SQLite, audio, cache, Drive, EQ), models, widgets
│   ├── plugins/       # Vendored on_audio_query_android (Java 17 / compileSdk 36 compatibility)
│   └── test/          # Unit & widget tests (SQLite, caching, audio concurrency, models)
├── public/            # Static assets and branding
├── package.json       # Desktop scripts and electron-builder config
└── vite.config.js     # Vite + Electron plugin configuration
```

---

## Getting Started

### Prerequisites
- **Desktop**: Node.js `20+` and npm
- **Mobile**: Flutter SDK (with Dart `^3.12.1`), JDK 17, and Android SDK 36 (for Android builds)

### Desktop App
```bash
npm install

# Run Vite + Electron in development
npm run electron:dev

# Run web preview only
npm run dev

# Lint
npm run lint

# Build production bundle & Windows installer (NSIS / portable)
npm run electron:build
```

### Mobile App (Flutter)
```bash
cd mobile
flutter pub get

# Run automated tests and static analysis
flutter test
flutter analyze

# Build Android debug APK
flutter build apk --debug

# Build signed release APK (requires your own local android/key.properties & keystore)
flutter build apk --release
```

> **Note:** Cloud sync and Google sign-in require your own OAuth credentials. Offline local playback works without configuring any cloud credentials. Never commit `.env`, `*.jks`, or `mobile/android/key.properties`.

---

## Current Status & Roadmap

Wavvy Music is in **early solo development** and has not yet published a tagged public release. Current engineering priorities before `v1.0.0` public release include:

- **Desktop Security Hardening**: Strict `realpath`/`path.relative` containment on `wavvy-file://` and file IPC handlers, CSP tightening, IPC sender validation, enabling `sandbox: true`, removing hardcoded OAuth client secrets, and DPoP-aligned token hardening.
- **Audio & React Performance**: Moving crossfade ramps off `requestAnimationFrame` onto Web Audio clock scheduling (`setValueCurveAtTime`), memoizing `AudioContext` and library lookups, and virtualizing large track lists.
- **Completing the Local-First Pivot**: Removing remaining social/server dependencies (Supabase & Firestore) from desktop to match mobile, and standardizing bidirectional sync on Google Drive `appDataFolder`.
- **Mobile & Release Readiness**: Direct Google Drive HTTP Range streaming, iOS bundle/config parity, aligning EQ slider UI clamping, replacing the vendored `on_audio_query_android` plugin workaround, adding desktop tests, and setting up GitHub Actions CI (`eslint`, `flutter analyze`, `flutter test`).

---

## Contributing

Issues, bug reports, and architecture suggestions are welcome. Because the project is still undergoing security hardening and the local-first refactor, please open an issue before submitting large pull requests so changes stay aligned with the roadmap.

---

## License

Licensed under the [Apache License, Version 2.0](LICENSE). Copyright 2026 Muhammad Moosa Ali.

> Vendored dependency notice: `mobile/plugins/on_audio_query_android` remains under its original BSD 3-Clause License (see `mobile/plugins/on_audio_query_android/LICENSE`).
