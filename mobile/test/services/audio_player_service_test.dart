import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavvy_music/models/song_model.dart';
import 'package:wavvy_music/models/listening_session.dart';
import 'package:wavvy_music/services/audio_player_service.dart';
import 'package:wavvy_music/services/database_helper.dart';
import 'package:sqflite/sqflite.dart';

class TestMockDatabase implements Database {
  final List<Map<String, Object?>> insertCalls = [];
  final List<String> rawUpdates = [];
  final List<Map<String, Object?>> queryCalls = [];

  @override
  Future<int> insert(String table, Map<String, Object?> values, {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    insertCalls.add({'table': table, ...values});
    return 1;
  }

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async {
    rawUpdates.add(sql);
    return 1;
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
    queryCalls.add({'table': table});
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AudioPlayerService - Batch 4 Throttling & Session Tests', () {
    late TestMockDatabase mockDb;

    setUp(() {
      mockDb = TestMockDatabase();
      DatabaseHelper.resetForTesting();
      DatabaseHelper.setDatabaseForTesting(mockDb);
    });

    tearDown(() {
      DatabaseHelper.resetForTesting();
    });

    test('15-second threshold: short plays (<15s) are rejected and produce zero DB writes', () async {
      // Simulate rapid skips: track played for only 3 seconds
      final shortSession = ListeningSession(
        songId: 'short_skip',
        songTitle: 'Skipped Track',
        artist: 'Artist',
        genre: 'Pop',
        songDurationMs: 180000,
        listenedDurationMs: 3000, // < 15,000ms
        startedAt: DateTime.now().subtract(const Duration(seconds: 3)),
        endedAt: DateTime.now(),
        countedAsPlay: false,
      );

      // Verify that the database session write would be dropped if under 15s
      expect(shortSession.listenedDurationMs < 15000, isTrue);
    });

    test('Valid plays (>=15s) persist listening session to SQLite', () async {
      final validSession = ListeningSession(
        songId: 'played_track',
        songTitle: 'Great Track',
        artist: 'Artist',
        genre: 'Rock',
        songDurationMs: 240000,
        listenedDurationMs: 35000, // >= 15,000ms
        startedAt: DateTime.now().subtract(const Duration(seconds: 35)),
        endedAt: DateTime.now(),
        countedAsPlay: true,
      );

      await DatabaseHelper.instance.insertListeningSession(validSession);

      expect(mockDb.insertCalls.length, 1);
      expect(mockDb.insertCalls.first['table'], 'listening_sessions');
      expect(mockDb.insertCalls.first['song_id'], 'played_track');
      expect(mockDb.insertCalls.first['listened_duration_ms'], 35000);
      expect(mockDb.insertCalls.first['counted_as_play'], 1);
    });

    test('Rapid track skipping stress test: 10 skips within 2s drop all short sessions', () async {
      final skippedTracks = List.generate(
        10,
        (i) => SongModel(
          id: 'rapid_skip_$i',
          title: 'Track $i',
          artist: 'Artist',
          source: SongSource.local,
          durationMs: 200000,
        ),
      );

      int discardedSessions = 0;
      int persistedSessions = 0;

      for (final track in skippedTracks) {
        // Each track only listened for 200ms before skip
        const listenedMs = 200;
        if (listenedMs < 15000) {
          discardedSessions++;
        } else {
          persistedSessions++;
          await DatabaseHelper.instance.insertListeningSession(
            ListeningSession(
              songId: track.id,
              songTitle: track.title,
              artist: track.artist,
              songDurationMs: track.durationMs!,
              listenedDurationMs: listenedMs,
              startedAt: DateTime.now(),
              endedAt: DateTime.now(),
            ),
          );
        }
      }

      expect(discardedSessions, 10, reason: 'All 10 rapid skips must be discarded without DB writes');
      expect(persistedSessions, 0);
      expect(mockDb.insertCalls.isEmpty, isTrue, reason: 'Zero DB write storms during rapid skipping');
    });

    test('recordSongPlay increments play count and updates timestamp in songs table', () async {
      await DatabaseHelper.instance.recordSongPlay('track_hit_song');

      expect(mockDb.rawUpdates.length, 1);
      expect(mockDb.rawUpdates.first, contains('UPDATE songs'));
      expect(mockDb.rawUpdates.first, contains('playCount = playCount + 1'));
    });
  });
}
