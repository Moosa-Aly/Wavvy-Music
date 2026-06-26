import 'package:flutter_test/flutter_test.dart';
import 'package:wavvy_music/models/song_model.dart';

void main() {
  group('SongModel', () {
    final baseMap = <String, dynamic>{
      'id': 'song_1',
      'title': 'Test Song',
      'artist': 'Test Artist',
      'album': 'Test Album',
      'durationMs': 200000,
      'filePath': '/music/test.mp3',
      'fileSize': 5120000,
      'genre': 'Rock',
      'source': 0,
      'driveFileId': null,
      'isDownloaded': 1,
      'playableUrl': null,
      'createdAt': 1718500000000,
      'updatedAt': 1718500000000,
      'playCount': 5,
      'lastPlayedAt': 1718500000000,
    };

    test('fromMap creates SongModel with all fields', () {
      final song = SongModel.fromMap(baseMap);

      expect(song.id, 'song_1');
      expect(song.title, 'Test Song');
      expect(song.artist, 'Test Artist');
      expect(song.album, 'Test Album');
      expect(song.durationMs, 200000);
      expect(song.filePath, '/music/test.mp3');
      expect(song.fileSize, 5120000);
      expect(song.genre, 'Rock');
      expect(song.source, SongSource.local);
      expect(song.driveFileId, isNull);
      expect(song.isDownloaded, isTrue);
      expect(song.playableUrl, isNull);
      expect(song.playCount, 5);
      expect(song.lastPlayedAt, isNotNull);
    });

    test('fromMap handles null safety with fallbacks', () {
      final minimalMap = <String, dynamic>{
        'id': 'song_2',
        'title': null,
        'artist': null,
        'source': null,
        'isDownloaded': null,
      };

      final song = SongModel.fromMap(minimalMap);

      expect(song.id, 'song_2');
      expect(song.title, 'Unknown');
      expect(song.artist, 'Unknown Artist');
      expect(song.source, SongSource.local);
      expect(song.isDownloaded, isTrue);
      expect(song.playCount, 0);
      expect(song.album, isNull);
      expect(song.durationMs, isNull);
      expect(song.filePath, isNull);
      expect(song.fileSize, isNull);
      expect(song.genre, isNull);
      expect(song.createdAt, isNull);
      expect(song.updatedAt, isNull);
      expect(song.lastPlayedAt, isNull);
    });

    test('toMap round-trip preserves all values', () {
      final original = SongModel(
        id: 'song_3',
        title: 'Round Trip',
        artist: 'Tester',
        album: 'Test',
        durationMs: 180000,
        filePath: '/path/to/song.mp3',
        fileSize: 3000000,
        genre: 'Pop',
        source: SongSource.googleDrive,
        driveFileId: 'drive_123',
        isDownloaded: false,
        playableUrl: 'https://example.com/stream',
        createdAt: DateTime.fromMillisecondsSinceEpoch(1718000000000),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(1718100000000),
        playCount: 42,
        lastPlayedAt: DateTime.fromMillisecondsSinceEpoch(1718200000000),
      );

      final map = original.toMap();
      final reconstructed = SongModel.fromMap(map);

      expect(reconstructed.id, original.id);
      expect(reconstructed.title, original.title);
      expect(reconstructed.artist, original.artist);
      expect(reconstructed.album, original.album);
      expect(reconstructed.durationMs, original.durationMs);
      expect(reconstructed.filePath, original.filePath);
      expect(reconstructed.fileSize, original.fileSize);
      expect(reconstructed.genre, original.genre);
      expect(reconstructed.source, original.source);
      expect(reconstructed.driveFileId, original.driveFileId);
      expect(reconstructed.isDownloaded, original.isDownloaded);
      expect(reconstructed.playableUrl, original.playableUrl);
      expect(reconstructed.createdAt, original.createdAt);
      expect(reconstructed.updatedAt, original.updatedAt);
      expect(reconstructed.playCount, original.playCount);
      expect(reconstructed.lastPlayedAt, original.lastPlayedAt);
    });

    test('copyWith overrides specified fields', () {
      final song = SongModel(
        id: 'song_4',
        title: 'Original',
        artist: 'Artist',
        source: SongSource.local,
      );

      final modified = song.copyWith(
        title: 'Modified',
        source: SongSource.googleDrive,
        playCount: 10,
      );

      expect(modified.id, 'song_4');
      expect(modified.title, 'Modified');
      expect(modified.artist, 'Artist');
      expect(modified.source, SongSource.googleDrive);
      expect(modified.playCount, 10);
      expect(modified.album, isNull);
    });

    test('copyWith preserves fields when null', () {
      final song = SongModel(
        id: 'song_5',
        title: 'Title',
        artist: 'Artist',
        source: SongSource.local,
      );

      final copied = song.copyWith();

      expect(copied.id, song.id);
      expect(copied.title, song.title);
      expect(copied.artist, song.artist);
      expect(copied.source, song.source);
    });

    group('formattedDuration', () {
      test('returns --:-- when durationMs is null', () {
        final song = SongModel(id: '1', title: 'T', artist: 'A', source: SongSource.local);
        expect(song.formattedDuration, '--:--');
      });

      test('formats seconds correctly', () {
        final song = SongModel(
          id: '1', title: 'T', artist: 'A', source: SongSource.local,
          durationMs: 65000,
        );
        expect(song.formattedDuration, '1:05');
      });

      test('formats minutes and seconds correctly', () => expect(
        SongModel(id: '1', title: 'T', artist: 'A', source: SongSource.local, durationMs: 3661000)
            .formattedDuration,
        '61:01',
      ));
    });

    group('formattedSize', () {
      test('returns Unknown size when fileSize is null', () {
        final song = SongModel(id: '1', title: 'T', artist: 'A', source: SongSource.local);
        expect(song.formattedSize, 'Unknown size');
      });

      test('formats KB correctly', () {
        final song = SongModel(
          id: '1', title: 'T', artist: 'A', source: SongSource.local,
          fileSize: 1024,
        );
        expect(song.formattedSize, '1.00 KB');
      });

      test('formats MB correctly', () {
        final song = SongModel(
          id: '1', title: 'T', artist: 'A', source: SongSource.local,
          fileSize: 5242880,
        );
        expect(song.formattedSize, '5.00 MB');
      });
    });
  });
}
