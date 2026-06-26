import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';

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
      version: 1,
      onCreate: _createDB,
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
  }
}
