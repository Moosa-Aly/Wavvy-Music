import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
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

class MockDatabase implements Database {
  final List<String> executedStatements = [];
  final List<QueryCall> queryCalls = [];
  final List<String> rawQueries = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedStatements.add(sql);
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
    return [];
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(String sql, [List<Object?>? arguments]) async {
    rawQueries.add(sql);
    if (sql.startsWith('EXPLAIN QUERY PLAN')) {
      return [
        {'id': 1, 'parent': 0, 'notused': 0, 'detail': 'SCAN songs USING COVERING INDEX idx_songs_library_sort'}
      ];
    }
    return [];
  }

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
}

class FaultyMockDatabase implements Database {
  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    throw Exception('Simulated SQLite disk I/O lock or permission error');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
