import 'package:flutter_test/flutter_test.dart';
import 'package:wavvy_music/models/playlist_model.dart';

void main() {
  group('PlaylistModel', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1718500000000);

    test('constructor sets all fields', () {
      final playlist = PlaylistModel(
        id: 'pl_1',
        name: 'Favorites',
        description: 'My favorite songs',
        coverPath: '/covers/fav.jpg',
        songIds: ['song_1', 'song_2'],
        createdAt: now,
        updatedAt: now,
      );

      expect(playlist.id, 'pl_1');
      expect(playlist.name, 'Favorites');
      expect(playlist.description, 'My favorite songs');
      expect(playlist.coverPath, '/covers/fav.jpg');
      expect(playlist.songIds, ['song_1', 'song_2']);
      expect(playlist.createdAt, now);
      expect(playlist.updatedAt, now);
    });

    test('toMap round-trip preserves all values', () {
      final original = PlaylistModel(
        id: 'pl_2',
        name: 'Road Trip',
        description: 'Driving songs',
        coverPath: '/covers/road.jpg',
        songIds: ['a', 'b', 'c'],
        createdAt: now,
        updatedAt: now,
      );

      final map = original.toMap();
      final reconstructed = PlaylistModel.fromMap(map);

      expect(reconstructed.id, original.id);
      expect(reconstructed.name, original.name);
      expect(reconstructed.description, original.description);
      expect(reconstructed.coverPath, original.coverPath);
      expect(reconstructed.songIds, original.songIds);
      expect(reconstructed.createdAt, original.createdAt);
      expect(reconstructed.updatedAt, original.updatedAt);
    });

    test('toJson matches expected format', () {
      final playlist = PlaylistModel(
        id: 'pl_3',
        name: 'Chill',
        description: 'Relaxing',
        songIds: ['x', 'y'],
      );

      final json = playlist.toJson();

      expect(json['id'], 'pl_3');
      expect(json['name'], 'Chill');
      expect(json['description'], 'Relaxing');
      expect(json['songIds'], ['x', 'y']);
      expect(json.containsKey('createdAt'), isFalse);
      expect(json.containsKey('updatedAt'), isFalse);
    });

    test('fromJson round-trip preserves all fields', () {
      final original = PlaylistModel(
        id: 'pl_4',
        name: 'Workout',
        description: 'High energy',
        coverPath: null,
        songIds: ['s1', 's2', 's3'],
        createdAt: now,
        updatedAt: now,
      );

      final json = original.toJson();
      final reconstructed = PlaylistModel.fromJson(json);

      expect(reconstructed.id, original.id);
      expect(reconstructed.name, original.name);
      expect(reconstructed.description, original.description);
      expect(reconstructed.coverPath, original.coverPath);
      expect(reconstructed.songIds, original.songIds);
      expect(reconstructed.createdAt, isNull);
      expect(reconstructed.updatedAt, isNull);
    });

    test('fromMap handles empty songIds', () {
      final map = <String, dynamic>{
        'id': 'pl_5',
        'name': 'Empty',
        'description': 'No songs yet',
        'songIds': null,
      };

      final playlist = PlaylistModel.fromMap(map);

      expect(playlist.id, 'pl_5');
      expect(playlist.songIds, isEmpty);
      expect(playlist.createdAt, isNull);
      expect(playlist.updatedAt, isNull);
    });

    test('copyWith overrides specified fields', () {
      final playlist = PlaylistModel(
        id: 'pl_6',
        name: 'Original',
        description: 'Desc',
        songIds: ['a'],
      );

      final modified = playlist.copyWith(
        name: 'Renamed',
        songIds: ['a', 'b', 'c'],
      );

      expect(modified.id, 'pl_6');
      expect(modified.name, 'Renamed');
      expect(modified.songIds, ['a', 'b', 'c']);
      expect(modified.description, 'Desc');
    });

    test('copyWith preserves fields when no args', () {
      final playlist = PlaylistModel(
        id: 'pl_7', name: 'N', description: 'D', songIds: ['a'],
        coverPath: '/path', createdAt: now,
      );

      final copied = playlist.copyWith();

      expect(copied.id, playlist.id);
      expect(copied.name, playlist.name);
      expect(copied.description, playlist.description);
      expect(copied.coverPath, playlist.coverPath);
      expect(copied.songIds, playlist.songIds);
      expect(copied.createdAt, playlist.createdAt);
    });
  });
}
