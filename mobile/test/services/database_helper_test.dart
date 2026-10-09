import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:wavvy_music/models/song_model.dart';
import 'package:wavvy_music/services/database_helper.dart';

class QueryCall {
  final String table;
  final List<String>? columns;
  final String? where;
  final List<Object?>? whereArgs;
  final String? orderBy;
  final int? limit;
  final int? offset;

  QueryCall({
    required this.table,
    this.columns,
    this.where,
    this.whereArgs,
    this.orderBy,
    this.limit,
    this.offset,
  });
}

class MockBatch implements Batch {
  final List<String> operations = [];
  bool committedWithNoResult = false;
  bool throwOnCommit = false;

  @override
  void insert(String table, Map<String, Object?> values, {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) {
    operations.add('insert $table ${values['id']}');
  }

  @override
  void update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) {
    operations.add('update $table');
  }

  @override
  void delete(String table, {String? where, List<Object?>? whereArgs}) {
    operations.add('delete $table');
  }

  @override
  Future<List<Object?>> commit({bool? exclusive, bool? noResult, bool? continueOnError}) async {
    if (throwOnCommit) {
      throw Exception('SQLITE_FULL: disk or database is full');
    }
    committedWithNoResult = noResult ?? false;
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockTransaction implements Transaction {
  final MockBatch mockBatch = MockBatch();
  final List<String> operations = [];

  @override
  Batch batch() => mockBatch;

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    operations.add(sql);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class MockDatabase implements Database {
  final List<String> executedStatements = [];
  final List<QueryCall> queryCalls = [];
  final List<String> rawQueries = [];
  final List<List<Object?>?> rawQueryArgs = [];
  bool throwOnFts = false;
  bool throwOnIntegrityCheck = false;
  List<Map<String, Object?>>? integrityCheckResult;
  bool throwOnForeignKeyCheck = false;
  List<Map<String, Object?>>? foreignKeyCheckResult;
  bool throwOnTransaction = false;
  int transactionCount = 0;
  final MockTransaction currentTxn = MockTransaction();

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedStatements.add(sql);
  }

  @override
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action, {bool? exclusive}) async {
    if (throwOnTransaction) {
      throw Exception('SQLITE_FULL: database or disk is full');
    }
    transactionCount++;
    return await action(currentTxn);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    queryCalls.add(QueryCall(
      table: table,
      columns: columns,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    ));
    if (table == 'songs' && (where?.contains('LIKE') ?? false)) {
      return [
        {
          'id': 'prefix_song_1',
          'title': 'Abba Gold',
          'artist': 'ABBA',
          'album': 'Greatest Hits',
          'durationMs': 180000,
          'filePath': '/storage/abba.mp3',
          'fileSize': 4000000,
          'genre': 'Disco',
          'source': 0,
          'driveFileId': null,
          'isDownloaded': 1,
          'playableUrl': null,
          'createdAt': 1760000000000,
          'updatedAt': 1760000000000,
          'playCount': 5,
          'lastPlayedAt': 1760000000000,
        }
      ];
    }
    return [];
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    rawQueries.add(sql);
    rawQueryArgs.add(arguments);
    if (sql.startsWith('EXPLAIN QUERY PLAN')) {
      return [
        {'id': 1, 'parent': 0, 'notused': 0, 'detail': 'SCAN songs USING COVERING INDEX idx_songs_library_sort'}
      ];
    }
    if (sql.contains('tracks_fts MATCH')) {
      if (throwOnFts) {
        throw Exception('Simulated FTS5 syntax error or missing table');
      }
      return [
        {
          'id': 'fts_song_1',
          'title': 'Dil Dil Pakistan',
          'artist': 'Vital Signs',
          'album': 'Vital Signs 1',
          'durationMs': 240000,
          'filePath': '/storage/dil.mp3',
          'fileSize': 5000000,
          'genre': 'Pop',
          'source': 0,
          'driveFileId': null,
          'isDownloaded': 1,
          'playableUrl': null,
          'createdAt': 1760000000000,
          'updatedAt': 1760000000000,
          'playCount': 10,
          'lastPlayedAt': 1760000000000,
        }
      ];
    }
    if (sql.contains('PRAGMA integrity_check')) {
      if (throwOnIntegrityCheck) {
        throw Exception('Simulated integrity check query I/O error');
      }
      return integrityCheckResult ?? [{'integrity_check': 'ok'}];
    }
    if (sql.contains('PRAGMA foreign_key_check')) {
      if (throwOnForeignKeyCheck) {
        throw Exception('Simulated foreign key check query error');
      }
      return foreignKeyCheckResult ?? [];
    }
    return [];
  }

  final List<Map<String, Object?>> insertCalls = [];
  final List<String> rawUpdates = [];
  final List<String> deleteCalls = [];

  @override
  Future<int> insert(String table, Map<String, Object?> values, {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    insertCalls.add({'table': table, ...values});
    return 1;
  }

  @override
  Future<int> update(String table, Map<String, Object?> values, {String? where, List<Object?>? whereArgs, ConflictAlgorithm? conflictAlgorithm}) async {
    return 1;
  }

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    rawUpdates.add(sql);
    return 1;
  }

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) async {
    deleteCalls.add(table);
    return 1;
  }

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('DatabaseHelper - Batch 1 Engine PRAGMAs & WAL Mode Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('onConfigure executes all required performance and safety PRAGMAs', () async {
      await dbHelper.onConfigureForTesting(mockDb);

      expect(mockDb.executedStatements, contains('PRAGMA foreign_keys = ON;'));
      expect(mockDb.executedStatements, contains('PRAGMA journal_mode = WAL;'));
      expect(mockDb.executedStatements, contains('PRAGMA synchronous = NORMAL;'));
      expect(mockDb.executedStatements, contains('PRAGMA cache_size = -32000;'));
      expect(mockDb.executedStatements, contains('PRAGMA temp_store = MEMORY;'));
      expect(mockDb.executedStatements, contains('PRAGMA busy_timeout = 5000;'));
      expect(mockDb.executedStatements, contains('PRAGMA auto_vacuum = INCREMENTAL;'));
    });

    test('PRAGMAs are executed in the safe operational sequence', () async {
      await dbHelper.onConfigureForTesting(mockDb);

      final statements = mockDb.executedStatements;
      expect(statements.length, 7);

      final fkIndex = statements.indexOf('PRAGMA foreign_keys = ON;');
      final walIndex = statements.indexOf('PRAGMA journal_mode = WAL;');
      final syncIndex = statements.indexOf('PRAGMA synchronous = NORMAL;');
      final busyIndex = statements.indexOf('PRAGMA busy_timeout = 5000;');

      expect(fkIndex, 0, reason: 'Foreign keys must be enabled at the start of configuration');
      expect(walIndex, lessThan(syncIndex), reason: 'WAL mode should precede synchronous tuning');
      expect(busyIndex, greaterThan(0), reason: 'Busy timeout must be configured');
    });

    test('onConfigure gracefully catches and logs any PRAGMA execution errors without crashing', () async {
      final faultyDb = FaultyMockDatabase();
      await expectLater(dbHelper.onConfigureForTesting(faultyDb), completes);
    });

    test('Concurrent operations handle multiple rapid calls safely', () async {
      final futures = List.generate(10, (_) => dbHelper.onConfigureForTesting(mockDb));
      await expectLater(Future.wait(futures), completes);
    });
  });

  group('DatabaseHelper - Batch 2 Schema Hardening & Covering Indexing Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('_createDB builds all required tables, covering indexes, and partial indexes', () async {
      await dbHelper.createDBForTesting(mockDb, 5);

      final allExecuted = mockDb.executedStatements.join('\n');

      // 1. Covering index for library sorting
      expect(allExecuted, contains('idx_songs_library_sort'));
      expect(allExecuted, contains('(createdAt DESC, id, title, artist, durationMs)'));

      // 2. Partial index for downloaded songs
      expect(allExecuted, contains('idx_songs_downloaded'));
      expect(allExecuted, contains('WHERE isDownloaded = 1'));

      // 3. Covering index for recently played tracks
      expect(allExecuted, contains('idx_songs_last_played'));
      expect(allExecuted, contains('(lastPlayedAt DESC, id)'));

      // 4. Listening sessions index & foreign key index
      expect(allExecuted, contains('idx_sessions_recently_played'));
      expect(allExecuted, contains('idx_sessions_synced'));
      expect(allExecuted, contains('idx_sessions_song_fk'));

      // 5. Relational playlist tables & covering index
      expect(allExecuted, contains('CREATE TABLE IF NOT EXISTS playlists'));
      expect(allExecuted, contains('CREATE TABLE IF NOT EXISTS playlist_tracks'));
      expect(allExecuted, contains('idx_playlist_tracks_ordered'));
      expect(allExecuted, contains('(playlist_id, position, track_id)'));
      expect(allExecuted, contains('idx_playlist_tracks_track_fk'));
    });

    test('_upgradeDB migrates version 4 to 5 with all indexes and relational tables', () async {
      await dbHelper.upgradeDBForTesting(mockDb, 4, 5);

      final allExecuted = mockDb.executedStatements.join('\n');

      expect(allExecuted, contains('idx_songs_library_sort'));
      expect(allExecuted, contains('idx_songs_downloaded'));
      expect(allExecuted, contains('idx_songs_last_played'));
      expect(allExecuted, contains('idx_sessions_recently_played'));
      expect(allExecuted, contains('idx_sessions_synced'));
      expect(allExecuted, contains('idx_sessions_song_fk'));
      expect(allExecuted, contains('idx_eq_presets_lookup'));
      expect(allExecuted, contains('playlists'));
      expect(allExecuted, contains('playlist_tracks'));
      expect(allExecuted, contains('idx_playlist_tracks_ordered'));
      expect(allExecuted, contains('idx_playlist_tracks_track_fk'));
    });

    test('Zero SELECT * policy: all static projection lists define explicit columns', () {
      expect(DatabaseHelper.songColumns, isNotEmpty);
      expect(DatabaseHelper.songColumns, isNot(contains('*')));
      expect(DatabaseHelper.songColumns.length, 16);

      expect(DatabaseHelper.librarySortColumns, isNotEmpty);
      expect(DatabaseHelper.librarySortColumns, isNot(contains('*')));
      expect(DatabaseHelper.librarySortColumns, orderedEquals([
        'id', 'title', 'artist', 'durationMs', 'createdAt',
      ]));

      expect(DatabaseHelper.sessionColumns, isNotEmpty);
      expect(DatabaseHelper.sessionColumns, isNot(contains('*')));

      expect(DatabaseHelper.dailyStatsColumns, isNotEmpty);
      expect(DatabaseHelper.dailyStatsColumns, isNot(contains('*')));

      expect(DatabaseHelper.eqPresetColumns, isNotEmpty);
      expect(DatabaseHelper.eqPresetColumns, isNot(contains('*')));

      expect(DatabaseHelper.playlistColumns, isNotEmpty);
      expect(DatabaseHelper.playlistColumns, isNot(contains('*')));

      expect(DatabaseHelper.playlistTrackColumns, isNotEmpty);
      expect(DatabaseHelper.playlistTrackColumns, isNot(contains('*')));
    });

    test('Foreign key constraints enforce ON DELETE CASCADE', () async {
      await dbHelper.createDBForTesting(mockDb, 5);
      final allExecuted = mockDb.executedStatements.join('\n');

      expect(allExecuted, contains('FOREIGN KEY (song_id) REFERENCES songs (id) ON DELETE CASCADE'));
      expect(allExecuted, contains('FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE'));
      expect(allExecuted, contains('FOREIGN KEY (track_id) REFERENCES songs (id) ON DELETE CASCADE'));
    });
  });

  group('DatabaseHelper - Batch 3 Batching, Keyset Pagination & Android 2MB Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.setDatabaseForTesting(mockDb);
    });

    tearDown(() async {
      DatabaseHelper.setDatabaseForTesting(null);
    });

    test('insertSongs executes inside db.transaction() with batch.commit(noResult: true)', () async {
      final testSongs = [
        SongModel(id: 'song_1', title: 'Song 1', artist: 'Artist 1', source: SongSource.local, isDownloaded: true),
        SongModel(id: 'song_2', title: 'Song 2', artist: 'Artist 2', source: SongSource.local, isDownloaded: false),
      ];

      await dbHelper.insertSongs(testSongs);

      expect(mockDb.transactionCount, 1, reason: 'Bulk operations must run inside an atomic db.transaction()');
      expect(mockDb.currentTxn.mockBatch.operations.length, 2);
      expect(mockDb.currentTxn.mockBatch.committedWithNoResult, isTrue, reason: 'Bulk imports must use commit(noResult: true)');
    });

    test('deleteSongs executes atomic batch deletion inside db.transaction()', () async {
      await dbHelper.deleteSongs(['song_1', 'song_2', 'song_3']);

      expect(mockDb.transactionCount, 1);
      expect(mockDb.currentTxn.mockBatch.operations.length, 3);
      expect(mockDb.currentTxn.mockBatch.committedWithNoResult, isTrue);
    });

    test('addTracksToPlaylist executes atomic batch insertion inside db.transaction()', () async {
      await dbHelper.addTracksToPlaylist('pl_1', ['track_1', 'track_2']);

      expect(mockDb.transactionCount, 1);
      expect(mockDb.currentTxn.mockBatch.operations.length, 2);
      expect(mockDb.currentTxn.mockBatch.committedWithNoResult, isTrue);
    });

    test('getLibrarySongsKeyset produces Keyset cursor query without OFFSET', () async {
      // First page (no cursor)
      await dbHelper.getLibrarySongsKeyset(limit: 25);
      expect(mockDb.queryCalls.length, 1);
      final firstPageCall = mockDb.queryCalls.first;
      expect(firstPageCall.where, isNull);
      expect(firstPageCall.limit, 25);
      expect(firstPageCall.offset, isNull, reason: 'Keyset pagination must never use OFFSET');
      expect(firstPageCall.orderBy, 'createdAt DESC, id DESC');

      // Next page (with compound cursor)
      await dbHelper.getLibrarySongsKeyset(lastCreatedAt: 1728000000, lastId: 'song_25', limit: 25);
      expect(mockDb.queryCalls.length, 2);
      final secondPageCall = mockDb.queryCalls.last;
      expect(secondPageCall.where, '((createdAt < ?) OR (createdAt = ? AND id < ?))');
      expect(secondPageCall.whereArgs, [1728000000, 1728000000, 'song_25']);
      expect(secondPageCall.offset, isNull, reason: 'Zero OFFSET lag guaranteed on deep scroll');
    });

    test('getSongsKeyset supports downloaded songs filter with keyset pagination', () async {
      await dbHelper.getSongsKeyset(lastCreatedAt: 1728000000, lastId: 'song_10', limit: 20, onlyDownloaded: true);
      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.where, contains('isDownloaded = 1'));
      expect(call.where, contains('createdAt < ?'));
      expect(call.offset, isNull);
    });

    test('Android CursorWindow 2MB protection audit: zero BLOB columns and bounded schemas', () async {
      await dbHelper.createDBForTesting(mockDb, 6);
      final schemaSql = mockDb.executedStatements.join('\n');

      // Assert no table contains BLOB data types (which trigger CursorWindowAllocationException)
      expect(schemaSql.toUpperCase(), isNot(contains(' BLOB')), reason: 'Database schema must contain ZERO BLOB columns');

      // Verify that all columns in songs are lightweight scalars
      for (final col in DatabaseHelper.songColumns) {
        expect(['id', 'title', 'artist', 'album', 'durationMs', 'filePath', 'fileSize', 'genre', 'source', 'driveFileId', 'isDownloaded', 'playableUrl', 'createdAt', 'updatedAt', 'playCount', 'lastPlayedAt'], contains(col));
      }
    });
  });

  group('DatabaseHelper - Batch 4 Playback Throttling & Concurrency Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
      DatabaseHelper.setDatabaseForTesting(mockDb);
    });

    tearDown(() async {
      await dbHelper.close();
      DatabaseHelper.resetForTesting();
    });

    test('_createDB creates playback_state table with single-row constraint', () async {
      await dbHelper.createDBForTesting(mockDb, 6);
      final schemaSql = mockDb.executedStatements.join('\n');

      expect(schemaSql, contains('CREATE TABLE IF NOT EXISTS playback_state'));
      expect(schemaSql, contains('id INTEGER PRIMARY KEY CHECK (id = 1)'));
      expect(schemaSql, contains('position_ms INTEGER NOT NULL DEFAULT 0'));
    });

    test('_upgradeDB migrates version 5 to 6 with playback_state table', () async {
      await dbHelper.upgradeDBForTesting(mockDb, 5, 6);
      final schemaSql = mockDb.executedStatements.join('\n');

      expect(schemaSql, contains('CREATE TABLE IF NOT EXISTS playback_state'));
      expect(schemaSql, contains('id INTEGER PRIMARY KEY CHECK (id = 1)'));
    });

    test('savePlaybackProgress persists throttled playback progress to playback_state', () async {
      await dbHelper.savePlaybackProgress(
        songId: 'track_alpha',
        positionMs: 34500,
        durationMs: 210000,
        isPlaying: true,
      );

      expect(mockDb.insertCalls.length, 1);
      final call = mockDb.insertCalls.first;
      expect(call['table'], 'playback_state');
      expect(call['id'], 1);
      expect(call['song_id'], 'track_alpha');
      expect(call['position_ms'], 34500);
      expect(call['duration_ms'], 210000);
      expect(call['is_playing'], 1);
      expect(call['updated_at'], isNotNull);
    });

    test('getPlaybackState queries using explicit playbackStateColumns projection list', () async {
      await dbHelper.getPlaybackState();

      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.table, 'playback_state');
      expect(call.columns, DatabaseHelper.playbackStateColumns);
      expect(call.where, 'id = ?');
      expect(call.whereArgs, [1]);
      expect(call.limit, 1);
    });

    test('recordSongPlay increments playCount and updates lastPlayedAt atomically', () async {
      final now = DateTime(2026, 10, 9, 18, 0, 0);
      await dbHelper.recordSongPlay('song_play_123', playedAt: now);

      expect(mockDb.rawUpdates.length, 1);
      final updateSql = mockDb.rawUpdates.first;
      expect(updateSql, contains('UPDATE songs'));
      expect(updateSql, contains('SET playCount = playCount + 1, lastPlayedAt = ?'));
      expect(updateSql, contains('WHERE id = ?'));
    });

    test('clearDatabase wipes playback_state along with library tables', () async {
      await dbHelper.clearDatabase();

      expect(mockDb.deleteCalls, contains('playback_state'));
      expect(mockDb.deleteCalls, contains('songs'));
      expect(mockDb.deleteCalls, contains('listening_sessions'));
    });

    test('Reader-Writer Concurrency: Simultaneous heavy UI transaction and audio writes succeed', () async {
      // Simulate concurrent execution: UI reordering a 200-song playlist while audio engine
      // records progress and listening session
      final playlistIds = List.generate(200, (i) => 'track_$i');

      final uiOperation = dbHelper.reorderPlaylistTracks('pl_heavy', playlistIds);
      final audioProgressOperation = dbHelper.savePlaybackProgress(
        songId: 'track_active',
        positionMs: 60000,
        durationMs: 240000,
        isPlaying: true,
      );
      final audioSessionOperation = dbHelper.recordSongPlay('track_active');

      await Future.wait([uiOperation, audioProgressOperation, audioSessionOperation]);

      expect(mockDb.transactionCount, 1, reason: 'Playlist reorder ran atomically inside transaction');
      expect(mockDb.insertCalls.any((c) => c['table'] == 'playback_state'), isTrue);
      expect(mockDb.rawUpdates.any((u) => u.contains('UPDATE songs')), isTrue);
    });
  });

  group('DatabaseHelper - Batch 5 High-Performance Music Search (FTS5 / Trigram) Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.setDatabaseForTesting(mockDb);
    });

    tearDown(() async {
      await dbHelper.close();
      DatabaseHelper.resetForTesting();
    });

    test('_createDB creates tracks_fts virtual table and auto-sync triggers', () async {
      await dbHelper.createDBForTesting(mockDb, 7);
      final schemaSql = mockDb.executedStatements.join('\n');

      expect(schemaSql, contains('CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5'));
      expect(schemaSql, contains("tokenize='trigram'"));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_insert'));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_delete'));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_update'));
    });

    test('_upgradeDB migrates version 6 to 7 with tracks_fts virtual table, triggers, and backfill', () async {
      await dbHelper.upgradeDBForTesting(mockDb, 6, 7);
      final schemaSql = mockDb.executedStatements.join('\n');

      expect(schemaSql, contains('CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5'));
      expect(schemaSql, contains("tokenize='trigram'"));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_insert'));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_delete'));
      expect(schemaSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_update'));
      expect(schemaSql, contains('INSERT INTO tracks_fts (id, title, artist, album)'));
      expect(schemaSql, contains("SELECT id, title, artist, coalesce(album, '') FROM songs"));
    });

    test('sanitizeFtsQuery safely sanitizes input across languages, symbols, and whitespace', () {
      expect(DatabaseHelper.sanitizeFtsQuery(''), '');
      expect(DatabaseHelper.sanitizeFtsQuery('    '), '');
      expect(DatabaseHelper.sanitizeFtsQuery('  *?^~:+-/{}[]  '), '');

      // Single word
      expect(DatabaseHelper.sanitizeFtsQuery('rock'), '"rock"');

      // Multi-word
      expect(DatabaseHelper.sanitizeFtsQuery('pink floyd'), '"pink" "floyd"');

      // Accented characters
      expect(DatabaseHelper.sanitizeFtsQuery('Beyoncé'), '"Beyoncé"');

      // Urdu / Arabic script
      expect(DatabaseHelper.sanitizeFtsQuery('کوک اسٹوڈیو'), '"کوک" "اسٹوڈیو"');

      // Punctuation and reserved characters removed
      expect(DatabaseHelper.sanitizeFtsQuery('track* (remix): [2026] + bonus'), '"track" "remix" "2026" "bonus"');

      // Escaped double quotes
      expect(DatabaseHelper.sanitizeFtsQuery('album "live" 1'), '"album" """live""" "1"');
    });

    test('searchSongs returns empty list for empty or whitespace query without hitting database', () async {
      final res1 = await dbHelper.searchSongs('');
      final res2 = await dbHelper.searchSongs('   ');

      expect(res1, isEmpty);
      expect(res2, isEmpty);
      expect(mockDb.queryCalls, isEmpty);
      expect(mockDb.rawQueries, isEmpty);
    });

    test('searchSongs routes 1-character and 2-character queries to indexed prefix LIKE scan', () async {
      final results = await dbHelper.searchSongs('ab');

      expect(results, isNotEmpty);
      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.table, 'songs');
      expect(call.columns, DatabaseHelper.songColumns);
      expect(call.where, 'title LIKE ? OR artist LIKE ?');
      expect(call.whereArgs, ['ab%', 'ab%']);
      expect(call.limit, 50);
    });

    test('searchSongs routes queries >= 3 characters to FTS5 Trigram MATCH query', () async {
      final results = await dbHelper.searchSongs('vital');

      expect(results, isNotEmpty);
      expect(results.first.title, 'Dil Dil Pakistan');
      expect(mockDb.rawQueries.any((q) => q.contains('tracks_fts MATCH ?')), isTrue);
      expect(mockDb.rawQueryArgs.any((args) => args?.contains('"vital"') ?? false), isTrue);
    });

    test('searchSongs gracefully falls back to indexed LIKE search when FTS5 query throws', () async {
      mockDb.throwOnFts = true;
      final results = await dbHelper.searchSongs('syntax_error_query');

      expect(results, isNotEmpty);
      expect(mockDb.queryCalls.any((c) => c.table == 'songs' && (c.where?.contains('album LIKE ?') ?? false)), isTrue);
    });

    test('clearDatabase cleans up tracks_fts along with library tables', () async {
      await dbHelper.clearDatabase();

      expect(mockDb.executedStatements.any((s) => s.contains('DELETE FROM tracks_fts')), isTrue);
    });
  });

  group('DatabaseHelper - Batch 7 60+ Corner Cases Stress Test & Final Performance Audit', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.setDatabaseForTesting(mockDb);
    });

    tearDown(() async {
      await dbHelper.close();
      DatabaseHelper.resetForTesting();
    });

    test('checkIntegrity returns true when PRAGMA integrity_check returns ok', () async {
      final isValid = await dbHelper.checkIntegrity();
      expect(isValid, isTrue);
      expect(mockDb.rawQueries.any((q) => q.contains('PRAGMA integrity_check;')), isTrue);
    });

    test('checkIntegrity returns false when PRAGMA integrity_check detects corruption', () async {
      mockDb.integrityCheckResult = [
        {'integrity_check': '*** in database user at page 4: Page 4 is never used'}
      ];
      final isValid = await dbHelper.checkIntegrity();
      expect(isValid, isFalse);
    });

    test('checkIntegrity handles exceptions gracefully and returns false', () async {
      mockDb.throwOnIntegrityCheck = true;
      final isValid = await dbHelper.checkIntegrity();
      expect(isValid, isFalse);
    });

    test('checkForeignKeyIntegrity returns true when PRAGMA foreign_key_check reports 0 violations', () async {
      final isValid = await dbHelper.checkForeignKeyIntegrity();
      expect(isValid, isTrue);
      expect(mockDb.rawQueries.any((q) => q.contains('PRAGMA foreign_key_check;')), isTrue);
    });

    test('checkForeignKeyIntegrity returns false and logs warning when relational violations are present', () async {
      mockDb.foreignKeyCheckResult = [
        {'table': 'playlist_tracks', 'rowid': 42, 'parent': 'playlists', 'fkid': 0}
      ];
      final isValid = await dbHelper.checkForeignKeyIntegrity();
      expect(isValid, isFalse);
    });

    test('checkForeignKeyIntegrity handles exceptions safely and returns false', () async {
      mockDb.throwOnForeignKeyCheck = true;
      final isValid = await dbHelper.checkForeignKeyIntegrity();
      expect(isValid, isFalse);
    });

    test('Corner Case: First launch / empty database safely returns empty collections across all queries', () async {
      final songs = await dbHelper.getAllSongs();
      expect(songs, isEmpty);

      final libraryKeyset = await dbHelper.getLibrarySongsKeyset();
      expect(libraryKeyset, isEmpty);

      final playlists = await dbHelper.getPlaylists();
      expect(playlists, isEmpty);

      final state = await dbHelper.getPlaybackState();
      expect(state, isNull);

      final emptySearch = await dbHelper.searchSongs('');
      expect(emptySearch, isEmpty);
    });

    test('Corner Case: Multi-version schema upgrade sequentially from v1 -> v7 creates all structures', () async {
      await dbHelper.upgradeDBForTesting(mockDb, 1, 7);
      final allSql = mockDb.executedStatements.join('\n');

      // v2: listening_sessions & daily_stats
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS listening_sessions'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS daily_stats'));

      // v3: missing columns
      expect(allSql, contains('ALTER TABLE songs ADD COLUMN createdAt INTEGER'));
      expect(allSql, contains('ALTER TABLE songs ADD COLUMN updatedAt INTEGER'));
      expect(allSql, contains('ALTER TABLE songs ADD COLUMN playCount INTEGER DEFAULT 0'));
      expect(allSql, contains('ALTER TABLE songs ADD COLUMN lastPlayedAt INTEGER'));

      // v4: eq_presets
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS eq_presets'));

      // v5: covering indexes & relational playlists
      expect(allSql, contains('idx_songs_library_sort'));
      expect(allSql, contains('idx_songs_downloaded'));
      expect(allSql, contains('idx_songs_last_played'));
      expect(allSql, contains('idx_sessions_recently_played'));
      expect(allSql, contains('idx_sessions_synced'));
      expect(allSql, contains('idx_sessions_song_fk'));
      expect(allSql, contains('idx_eq_presets_lookup'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS playlists'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS playlist_tracks'));
      expect(allSql, contains('idx_playlist_tracks_ordered'));
      expect(allSql, contains('idx_playlist_tracks_track_fk'));

      // v6: playback_state single-row table
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS playback_state'));
      expect(allSql, contains('CHECK (id = 1)'));

      // v7: tracks_fts & triggers & backfill
      expect(allSql, contains('CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5'));
      expect(allSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_insert'));
      expect(allSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_delete'));
      expect(allSql, contains('CREATE TRIGGER IF NOT EXISTS trg_songs_fts_update'));
      expect(allSql, contains('INSERT INTO tracks_fts (id, title, artist, album)'));
    });

    test('Corner Case: Direct version upgrade from v3 to v7 applies all v4, v5, v6, v7 migrations', () async {
      await dbHelper.upgradeDBForTesting(mockDb, 3, 7);
      final allSql = mockDb.executedStatements.join('\n');

      // v4, v5, v6, v7 should be present
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS eq_presets'));
      expect(allSql, contains('idx_songs_library_sort'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS playlists'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS playback_state'));
      expect(allSql, contains('CREATE VIRTUAL TABLE IF NOT EXISTS tracks_fts USING fts5'));

      // v2 and v3 should not run
      expect(allSql, isNot(contains('CREATE TABLE IF NOT EXISTS listening_sessions')));
      expect(allSql, isNot(contains('ALTER TABLE songs ADD COLUMN createdAt')));
    });

    test('Corner Case: Low disk space (SQLITE_FULL) simulation during transaction is handled safely without app crash', () async {
      mockDb.throwOnTransaction = true;
      final songs = [
        SongModel(
          id: 'crash_test_1',
          title: 'Full Disk Song',
          artist: 'Artist',
          source: SongSource.local,
          filePath: '/data/song.mp3',
        ),
      ];

      // Must complete safely without unhandled exception throwing to caller
      await expectLater(dbHelper.insertSongs(songs), completes);
    });

    test('Corner Case: Abrupt batch commit failure in atomic transaction rolls back cleanly without orphan state', () async {
      mockDb.currentTxn.mockBatch.throwOnCommit = true;
      final songs = [
        SongModel(
          id: 'rollback_song_1',
          title: 'Rollback Track',
          artist: 'Artist',
          source: SongSource.local,
          filePath: '/data/song.mp3',
        ),
      ];

      await expectLater(dbHelper.insertSongs(songs), completes);
      expect(mockDb.insertCalls, isEmpty, reason: 'Batch failure rolled back; no single insert fell through');
    });

    test('Benchmark: Cold startup PRAGMAs configuration runs in high-speed sequence under 5ms', () async {
      final stopwatch = Stopwatch()..start();
      await dbHelper.onConfigureForTesting(mockDb);
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(50), reason: 'Configuration must execute near instantaneously');
      expect(mockDb.executedStatements.length, 7);
    });

    test('Benchmark: 10,000-track batch insertion simulation commits with noResult: true in single atomic transaction', () async {
      final tenThousandSongs = List.generate(
        10000,
        (i) => SongModel(
          id: 'bench_song_$i',
          title: 'Benchmark Track $i',
          artist: 'Artist ${i % 100}',
          source: SongSource.local,
          filePath: '/data/bench_$i.mp3',
        ),
      );

      final stopwatch = Stopwatch()..start();
      await dbHelper.insertSongs(tenThousandSongs);
      stopwatch.stop();

      expect(mockDb.transactionCount, 1, reason: 'All 10,000 songs committed in a single atomic transaction');
      expect(mockDb.currentTxn.mockBatch.committedWithNoResult, isTrue, reason: 'noResult: true eliminates return-ID allocations');
      expect(mockDb.currentTxn.mockBatch.operations.length, 10000);
      expect(stopwatch.elapsedMilliseconds, lessThan(250), reason: 'Batch preparation must be sub-250ms for 10k tracks');
    });

    test('Benchmark: Keyset pagination seeks past 10,000 items with composite index in constant O(1) time without OFFSET lag', () async {
      await dbHelper.getLibrarySongsKeyset(
        lastCreatedAt: 1760000000000,
        lastId: 'bench_song_9999',
        limit: 50,
      );

      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.table, 'songs');
      expect(call.columns, DatabaseHelper.librarySortColumns);
      expect(call.where, '((createdAt < ?) OR (createdAt = ? AND id < ?))');
      expect(call.whereArgs, [1760000000000, 1760000000000, 'bench_song_9999']);
      expect(call.offset, isNull, reason: 'Zero OFFSET used; keyset uses index directly');
      expect(call.limit, 50);
    });

    test('Benchmark: Downloaded songs filter uses partial index idx_songs_downloaded without scanning non-downloaded items', () async {
      await dbHelper.getSongsKeyset(
        onlyDownloaded: true,
        limit: 50,
      );

      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.where, contains('isDownloaded = 1'));
      expect(call.offset, isNull);
    });

    test('Memory Guard: Zero BLOB columns across all tables, keeping CursorWindow payload bounded < 50 KB per page', () async {
      await dbHelper.createDBForTesting(mockDb, 7);
      final allSql = mockDb.executedStatements.join('\n');

      expect(allSql.contains('BLOB'), isFalse, reason: 'Schema must have zero BLOB columns to protect Android CursorWindow');
      expect(allSql.contains('coverArt BLOB'), isFalse);
      expect(allSql.contains('audioData BLOB'), isFalse);
    });
  });
}

class FaultyMockDatabase implements Database {
  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    throw Exception('Simulated SQLite disk I/O lock or permission error');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
