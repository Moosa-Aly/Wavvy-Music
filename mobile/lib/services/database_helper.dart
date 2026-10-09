import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../models/listening_session.dart';
import '../utils/logger.dart';
import 'music_cache_service.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('wavvy_songs.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getApplicationDocumentsDirectory();
    final path = join(dbPath.path, filePath);

    return await openDatabase(
      path,
      version: 7,
      onConfigure: _onConfigure,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // --- Explicit Column Projections (Zero SELECT * Policy) ---

  static const List<String> songColumns = [
    'id',
    'title',
    'artist',
    'album',
    'durationMs',
    'filePath',
    'fileSize',
    'genre',
    'source',
    'driveFileId',
    'isDownloaded',
    'playableUrl',
    'createdAt',
    'updatedAt',
    'playCount',
    'lastPlayedAt',
  ];

  static const List<String> librarySortColumns = [
    'id',
    'title',
    'artist',
    'durationMs',
    'createdAt',
  ];

  static const List<String> sessionColumns = [
    'id',
    'song_id',
    'song_title',
    'artist',
    'genre',
    'song_duration_ms',
    'listened_duration_ms',
    'started_at',
    'ended_at',
    'counted_as_play',
    'synced',
  ];

  static const List<String> dailyStatsColumns = [
    'date',
    'total_listen_ms',
    'songs_played',
    'unique_songs',
    'unique_artists',
    'top_genre',
    'top_artist',
  ];

  static const List<String> eqPresetColumns = [
    'id',
    'name',
    'bands',
    'bandMode',
    'isDefault',
    'createdAt',
    'updatedAt',
  ];

  static const List<String> playlistColumns = [
    'id',
    'name',
    'description',
    'cover_path',
    'created_at',
    'updated_at',
  ];

  static const List<String> playlistTrackColumns = [
    'playlist_id',
    'track_id',
    'position',
    'added_at',
  ];

  static const List<String> playbackStateColumns = [
    'id',
    'song_id',
    'position_ms',
    'duration_ms',
    'is_playing',
    'updated_at',
  ];

  Future<void> _onConfigure(Database db) async {
    try {
      // 1. Enforce relational foreign keys
      await db.execute('PRAGMA foreign_keys = ON;');

      // 2. Enable Write-Ahead Logging (WAL) mode for concurrent read/write operations
      await db.execute('PRAGMA journal_mode = WAL;');

      // 3. Set synchronous to NORMAL (safe and performant in WAL mode)
      await db.execute('PRAGMA synchronous = NORMAL;');

      // 4. Set page cache size to ~32MB (-32000 KiB) in RAM to prevent disk I/O thrashing
      await db.execute('PRAGMA cache_size = -32000;');

      // 5. Store temp tables and indices in RAM
      await db.execute('PRAGMA temp_store = MEMORY;');

      // 6. Set busy timeout to 5000ms to avoid SQLITE_BUSY under concurrent lock contention
      await db.execute('PRAGMA busy_timeout = 5000;');

      // 7. Configure incremental auto-vacuum to prevent database file bloat
      await db.execute('PRAGMA auto_vacuum = INCREMENTAL;');

      appLogger.i('DatabaseHelper._onConfigure: SQLite WAL mode and engine PRAGMAs configured');
    } catch (e) {
      appLogger.e('DatabaseHelper._onConfigure failed to apply PRAGMAs: $e');
    }
  }

  @visibleForTesting
  static void resetForTesting() {
    _database = null;
  }

  @visibleForTesting
  static void setDatabaseForTesting(Database? db) {
    _database = db;
  }

  @visibleForTesting
  Future<void> onConfigureForTesting(Database db) async {
    await _onConfigure(db);
  }

  @visibleForTesting
  Future<void> createDBForTesting(Database db, int version) async {
    await _createDB(db, version);
  }

  @visibleForTesting
  Future<void> upgradeDBForTesting(Database db, int oldVersion, int newVersion) async {
    await _upgradeDB(db, oldVersion, newVersion);
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE songs (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  artist TEXT NOT NULL,
  album TEXT,
  durationMs INTEGER,
  filePath TEXT,
  fileSize INTEGER,
  genre TEXT,
  source INTEGER NOT NULL,
  driveFileId TEXT,
  isDownloaded INTEGER NOT NULL,
  playableUrl TEXT,
  createdAt INTEGER,
  updatedAt INTEGER,
  playCount INTEGER DEFAULT 0,
  lastPlayedAt INTEGER
)
''');

    // Covering index for library sorting (replaces full scan with index-only scan)
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_library_sort 
ON songs (createdAt DESC, id, title, artist, durationMs)
''');

    // Partial index for downloaded songs (small index footprint, instant filter)
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_downloaded 
ON songs (createdAt DESC) 
WHERE isDownloaded = 1
''');

    // Covering index for recently played tracks
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_last_played 
ON songs (lastPlayedAt DESC, id)
''');

    await db.execute('''
CREATE TABLE listening_sessions (
  id TEXT PRIMARY KEY,
  song_id TEXT NOT NULL,
  song_title TEXT NOT NULL,
  artist TEXT NOT NULL,
  genre TEXT,
  song_duration_ms INTEGER NOT NULL,
  listened_duration_ms INTEGER NOT NULL,
  started_at TEXT NOT NULL,
  ended_at TEXT NOT NULL,
  counted_as_play INTEGER DEFAULT 0,
  synced INTEGER DEFAULT 0,
  FOREIGN KEY (song_id) REFERENCES songs (id) ON DELETE CASCADE
)
''');

    // Covering index for recently played listening sessions
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_recently_played 
ON listening_sessions (started_at DESC, song_id)
''');

    // Covering index for unsynced session sync queries
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_synced 
ON listening_sessions (synced, started_at DESC)
''');

    // Foreign key index to prevent full table scans on song deletion cascade
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_song_fk 
ON listening_sessions (song_id)
''');

    await db.execute('''
CREATE TABLE IF NOT EXISTS daily_stats (
  date TEXT PRIMARY KEY,
  total_listen_ms INTEGER DEFAULT 0,
  songs_played INTEGER DEFAULT 0,
  unique_songs INTEGER DEFAULT 0,
  unique_artists INTEGER DEFAULT 0,
  top_genre TEXT,
  top_artist TEXT
)
''');

    await db.execute('''
CREATE TABLE IF NOT EXISTS eq_presets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  bands TEXT NOT NULL,
  bandMode INTEGER DEFAULT 10,
  isDefault INTEGER DEFAULT 0,
  createdAt INTEGER NOT NULL,
  updatedAt INTEGER NOT NULL
)
''');

    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_eq_presets_lookup 
ON eq_presets (isDefault, createdAt ASC)
''');

    await db.execute('''
CREATE TABLE IF NOT EXISTS playlists (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  cover_path TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''');

    await db.execute('''
CREATE TABLE IF NOT EXISTS playlist_tracks (
  playlist_id TEXT NOT NULL,
  track_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  added_at INTEGER NOT NULL,
  PRIMARY KEY (playlist_id, track_id),
  FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
  FOREIGN KEY (track_id) REFERENCES songs (id) ON DELETE CASCADE
)
''');

    // Covering index for ordered playlist track rendering: (playlist_id, position, track_id)
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_playlist_tracks_ordered 
ON playlist_tracks (playlist_id, position, track_id)
''');

    // Foreign key index to prevent full table scans when deleting songs
    await db.execute('''
CREATE INDEX IF NOT EXISTS idx_playlist_tracks_track_fk 
ON playlist_tracks (track_id)
''');

    // Batch 4: Playback state table for throttled progress persistence
    await db.execute('''
CREATE TABLE IF NOT EXISTS playback_state (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  song_id TEXT NOT NULL,
  position_ms INTEGER NOT NULL DEFAULT 0,
  duration_ms INTEGER NOT NULL DEFAULT 0,
  is_playing INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL
)
''');

    // Batch 5: FTS5 Trigram virtual table and auto-sync triggers
    try {
      await db.execute('''
CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5(
  id UNINDEXED,
  title,
  artist,
  album,
  tokenize='trigram'
)
''');

      await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_insert AFTER INSERT ON songs BEGIN
  INSERT INTO tracks_fts (id, title, artist, album)
  VALUES (new.id, new.title, new.artist, coalesce(new.album, ''));
END;
''');

      await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_delete AFTER DELETE ON songs BEGIN
  DELETE FROM tracks_fts WHERE id = old.id;
END;
''');

      await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_update AFTER UPDATE OF title, artist, album ON songs BEGIN
  DELETE FROM tracks_fts WHERE id = old.id;
  INSERT INTO tracks_fts (id, title, artist, album)
  VALUES (new.id, new.title, new.artist, coalesce(new.album, ''));
END;
''');
    } catch (e) {
      appLogger.w('FTS5 Trigram table/triggers creation warning: $e');
    }
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
CREATE TABLE IF NOT EXISTS listening_sessions (
  id TEXT PRIMARY KEY,
  song_id TEXT NOT NULL,
  song_title TEXT NOT NULL,
  artist TEXT NOT NULL,
  genre TEXT,
  song_duration_ms INTEGER NOT NULL,
  listened_duration_ms INTEGER NOT NULL,
  started_at TEXT NOT NULL,
  ended_at TEXT NOT NULL,
  counted_as_play INTEGER DEFAULT 0,
  synced INTEGER DEFAULT 0
)
''');

      await db.execute('''
CREATE TABLE IF NOT EXISTS daily_stats (
  date TEXT PRIMARY KEY,
  total_listen_ms INTEGER DEFAULT 0,
  songs_played INTEGER DEFAULT 0,
  unique_songs INTEGER DEFAULT 0,
  unique_artists INTEGER DEFAULT 0,
  top_genre TEXT,
  top_artist TEXT
)
''');
    }

    if (oldVersion < 3) {
      // Add columns that SongModel.toMap() produces but were missing from the
      // original schema — this was the root cause of songs not persisting after
      // app restart (sqflite silently rejected inserts with unknown columns).
      try {
        await db.execute('ALTER TABLE songs ADD COLUMN createdAt INTEGER');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE songs ADD COLUMN updatedAt INTEGER');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE songs ADD COLUMN playCount INTEGER DEFAULT 0');
      } catch (_) {}
      try {
        await db.execute('ALTER TABLE songs ADD COLUMN lastPlayedAt INTEGER');
      } catch (_) {}
    }

    if (oldVersion < 4) {
      await db.execute('''
CREATE TABLE IF NOT EXISTS eq_presets (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  bands TEXT NOT NULL,
  bandMode INTEGER DEFAULT 10,
  isDefault INTEGER DEFAULT 0,
  createdAt INTEGER NOT NULL,
  updatedAt INTEGER NOT NULL
)
''');
    }

    if (oldVersion < 5) {
      // Batch 2: Schema Hardening, Covering Indexes, Partial Indexes, Relational Playlists
      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_library_sort 
ON songs (createdAt DESC, id, title, artist, durationMs)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_downloaded 
ON songs (createdAt DESC) 
WHERE isDownloaded = 1
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_songs_last_played 
ON songs (lastPlayedAt DESC, id)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_recently_played 
ON listening_sessions (started_at DESC, song_id)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_synced 
ON listening_sessions (synced, started_at DESC)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_sessions_song_fk 
ON listening_sessions (song_id)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_eq_presets_lookup 
ON eq_presets (isDefault, createdAt ASC)
''');

      await db.execute('''
CREATE TABLE IF NOT EXISTS playlists (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  cover_path TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
)
''');

      await db.execute('''
CREATE TABLE IF NOT EXISTS playlist_tracks (
  playlist_id TEXT NOT NULL,
  track_id TEXT NOT NULL,
  position INTEGER NOT NULL,
  added_at INTEGER NOT NULL,
  PRIMARY KEY (playlist_id, track_id),
  FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
  FOREIGN KEY (track_id) REFERENCES songs (id) ON DELETE CASCADE
)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_playlist_tracks_ordered 
ON playlist_tracks (playlist_id, position, track_id)
''');

      await db.execute('''
CREATE INDEX IF NOT EXISTS idx_playlist_tracks_track_fk 
ON playlist_tracks (track_id)
''');
    }

    if (oldVersion < 6) {
      // Batch 4: Playback state table for throttled progress persistence
      await db.execute('''
CREATE TABLE IF NOT EXISTS playback_state (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  song_id TEXT NOT NULL,
  position_ms INTEGER NOT NULL DEFAULT 0,
  duration_ms INTEGER NOT NULL DEFAULT 0,
  is_playing INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL
)
''');
    }

    if (oldVersion < 7) {
      // Batch 5: FTS5 Trigram virtual table, auto-sync triggers, and song backfill
      try {
        await db.execute('''
CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5(
  id UNINDEXED,
  title,
  artist,
  album,
  tokenize='trigram'
)
''');

        await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_insert AFTER INSERT ON songs BEGIN
  INSERT INTO tracks_fts (id, title, artist, album)
  VALUES (new.id, new.title, new.artist, coalesce(new.album, ''));
END;
''');

        await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_delete AFTER DELETE ON songs BEGIN
  DELETE FROM tracks_fts WHERE id = old.id;
END;
''');

        await db.execute('''
CREATE TRIGGER IF NOT EXISTS trg_songs_fts_update AFTER UPDATE OF title, artist, album ON songs BEGIN
  DELETE FROM tracks_fts WHERE id = old.id;
  INSERT INTO tracks_fts (id, title, artist, album)
  VALUES (new.id, new.title, new.artist, coalesce(new.album, ''));
END;
''');

        // Backfill existing songs into tracks_fts
        await db.execute('''
INSERT INTO tracks_fts (id, title, artist, album)
SELECT id, title, artist, coalesce(album, '') FROM songs
''');
      } catch (e) {
        appLogger.w('FTS5 Trigram upgrade warning (fallback active): $e');
      }
    }
  }

  Future<void> insertOrUpdateSong(SongModel song) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert(
        'songs',
        song.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.insertOrUpdateSong failed for id=${song.id}: $e');
    }
  }

  Future<void> insertSongs(List<SongModel> songs) async {
    if (kIsWeb || songs.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (var song in songs) {
          batch.insert(
            'songs',
            song.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
      appLogger.i('DatabaseHelper.insertSongs: atomic transaction batch-inserted ${songs.length} songs');
    } catch (e) {
      appLogger.e('DatabaseHelper.insertSongs failed for ${songs.length} songs: $e');
    }
  }

  /// Bulk atomic deletion of songs with reactive cache invalidation
  Future<void> deleteSongs(List<String> ids) async {
    if (kIsWeb || ids.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (var id in ids) {
          batch.delete('songs', where: 'id = ?', whereArgs: [id]);
        }
        await batch.commit(noResult: true);
      });
      // Reactive L1 Cache Invalidation
      MusicCacheService.instance.invalidateSongs(ids);
      appLogger.i('DatabaseHelper.deleteSongs: atomic transaction deleted ${ids.length} songs');
    } catch (e) {
      appLogger.e('DatabaseHelper.deleteSongs failed for ${ids.length} songs: $e');
    }
  }

  Future<List<SongModel>> getAllSongs() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query('songs', columns: songColumns);
      appLogger.i('DatabaseHelper.getAllSongs: ${result.length} rows from SQLite');
      return result.map((json) => SongModel.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getAllSongs failed: $e');
      return [];
    }
  }

  /// Tier 2 Persistent SQLite Lookup:
  /// Queries a single song by ID with explicit projection list.
  Future<SongModel?> getSongById(String id) async {
    if (kIsWeb || id.isEmpty) return null;
    try {
      final db = await instance.database;
      final result = await db.query(
        'songs',
        columns: songColumns,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (result.isNotEmpty) {
        return SongModel.fromMap(result.first);
      }
      return null;
    } catch (e) {
      appLogger.e('DatabaseHelper.getSongById failed for id=$id: $e');
      return null;
    }
  }

  /// Keyset (Cursor) pagination for library display with zero OFFSET lag.
  /// Uses covering index `idx_songs_library_sort` (createdAt DESC, id, title, artist, durationMs)
  /// providing constant O(log N) page seek times regardless of library depth.
  Future<List<Map<String, dynamic>>> getLibrarySongsKeyset({
    int? lastCreatedAt,
    String? lastId,
    int limit = 50,
  }) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      String? whereClause;
      List<Object?>? whereArgs;

      if (lastCreatedAt != null) {
        if (lastId != null) {
          // Compound tie-breaker ensures stable pagination even when tracks share identical timestamps
          whereClause = '((createdAt < ?) OR (createdAt = ? AND id < ?))';
          whereArgs = [lastCreatedAt, lastCreatedAt, lastId];
        } else {
          whereClause = 'createdAt < ?';
          whereArgs = [lastCreatedAt];
        }
      }

      return await db.query(
        'songs',
        columns: librarySortColumns,
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'createdAt DESC, id DESC',
        limit: limit,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.getLibrarySongsKeyset failed: $e');
      return [];
    }
  }

  /// Keyset (Cursor) pagination returning full SongModel objects.
  /// Seamlessly utilizes partial index `idx_songs_downloaded` when onlyDownloaded is true.
  Future<List<SongModel>> getSongsKeyset({
    int? lastCreatedAt,
    String? lastId,
    int limit = 50,
    bool onlyDownloaded = false,
  }) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final whereParts = <String>[];
      final whereArgs = <Object?>[];

      if (onlyDownloaded) {
        whereParts.add('isDownloaded = 1');
      }

      if (lastCreatedAt != null) {
        if (lastId != null) {
          whereParts.add('((createdAt < ?) OR (createdAt = ? AND id < ?))');
          whereArgs.addAll([lastCreatedAt, lastCreatedAt, lastId]);
        } else {
          whereParts.add('createdAt < ?');
          whereArgs.add(lastCreatedAt);
        }
      }

      final whereClause = whereParts.isNotEmpty ? whereParts.join(' AND ') : null;

      final result = await db.query(
        'songs',
        columns: songColumns,
        where: whereClause,
        whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
        orderBy: 'createdAt DESC, id DESC',
        limit: limit,
      );
      return result.map((json) => SongModel.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getSongsKeyset failed: $e');
      return [];
    }
  }

  /// Legacy OFFSET pagination retained for backward compatibility (prefer getLibrarySongsKeyset)
  Future<List<Map<String, dynamic>>> getLibrarySongsSorted({int? limit, int? offset}) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      return await db.query(
        'songs',
        columns: librarySortColumns,
        orderBy: 'createdAt DESC',
        limit: limit,
        offset: offset,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.getLibrarySongsSorted failed: $e');
      return [];
    }
  }

  /// Query downloaded songs using partial index idx_songs_downloaded
  Future<List<SongModel>> getDownloadedSongs() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'songs',
        columns: songColumns,
        where: 'isDownloaded = ?',
        whereArgs: [1],
        orderBy: 'createdAt DESC',
      );
      return result.map((json) => SongModel.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getDownloadedSongs failed: $e');
      return [];
    }
  }

  /// Query recently played songs using covering index idx_songs_last_played
  Future<List<SongModel>> getRecentlyPlayedSongs({int limit = 50}) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'songs',
        columns: songColumns,
        where: 'lastPlayedAt IS NOT NULL AND lastPlayedAt > 0',
        orderBy: 'lastPlayedAt DESC',
        limit: limit,
      );
      return result.map((json) => SongModel.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getRecentlyPlayedSongs failed: $e');
      return [];
    }
  }

  Future<void> updateSongMetadata(String id, String title, String artist, String? genre) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.update(
        'songs',
        {
          'title': title,
          'artist': artist,
          'genre': genre,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      // Reactive L1 Cache Invalidation
      MusicCacheService.instance.invalidateSong(id);
    } catch (e) {
      appLogger.e('DatabaseHelper.updateSongMetadata failed for id=$id: $e');
    }
  }

  Future<void> deleteSong(String id) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete('songs', where: 'id = ?', whereArgs: [id]);
      // Reactive L1 Cache Invalidation
      MusicCacheService.instance.invalidateSong(id);
    } catch (e) {
      appLogger.e('DatabaseHelper.deleteSong failed for id=$id: $e');
    }
  }

  Future<void> clearDatabase() async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete('songs');
      await db.delete('listening_sessions');
      await db.delete('playback_state');
      await db.delete('daily_stats');
      await db.delete('playlist_tracks');
      await db.delete('playlists');
      try {
        await db.execute('DELETE FROM tracks_fts');
      } catch (_) {}
      // Clear all cache layers
      MusicCacheService.instance.clearAll();
    } catch (e) {
      appLogger.e('DatabaseHelper.clearDatabase failed: $e');
    }
  }

  // --- Listening Sessions ---

  Future<void> insertListeningSession(ListeningSession session) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert(
        'listening_sessions',
        session.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.insertListeningSession failed: $e');
    }
  }

  /// Bulk atomic insertion of listening sessions
  Future<void> insertListeningSessions(List<ListeningSession> sessions) async {
    if (kIsWeb || sessions.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (var session in sessions) {
          batch.insert(
            'listening_sessions',
            session.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
      appLogger.i('DatabaseHelper.insertListeningSessions: atomic transaction batch-inserted ${sessions.length} sessions');
    } catch (e) {
      appLogger.e('DatabaseHelper.insertListeningSessions failed for ${sessions.length} sessions: $e');
    }
  }

  Future<List<ListeningSession>> getUnsyncedSessions() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'listening_sessions',
        columns: sessionColumns,
        where: 'synced = ?',
        whereArgs: [0],
      );
      return result.map((json) => ListeningSession.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getUnsyncedSessions failed: $e');
      return [];
    }
  }

  Future<void> markSessionsAsSynced(List<String> ids) async {
    if (kIsWeb || ids.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (String id in ids) {
          batch.update(
            'listening_sessions',
            {'synced': 1},
            where: 'id = ?',
            whereArgs: [id],
          );
        }
        await batch.commit(noResult: true);
      });
    } catch (e) {
      appLogger.e('DatabaseHelper.markSessionsAsSynced failed: $e');
    }
  }

  /// Keyset (Cursor) pagination for listening sessions history
  Future<List<ListeningSession>> getListeningSessionsKeyset({
    String? lastStartedAt,
    String? lastId,
    int limit = 50,
  }) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      String? whereClause;
      List<Object?>? whereArgs;

      if (lastStartedAt != null) {
        if (lastId != null) {
          whereClause = '((started_at < ?) OR (started_at = ? AND id < ?))';
          whereArgs = [lastStartedAt, lastStartedAt, lastId];
        } else {
          whereClause = 'started_at < ?';
          whereArgs = [lastStartedAt];
        }
      }

      final result = await db.query(
        'listening_sessions',
        columns: sessionColumns,
        where: whereClause,
        whereArgs: whereArgs,
        orderBy: 'started_at DESC, id DESC',
        limit: limit,
      );
      return result.map((json) => ListeningSession.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getListeningSessionsKeyset failed: $e');
      return [];
    }
  }

  Future<List<ListeningSession>> getSessionsInDateRange(DateTime start, DateTime end) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'listening_sessions',
        columns: sessionColumns,
        where: 'started_at >= ? AND started_at <= ?',
        whereArgs: [start.toIso8601String(), end.toIso8601String()],
        orderBy: 'started_at DESC',
      );
      return result.map((json) => ListeningSession.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getSessionsInDateRange failed: $e');
      return [];
    }
  }

  // --- Playback State & History Tracking (Batch 4) ---

  /// Persists current playback progress to SQLite with an enforced single-row constraint.
  /// Throttled at the service level to once per 20 seconds or upon pause/stop.
  Future<void> savePlaybackProgress({
    required String songId,
    required int positionMs,
    required int durationMs,
    required bool isPlaying,
  }) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert(
        'playback_state',
        {
          'id': 1,
          'song_id': songId,
          'position_ms': positionMs,
          'duration_ms': durationMs,
          'is_playing': isPlaying ? 1 : 0,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.savePlaybackProgress failed: $e');
    }
  }

  /// Retrieves persisted playback progress for session restore.
  Future<Map<String, dynamic>?> getPlaybackState() async {
    if (kIsWeb) return null;
    try {
      final db = await instance.database;
      final result = await db.query(
        'playback_state',
        columns: playbackStateColumns,
        where: 'id = ?',
        whereArgs: [1],
        limit: 1,
      );
      if (result.isNotEmpty) {
        return result.first;
      }
    } catch (e) {
      appLogger.e('DatabaseHelper.getPlaybackState failed: $e');
    }
    return null;
  }

  /// Atomically increments a song's play count and updates its lastPlayedAt timestamp.
  /// Called only when a track exceeds the 15-second minimum playback threshold.
  Future<void> recordSongPlay(String songId, {DateTime? playedAt}) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      final timestamp = (playedAt ?? DateTime.now()).millisecondsSinceEpoch;
      await db.rawUpdate('''
        UPDATE songs 
        SET playCount = playCount + 1, lastPlayedAt = ?
        WHERE id = ?
      ''', [timestamp, songId]);
    } catch (e) {
      appLogger.e('DatabaseHelper.recordSongPlay failed for id=$songId: $e');
    }
  }

  // --- Daily Stats ---

  Future<void> updateDailyStats(String date, Map<String, dynamic> stats) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      stats['date'] = date;
      await db.insert(
        'daily_stats',
        stats,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.updateDailyStats failed: $e');
    }
  }

  Future<Map<String, dynamic>?> getDailyStats(String date) async {
    if (kIsWeb) return null;
    try {
      final db = await instance.database;
      final result = await db.query(
        'daily_stats',
        columns: dailyStatsColumns,
        where: 'date = ?',
        whereArgs: [date],
      );
      if (result.isNotEmpty) {
        return result.first;
      }
      return null;
    } catch (e) {
      appLogger.e('DatabaseHelper.getDailyStats failed: $e');
      return null;
    }
  }

  // --- EQ Presets ---

  Future<void> insertEqPreset(Map<String, dynamic> preset) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert(
        'eq_presets',
        preset,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      appLogger.i('DatabaseHelper.insertEqPreset: saved "${preset['name']}"');
    } catch (e) {
      appLogger.e('DatabaseHelper.insertEqPreset failed: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCustomEqPresets() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'eq_presets',
        columns: eqPresetColumns,
        where: 'isDefault = ?',
        whereArgs: [0],
        orderBy: 'createdAt ASC',
      );
      appLogger.i('DatabaseHelper.getCustomEqPresets: ${result.length} custom presets');
      return result;
    } catch (e) {
      appLogger.e('DatabaseHelper.getCustomEqPresets failed: $e');
      return [];
    }
  }

  Future<bool> isPresetNameTaken(String name) async {
    if (kIsWeb) return false;
    try {
      final db = await instance.database;
      final result = await db.query(
        'eq_presets',
        columns: ['id'], // Explicit projection: avoid loading bands JSON and metadata
        where: 'name = ?',
        whereArgs: [name],
        limit: 1,
      );
      return result.isNotEmpty;
    } catch (e) {
      appLogger.e('DatabaseHelper.isPresetNameTaken failed: $e');
      return false;
    }
  }

  Future<void> updateEqPresetName(String id, String newName) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.update(
        'eq_presets',
        {
          'name': newName,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      appLogger.i('DatabaseHelper.updateEqPresetName: updated id=$id to "$newName"');
    } catch (e) {
      appLogger.e('DatabaseHelper.updateEqPresetName failed: $e');
    }
  }

  Future<void> deleteEqPreset(String id) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete('eq_presets', where: 'id = ?', whereArgs: [id]);
      appLogger.i('DatabaseHelper.deleteEqPreset: deleted id=$id');
    } catch (e) {
      appLogger.e('DatabaseHelper.deleteEqPreset failed: $e');
    }
  }

  // --- Relational Playlists & Playlist Tracks ---

  Future<void> insertPlaylist(Map<String, dynamic> playlist) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert('playlists', playlist, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      appLogger.e('DatabaseHelper.insertPlaylist failed: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getPlaylists() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      return await db.query('playlists', columns: playlistColumns, orderBy: 'updated_at DESC');
    } catch (e) {
      appLogger.e('DatabaseHelper.getPlaylists failed: $e');
      return [];
    }
  }

  Future<void> deletePlaylist(String id) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete('playlists', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      appLogger.e('DatabaseHelper.deletePlaylist failed: $e');
    }
  }

  Future<void> addTrackToPlaylist(String playlistId, String trackId, int position) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.insert(
        'playlist_tracks',
        {
          'playlist_id': playlistId,
          'track_id': trackId,
          'position': position,
          'added_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.addTrackToPlaylist failed: $e');
    }
  }

  /// Bulk atomic addition of tracks to a playlist using db.transaction and txn.batch
  Future<void> addTracksToPlaylist(String playlistId, List<String> trackIds, {int startingPosition = 0}) async {
    if (kIsWeb || trackIds.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        final now = DateTime.now().millisecondsSinceEpoch;
        for (int i = 0; i < trackIds.length; i++) {
          batch.insert(
            'playlist_tracks',
            {
              'playlist_id': playlistId,
              'track_id': trackIds[i],
              'position': startingPosition + i,
              'added_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
      });
      appLogger.i('DatabaseHelper.addTracksToPlaylist: batch-inserted ${trackIds.length} tracks to $playlistId');
    } catch (e) {
      appLogger.e('DatabaseHelper.addTracksToPlaylist failed: $e');
    }
  }

  /// Bulk atomic reordering of playlist tracks
  Future<void> reorderPlaylistTracks(String playlistId, List<String> orderedTrackIds) async {
    if (kIsWeb || orderedTrackIds.isEmpty) return;
    try {
      final db = await instance.database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (int i = 0; i < orderedTrackIds.length; i++) {
          batch.update(
            'playlist_tracks',
            {'position': i},
            where: 'playlist_id = ? AND track_id = ?',
            whereArgs: [playlistId, orderedTrackIds[i]],
          );
        }
        await batch.commit(noResult: true);
      });
    } catch (e) {
      appLogger.e('DatabaseHelper.reorderPlaylistTracks failed: $e');
    }
  }

  /// Covered query for ordered playlist tracks: only projects track_id
  Future<List<String>> getPlaylistTrackIds(String playlistId) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'playlist_tracks',
        columns: ['track_id'],
        where: 'playlist_id = ?',
        whereArgs: [playlistId],
        orderBy: 'position ASC',
      );
      return result.map((r) => r['track_id'] as String).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getPlaylistTrackIds failed: $e');
      return [];
    }
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete(
        'playlist_tracks',
        where: 'playlist_id = ? AND track_id = ?',
        whereArgs: [playlistId, trackId],
      );
    } catch (e) {
      appLogger.e('DatabaseHelper.removeTrackFromPlaylist failed: $e');
    }
  }

  // --- High-Performance Full-Text Music Search (Batch 5 - FTS5 Trigram) ---

  /// Sanitizes raw search inputs for SQLite FTS5 matching.
  /// Removes reserved FTS5 syntax symbols (*, ?, :, ^, ~, etc.), escapes quotes,
  /// and wraps terms in double quotes for safe trigram substring matching.
  static String sanitizeFtsQuery(String rawQuery) {
    final clean = rawQuery
        .replaceAll('"', '""')
        .replaceAll(RegExp(r'[*?:^~+\-()/{}\[\]]'), ' ')
        .trim();
    if (clean.isEmpty) return '';

    final tokens = clean.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    if (tokens.isEmpty) return '';

    return tokens.map((t) => '"$t"').join(' ');
  }

  /// High-performance music search using FTS5 trigram full-text index with automatic fallback.
  /// Handles non-ASCII, Urdu, Arabic, accents, apostrophes, and punctuation safely.
  Future<List<SongModel>> searchSongs(String query, {int limit = 50}) async {
    if (kIsWeb) return [];
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    try {
      final db = await instance.database;

      // 1. If query is 1 or 2 characters: trigram requires >= 3 chars, so use fast indexed prefix scan
      if (trimmed.length < 3) {
        final prefix = '$trimmed%';
        final results = await db.query(
          'songs',
          columns: songColumns,
          where: 'title LIKE ? OR artist LIKE ?',
          whereArgs: [prefix, prefix],
          orderBy: 'title ASC',
          limit: limit,
        );
        return results.map((m) => SongModel.fromMap(m)).toList();
      }

      // 2. Query length >= 3: Full-Text Search via FTS5 Trigram
      final ftsMatch = sanitizeFtsQuery(trimmed);
      if (ftsMatch.isNotEmpty) {
        try {
          final results = await db.rawQuery('''
            SELECT s.id, s.title, s.artist, s.album, s.durationMs, s.filePath,
                   s.fileSize, s.genre, s.source, s.driveFileId, s.isDownloaded,
                   s.playableUrl, s.createdAt, s.updatedAt, s.playCount, s.lastPlayedAt
            FROM songs s
            JOIN tracks_fts fts ON s.id = fts.id
            WHERE tracks_fts MATCH ?
            ORDER BY rank
            LIMIT ?
          ''', [ftsMatch, limit]);

          if (results.isNotEmpty) {
            return results.map((m) => SongModel.fromMap(m)).toList();
          }
        } catch (ftsError) {
          appLogger.w('FTS5 MATCH failed ("$ftsMatch"), falling back to indexed LIKE: $ftsError');
        }
      }

      // 3. Fallback: Substring search on indexed columns
      final pattern = '%$trimmed%';
      final fallbackResults = await db.query(
        'songs',
        columns: songColumns,
        where: 'title LIKE ? OR artist LIKE ? OR album LIKE ?',
        whereArgs: [pattern, pattern, pattern],
        orderBy: 'playCount DESC, title ASC',
        limit: limit,
      );
      return fallbackResults.map((m) => SongModel.fromMap(m)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.searchSongs failed for "$query": $e');
      return [];
    }
  }

  // --- Query Plan Diagnostic Helper ---

  Future<List<Map<String, dynamic>>> explainQueryPlan(String sql, [List<Object?>? args]) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      return await db.rawQuery('EXPLAIN QUERY PLAN $sql', args);
    } catch (e) {
      appLogger.e('DatabaseHelper.explainQueryPlan failed: $e');
      return [];
    }
  }

  // --- Database Integrity & Diagnostic Helpers (Batch 7) ---

  /// Runs SQLite PRAGMA integrity_check to verify b-tree consistency,
  /// page allocation, and index integrity across all database structures.
  /// Returns true if the database passes with status "ok".
  Future<bool> checkIntegrity() async {
    if (kIsWeb) return true;
    try {
      final db = await instance.database;
      final result = await db.rawQuery('PRAGMA integrity_check;');
      if (result.isNotEmpty) {
        final status = result.first.values.first?.toString().toLowerCase();
        return status == 'ok';
      }
      return false;
    } catch (e) {
      appLogger.e('DatabaseHelper.checkIntegrity failed: $e');
      return false;
    }
  }

  /// Runs SQLite PRAGMA foreign_key_check to verify relational integrity
  /// across all foreign key constraints.
  /// Returns true if no foreign key violations are found.
  Future<bool> checkForeignKeyIntegrity() async {
    if (kIsWeb) return true;
    try {
      final db = await instance.database;
      final violations = await db.rawQuery('PRAGMA foreign_key_check;');
      if (violations.isNotEmpty) {
        appLogger.w('DatabaseHelper.checkForeignKeyIntegrity found violations: $violations');
        return false;
      }
      return true;
    } catch (e) {
      appLogger.e('DatabaseHelper.checkForeignKeyIntegrity failed: $e');
      return false;
    }
  }
}
