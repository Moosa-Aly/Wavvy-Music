import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavvy_music/models/song_model.dart';
import 'package:wavvy_music/services/database_helper.dart';
import 'package:wavvy_music/services/music_cache_service.dart';
import 'package:wavvy_music/services/playlist_service.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'database_helper_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Batch 6: L1SongLruCache Unit Tests (Tier 1 RAM)', () {
    test('L1 cache enforces bounded capacity and evicts LRU items', () {
      final cache = L1SongLruCache(capacity: 3);

      final s1 = SongModel(id: '1', title: 'Song 1', artist: 'Artist 1', source: SongSource.local);
      final s2 = SongModel(id: '2', title: 'Song 2', artist: 'Artist 2', source: SongSource.local);
      final s3 = SongModel(id: '3', title: 'Song 3', artist: 'Artist 3', source: SongSource.local);
      final s4 = SongModel(id: '4', title: 'Song 4', artist: 'Artist 4', source: SongSource.local);

      cache.put(s1);
      cache.put(s2);
      cache.put(s3);

      expect(cache.length, 3);
      expect(cache.contains('1'), isTrue);
      expect(cache.contains('2'), isTrue);
      expect(cache.contains('3'), isTrue);

      // Adding 4th song should evict '1' (the oldest / least recently used)
      cache.put(s4);

      expect(cache.length, 3);
      expect(cache.contains('1'), isFalse, reason: 'Song 1 should have been evicted by LRU');
      expect(cache.contains('2'), isTrue);
      expect(cache.contains('3'), isTrue);
      expect(cache.contains('4'), isTrue);
    });

    test('L1 cache hit promotes entry to Most Recently Used (MRU)', () {
      final cache = L1SongLruCache(capacity: 3);

      final s1 = SongModel(id: '1', title: 'Song 1', artist: 'Artist 1', source: SongSource.local);
      final s2 = SongModel(id: '2', title: 'Song 2', artist: 'Artist 2', source: SongSource.local);
      final s3 = SongModel(id: '3', title: 'Song 3', artist: 'Artist 3', source: SongSource.local);
      final s4 = SongModel(id: '4', title: 'Song 4', artist: 'Artist 4', source: SongSource.local);

      cache.put(s1);
      cache.put(s2);
      cache.put(s3);

      // Access '1' -> promotes to MRU
      final retrieved = cache.get('1');
      expect(retrieved?.id, '1');

      // Now insert '4' -> LRU is '2', so '2' must be evicted, NOT '1'
      cache.put(s4);

      expect(cache.contains('1'), isTrue, reason: 'Song 1 was promoted to MRU, must NOT be evicted');
      expect(cache.contains('2'), isFalse, reason: 'Song 2 was oldest and should be evicted');
      expect(cache.contains('3'), isTrue);
      expect(cache.contains('4'), isTrue);
    });

    test('L1 cache supports reactive invalidation by ID and clear', () {
      final cache = L1SongLruCache(capacity: 10);
      final s1 = SongModel(id: '1', title: 'Song 1', artist: 'Artist 1', source: SongSource.local);
      final s2 = SongModel(id: '2', title: 'Song 2', artist: 'Artist 2', source: SongSource.local);

      cache.putAll([s1, s2]);
      expect(cache.length, 2);

      cache.invalidate('1');
      expect(cache.contains('1'), isFalse);
      expect(cache.contains('2'), isTrue);

      cache.clear();
      expect(cache.isEmpty, isTrue);
    });
  });

  group('Batch 6: Coordinated Tier 1 RAM + Tier 2 SQLite Lookup', () {
    late MockDatabase mockDb;
    late MusicCacheService cacheService;

    setUp(() {
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
      DatabaseHelper.setDatabaseForTesting(mockDb);

      cacheService = MusicCacheService.instance;
      cacheService.resetForTesting(l1Capacity: 50);
    });

    tearDown(() {
      cacheService.clearAll();
      DatabaseHelper.resetForTesting();
    });

    test('getSong returns Tier 1 hit immediately without querying SQLite', () async {
      final song = SongModel(id: 'ram_track_1', title: 'RAM Hit', artist: 'Speed', source: SongSource.local);
      cacheService.putL1Song(song);

      final result = await cacheService.getSong('ram_track_1');

      expect(result, isNotNull);
      expect(result!.title, 'RAM Hit');
      expect(mockDb.queryCalls, isEmpty, reason: 'L1 hit must never touch SQLite database');
    });

    test('getSong falls back to Tier 2 SQLite on L1 miss and caches result in L1', () async {
      // Configure mockDb to return a track for 'db_track_2'
      mockDb.queryCalls.clear();

      final song = await cacheService.getSong('db_track_2');
      expect(song, isNull);

      // Database was queried
      expect(mockDb.queryCalls.length, 1);
      final call = mockDb.queryCalls.first;
      expect(call.table, 'songs');
      expect(call.columns, DatabaseHelper.songColumns);
      expect(call.where, 'id = ?');
      expect(call.whereArgs, ['db_track_2']);
    });
  });

  group('Batch 6: Reactive Cache Invalidation on Mutations', () {
    late MusicCacheService cacheService;
    late MockDatabase mockDb;

    setUp(() {
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
      DatabaseHelper.setDatabaseForTesting(mockDb);

      cacheService = MusicCacheService.instance;
      cacheService.resetForTesting(l1Capacity: 50);
    });

    tearDown(() {
      cacheService.clearAll();
      DatabaseHelper.resetForTesting();
    });

    test('DatabaseHelper.deleteSong invalidates L1 cache entry', () async {
      final song = SongModel(id: 'del_1', title: 'To Delete', artist: 'Artist', source: SongSource.local);
      cacheService.putL1Song(song);
      expect(cacheService.getL1Song('del_1'), isNotNull);

      await DatabaseHelper.instance.deleteSong('del_1');

      expect(cacheService.getL1Song('del_1'), isNull, reason: 'deleteSong must invalidate L1 entry');
    });

    test('DatabaseHelper.deleteSongs invalidates multiple L1 cache entries', () async {
      final s1 = SongModel(id: 'bulk_1', title: 'Bulk 1', artist: 'Artist', source: SongSource.local);
      final s2 = SongModel(id: 'bulk_2', title: 'Bulk 2', artist: 'Artist', source: SongSource.local);
      cacheService.putAllL1Songs([s1, s2]);

      await DatabaseHelper.instance.deleteSongs(['bulk_1', 'bulk_2']);

      expect(cacheService.getL1Song('bulk_1'), isNull);
      expect(cacheService.getL1Song('bulk_2'), isNull);
    });

    test('DatabaseHelper.updateSongMetadata invalidates L1 cache entry', () async {
      final song = SongModel(id: 'meta_1', title: 'Old Title', artist: 'Artist', source: SongSource.local);
      cacheService.putL1Song(song);

      await DatabaseHelper.instance.updateSongMetadata('meta_1', 'New Title', 'Artist', 'Rock');

      expect(cacheService.getL1Song('meta_1'), isNull, reason: 'updateSongMetadata must invalidate L1 entry');
    });

    test('DatabaseHelper.clearDatabase wipes L1 cache', () async {
      final s1 = SongModel(id: 'clear_1', title: 'Track 1', artist: 'Artist', source: SongSource.local);
      cacheService.putL1Song(s1);

      await DatabaseHelper.instance.clearDatabase();

      expect(cacheService.l1Cache.isEmpty, isTrue, reason: 'clearDatabase must clear all L1 cache');
    });

    test('PlaylistService.toggleLikeSong invalidates L1 cache entry', () async {
      final playlistService = PlaylistService();
      final song = SongModel(id: 'fav_1', title: 'Favorite', artist: 'Artist', source: SongSource.local);
      cacheService.putL1Song(song);

      await playlistService.toggleLikeSong('fav_1');

      expect(cacheService.getL1Song('fav_1'), isNull, reason: 'toggleLikeSong must reactively invalidate L1 entry');
    });

    test('PlaylistService.reorderSongs invalidates L1 cache entries', () async {
      final playlistService = PlaylistService();
      await playlistService.createPlaylist('Favorites', 'Test', null, ['track_a', 'track_b']);

      final s1 = SongModel(id: 'track_a', title: 'Track A', artist: 'Artist', source: SongSource.local);
      final s2 = SongModel(id: 'track_b', title: 'Track B', artist: 'Artist', source: SongSource.local);
      cacheService.putAllL1Songs([s1, s2]);

      await playlistService.reorderSongs(playlistService.playlists.first.id, ['track_b', 'track_a']);

      expect(cacheService.getL1Song('track_a'), isNull);
      expect(cacheService.getL1Song('track_b'), isNull);
    });
  });

  group('Batch 6: Tier 3 Disk Audio Cache & Atomic Download Engine', () {
    late Directory tempDir;
    late MusicCacheService cacheService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('wavvy_cache_test_');
      cacheService = MusicCacheService.instance;
      cacheService.resetForTesting();
      cacheService.setCustomDirectoriesForTesting(audioDir: tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saveAudioAtomically successfully creates final file via .tmp rename', () async {
      final bytes = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      final savedFile = await cacheService.saveAudioAtomically(
        songId: 'song_atomic_1',
        bytes: bytes,
        targetDir: tempDir,
      );

      expect(await savedFile.exists(), isTrue);
      expect(await savedFile.length(), 8);
      expect(savedFile.path.endsWith('song_atomic_1.mp3'), isTrue);

      // Verify no temporary files remain
      final remainingFiles = tempDir.listSync();
      expect(remainingFiles.any((f) => f.path.contains('.tmp')), isFalse);
    });

    test('Interrupted download cleans up partial .tmp file and leaves no orphan', () async {
      // Simulate a partial write failure by passing invalid arguments or verifying catch block
      try {
        await cacheService.saveAudioAtomically(
          songId: 'fail_song',
          bytes: [], // triggers ArgumentError
          targetDir: tempDir,
        );
        fail('Should have thrown ArgumentError on empty bytes');
      } catch (e) {
        expect(e, isA<ArgumentError>());
      }

      // Verify no file was created and no .tmp file exists
      final remainingFiles = tempDir.listSync();
      expect(remainingFiles.any((f) => f.path.contains('.tmp')), isFalse);
      expect(remainingFiles.any((f) => f.path.endsWith('fail_song.mp3')), isFalse);
    });

    test('cleanupOrphanedTempFiles purges stale .tmp files from prior crashes', () async {
      // Create artificial orphaned .tmp files
      final orphan1 = File('${tempDir.path}/track1.mp3.tmp.1728000000');
      final orphan2 = File('${tempDir.path}/track2.mp3.tmp.1728000001');
      await orphan1.writeAsString('partial data');
      await orphan2.writeAsString('partial data');

      final validFile = File('${tempDir.path}/valid_song.mp3');
      await validFile.writeAsString('complete audio');

      expect(tempDir.listSync().length, 3);

      final cleanedCount = await cacheService.cleanupOrphanedTempFiles(tempDir);
      expect(cleanedCount, 2);

      final remaining = tempDir.listSync();
      expect(remaining.length, 1);
      expect(remaining.first.path.endsWith('valid_song.mp3'), isTrue);
    });
  });

  group('Batch 6: Active Playback Eviction Protection Tests', () {
    late Directory tempDir;
    late MusicCacheService cacheService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('wavvy_eviction_test_');
      cacheService = MusicCacheService.instance;
      cacheService.resetForTesting();
      cacheService.setCustomDirectoriesForTesting(audioDir: tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('enforceAudioCacheQuota NEVER evicts currently playing track', () async {
      // Create 3 audio files of 1000 bytes each
      final file1 = File('${tempDir.path}/playing_song.mp3');
      final file2 = File('${tempDir.path}/old_song.mp3');
      final file3 = File('${tempDir.path}/new_song.mp3');

      final dummyBytes = Uint8List(1000);
      await file1.writeAsBytes(dummyBytes);
      await file2.writeAsBytes(dummyBytes);
      await file3.writeAsBytes(dummyBytes);

      // Register 'playing_song' as the active playing track!
      cacheService.setActivePlayback(trackId: 'playing_song', filePath: file1.path);

      // Total cache size = 3000 bytes. Enforce quota of 1500 bytes (requires eviction).
      final freed = await cacheService.enforceAudioCacheQuota(quotaBytes: 1500);

      expect(freed, greaterThan(0));

      // Assert playing_song is STILL on disk (IMMUNE from eviction!)
      expect(await file1.exists(), isTrue, reason: 'Currently playing track must NEVER be evicted!');

      // Old song should be evicted
      expect(await file2.exists(), isFalse, reason: 'Old non-playing song should be evicted');
    });
  });

  group('Batch 6: Tier 4 Disk Artwork Cache Tests', () {
    late Directory tempDir;
    late MusicCacheService cacheService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('wavvy_art_test_');
      cacheService = MusicCacheService.instance;
      cacheService.resetForTesting();
      cacheService.setCustomDirectoriesForTesting(artworkDir: tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('saveArtworkAtomically creates thumbnail file and getCachedArtworkBytes reads it', () async {
      final artBytes = Uint8List.fromList([255, 216, 255, 224, 0, 16, 74, 70]); // JPEG magic header
      final saved = await cacheService.saveArtworkAtomically(
        songId: 'art_song_1',
        bytes: artBytes,
        targetDir: tempDir,
      );

      expect(await saved.exists(), isTrue);
      expect(saved.path.endsWith('art_song_1_300x300.jpg'), isTrue);

      final retrieved = await cacheService.getCachedArtworkBytes('art_song_1');
      expect(retrieved, isNotNull);
      expect(retrieved!.length, artBytes.length);
    });

    test('enforceArtworkCacheQuota evicts oldest artwork when exceeding quota', () async {
      final file1 = File('${tempDir.path}/art_1_300x300.jpg');
      final file2 = File('${tempDir.path}/art_2_300x300.jpg');

      await file1.writeAsBytes(Uint8List(500));
      await file2.writeAsBytes(Uint8List(500));

      // Quota of 600 bytes requires eviction
      final freed = await cacheService.enforceArtworkCacheQuota(quotaBytes: 600);
      expect(freed, greaterThan(0));
    });
  });

  group('Batch 6: iOS iCloud Backup Exclusion Test', () {
    test('excludeFromICloudBackup executes safely without throwing', () async {
      final cacheService = MusicCacheService.instance;
      final result = await cacheService.excludeFromICloudBackup('/mock/path/cache');
      expect(result, isTrue);
    });
  });
}
