import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import '../models/listening_session.dart';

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
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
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
  playableUrl TEXT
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
CREATE TABLE daily_stats (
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

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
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
CREATE TABLE daily_stats (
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
  }

  Future<void> insertOrUpdateSong(SongModel song) async {
    if (kIsWeb) return;
    final db = await instance.database;
    await db.insert(
      'songs',
      song.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertSongs(List<SongModel> songs) async {
    if (kIsWeb) return;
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
  }

  Future<List<SongModel>> getAllSongs() async {
    if (kIsWeb) return [];
    final db = await instance.database;
    final result = await db.query('songs');
    return result.map((json) => SongModel.fromMap(json)).toList();
  }

  Future<void> updateSongMetadata(String id, String title, String artist, String? genre) async {
    if (kIsWeb) return;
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
  }

  Future<void> deleteSong(String id) async {
    if (kIsWeb) return;
    final db = await instance.database;
    await db.delete('songs', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearDatabase() async {
    if (kIsWeb) return;
    final db = await instance.database;
    await db.delete('songs');
    await db.delete('listening_sessions');
    await db.delete('daily_stats');
  }

  // --- Listening Sessions ---

  Future<void> insertListeningSession(ListeningSession session) async {
    if (kIsWeb) return;
    final db = await instance.database;
    await db.insert(
      'listening_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ListeningSession>> getUnsyncedSessions() async {
    if (kIsWeb) return [];
    final db = await instance.database;
    final result = await db.query(
      'listening_sessions',
      where: 'synced = ?',
      whereArgs: [0],
    );
    return result.map((json) => ListeningSession.fromMap(json)).toList();
  }

  Future<void> markSessionsAsSynced(List<String> ids) async {
    if (kIsWeb || ids.isEmpty) return;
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
  }

  Future<List<ListeningSession>> getSessionsInDateRange(DateTime start, DateTime end) async {
    if (kIsWeb) return [];
    final db = await instance.database;
    final result = await db.query(
      'listening_sessions',
      where: 'started_at >= ? AND started_at <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'started_at DESC',
    );
    return result.map((json) => ListeningSession.fromMap(json)).toList();
  }

  // --- Daily Stats ---

  Future<void> updateDailyStats(String date, Map<String, dynamic> stats) async {
    if (kIsWeb) return;
    final db = await instance.database;
    stats['date'] = date;
    await db.insert(
      'daily_stats',
      stats,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getDailyStats(String date) async {
    if (kIsWeb) return null;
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
  }
}
