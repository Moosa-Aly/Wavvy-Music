import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../models/listening_session.dart';
import '../utils/logger.dart';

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
      version: 4,
      onConfigure: _onConfigure,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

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
  Future<void> onConfigureForTesting(Database db) async {
    await _onConfigure(db);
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
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      Batch batch = db.batch();
      for (var song in songs) {
        batch.insert(
          'songs',
          song.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
      appLogger.i('DatabaseHelper.insertSongs: batch-inserted ${songs.length} songs');
    } catch (e) {
      appLogger.e('DatabaseHelper.insertSongs failed for ${songs.length} songs: $e');
    }
  }

  Future<List<SongModel>> getAllSongs() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query('songs');
      appLogger.i('DatabaseHelper.getAllSongs: ${result.length} rows from SQLite');
      return result.map((json) => SongModel.fromMap(json)).toList();
    } catch (e) {
      appLogger.e('DatabaseHelper.getAllSongs failed: $e');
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
    } catch (e) {
      appLogger.e('DatabaseHelper.updateSongMetadata failed for id=$id: $e');
    }
  }

  Future<void> deleteSong(String id) async {
    if (kIsWeb) return;
    try {
      final db = await instance.database;
      await db.delete('songs', where: 'id = ?', whereArgs: [id]);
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
      await db.delete('daily_stats');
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

  Future<List<ListeningSession>> getUnsyncedSessions() async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'listening_sessions',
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
      
      Batch batch = db.batch();
      for (String id in ids) {
        batch.update(
          'listening_sessions',
          {'synced': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      await batch.commit(noResult: true);
    } catch (e) {
      appLogger.e('DatabaseHelper.markSessionsAsSynced failed: $e');
    }
  }

  Future<List<ListeningSession>> getSessionsInDateRange(DateTime start, DateTime end) async {
    if (kIsWeb) return [];
    try {
      final db = await instance.database;
      final result = await db.query(
        'listening_sessions',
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
}
