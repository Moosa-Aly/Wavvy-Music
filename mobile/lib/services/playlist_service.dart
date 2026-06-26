import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/logger.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import 'database_helper.dart';

class PlaylistService {
  List<String> _likedSongIds = [];
  List<PlaylistModel> _playlists = [];

  List<PlaylistModel> get playlists => _playlists;
  List<String> get likedSongIds => _likedSongIds;

  List<SongModel> likedSongs(List<SongModel> allSongs) {
    final songsMap = {for (var s in allSongs) s.id: s};
    return _likedSongIds
        .map((id) => songsMap[id])
        .whereType<SongModel>()
        .toList();
  }

  bool isSongLiked(String id) => _likedSongIds.contains(id);
  int get playlistCount => _playlists.length;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _likedSongIds = prefs.getStringList('wavvy_liked_song_ids') ?? [];
      _playlists = await DatabaseHelper.instance.getAllPlaylists();

      final playlistsJson = prefs.getString('wavvy_playlists');
      if (playlistsJson != null) {
        final List<dynamic> decoded = json.decode(playlistsJson);
        final oldPlaylists = decoded.map((p) => PlaylistModel.fromJson(p)).toList();
        if (oldPlaylists.isNotEmpty && _playlists.length < oldPlaylists.length) {
          await DatabaseHelper.instance.migratePlaylistsFromPrefs(oldPlaylists);
          _playlists = await DatabaseHelper.instance.getAllPlaylists();
        }
        await prefs.remove('wavvy_playlists');
      }
    } catch (e) {
      appLogger.e('Error loading playlists/liked: $e');
    }
  }

  Future<void> toggleLikeSong(String id) async {
    if (_likedSongIds.contains(id)) {
      _likedSongIds.remove(id);
    } else {
      _likedSongIds.add(id);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('wavvy_liked_song_ids', _likedSongIds);
    } catch (e) {
      appLogger.e('Error saving liked songs: $e');
    }
  }

  Future<void> createPlaylist(String name, String description, String? coverPath, List<String> songIds) async {
    final cleanName = name.trim();
    final cleanDesc = description.trim();

    if (cleanName.isEmpty) throw Exception('Playlist name cannot be empty.');
    if (cleanName.length > 50) throw Exception('Playlist name cannot exceed 50 characters.');
    if (cleanDesc.length > 200) throw Exception('Description cannot exceed 200 characters.');

    final now = DateTime.now();
    final newPlaylist = PlaylistModel(
      id: now.millisecondsSinceEpoch.toString(),
      name: cleanName,
      description: cleanDesc,
      coverPath: coverPath,
      songIds: songIds,
      createdAt: now,
      updatedAt: now,
    );

    _playlists.add(newPlaylist);
    await DatabaseHelper.instance.insertOrUpdatePlaylist(newPlaylist);
    await DatabaseHelper.instance.insertPlaylistSongs(newPlaylist.id, songIds);
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await DatabaseHelper.instance.deletePlaylist(id);
  }

  Future<void> updatePlaylist(PlaylistModel updated) async {
    final index = _playlists.indexWhere((p) => p.id == updated.id);
    if (index != -1) {
      _playlists[index] = updated.copyWith(updatedAt: DateTime.now());
      await DatabaseHelper.instance.insertOrUpdatePlaylist(_playlists[index]);
      await DatabaseHelper.instance.insertPlaylistSongs(updated.id, updated.songIds);
    }
  }

  Future<void> addSong(String playlistId, String songId) async {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1 && !_playlists[index].songIds.contains(songId)) {
      _playlists[index] = _playlists[index].copyWith(
        songIds: [..._playlists[index].songIds, songId],
        updatedAt: DateTime.now(),
      );
      await DatabaseHelper.instance.addSongToPlaylist(playlistId, songId);
    }
  }

  Future<void> removeSong(String playlistId, String songId) async {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _playlists[index] = _playlists[index].copyWith(
        songIds: _playlists[index].songIds.where((id) => id != songId).toList(),
        updatedAt: DateTime.now(),
      );
      await DatabaseHelper.instance.removeSongFromPlaylist(playlistId, songId);
    }
  }

  Future<void> reorderSongs(String playlistId, List<String> songIds) async {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _playlists[index] = _playlists[index].copyWith(
        songIds: songIds,
        updatedAt: DateTime.now(),
      );
      await DatabaseHelper.instance.reorderPlaylistSongs(playlistId, songIds);
    }
  }
}
