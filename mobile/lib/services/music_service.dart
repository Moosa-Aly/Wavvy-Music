import '../utils/logger.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:on_audio_query/on_audio_query.dart' hide PlaylistModel;
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/song_model.dart' as app;
import '../models/playlist_model.dart';
import 'auth_service.dart';
import 'database_helper.dart';
import 'music_cache_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

class MusicService extends ChangeNotifier {
  final AuthService _authService;
  final OnAudioQuery _audioQuery = OnAudioQuery();

  List<app.SongModel> _localSongs = [];
  List<app.SongModel> _driveSongs = [];
  bool _isScanning = false;
  String _scanProgress = '';
  int _scanCount = 0;
  
  // Upload State
  bool _isUploadingToDrive = false;
  double _uploadProgress = 0.0;
  String _uploadStatusText = '';
  Timer? _syncTimer;

  // Drive storage quota cache — avoids redundant API calls when navigating
  // back to the profile screen. TTL: 5 minutes.
  Map<String, dynamic>? _cachedDriveQuota;
  DateTime? _driveQuotaCachedAt;
  static const _driveQuotaCacheTtl = Duration(minutes: 5);

  // Metadata overrides and download status tracking
  Map<String, Map<String, String>> _metadataOverrides = {};
  final Set<String> _downloadingSongIds = {};
  List<String> _likedSongIds = [];
  List<PlaylistModel> _playlists = [];
  Map<String, List<app.SongModel>> _genreMap = {};

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  List<MapEntry<String, int>> _cachedTopGenres = [];
  List<Map<String, dynamic>> _cachedTopArtists = [];

  List<MapEntry<String, int>> get topGenres => _cachedTopGenres;
  List<Map<String, dynamic>> get topOfflineArtists => _cachedTopArtists;

  MusicService(this._authService) {
    _init();
  }

  Future<void> _init() async {
    try {
      await _loadSongsFromDb();
      await _loadMetadataOverrides();
      await _loadLikedSongsAndPlaylists();
    } catch (e, stackTrace) {
      appLogger.e('MusicService._init() failed (degrading gracefully): $e\n$stackTrace');
    }
    _isInitialized = true;
    _safeNotify();
    _startBackgroundSync();
  }

  Future<void> _loadSongsFromDb() async {
    try {
      final songs = await DatabaseHelper.instance.getAllSongs();
      appLogger.i('SQLite load: ${songs.length} total songs from database');
      _localSongs = songs.where((s) => s.source == app.SongSource.local).toList();
      _driveSongs = songs.where((s) => s.source == app.SongSource.googleDrive).toList();
      appLogger.i('SQLite load: ${_localSongs.length} local, ${_driveSongs.length} drive songs');
      _recalculateCaches();
      _safeNotify();
    } catch (e, stackTrace) {
      appLogger.e('Error loading songs from database: $e\n$stackTrace');
    }
  }

  void _startBackgroundSync() {
    // Run every 15 minutes silently
    _syncTimer = Timer.periodic(const Duration(minutes: 15), (_) {
      scanGoogleDrive(silent: true);
    });
  }

  void _recalculateCaches() {
    _genreMap = {};
    final tempGenreCounts = <String, int>{};
    
    // Build caches from the full combined library (local + Drive) so genres
    // and artists are consistent no matter which source was scanned.
    final songs = allSongs;
    for (var song in songs) {
      final genre = (song.genre ?? '').trim();
      _genreMap.putIfAbsent(genre.isEmpty ? 'Unknown' : genre, () => []).add(song);
    }
    
    for (final song in songs) {
      final genre = (song.genre ?? '').trim();
      if (genre.isEmpty) continue;
      // Normalize to lowercase so "Pop", "pop" and "POP" aggregate into one
      // entry (the home screen matches genre names case-insensitively).
      final key = genre.toLowerCase();
      if (key == 'unknown' || key == '<unknown>') continue;
      tempGenreCounts[key] = (tempGenreCounts[key] ?? 0) + 1;
    }
    _cachedTopGenres = tempGenreCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
      
    final artistCounts = <String, int>{};
    for (var song in songs) {
      final artist = song.artist.trim();
      if (artist.isEmpty || artist == '<unknown>' || artist == 'Unknown Artist') continue;
      artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
    }
    var sortedArtists = artistCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _cachedTopArtists = sortedArtists.take(5).map((e) => {
      'name': e.key,
      'trackCount': e.value,
    }).toList();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _syncTimer = null;
    super.dispose();
  }

  /// Guarded notifyListeners — prevents calling after disposal which would
  /// throw during background sync or if the provider is torn down mid-scan.
  void _safeNotify() {
    if (hasListeners) {
      notifyListeners();
    }
  }

  List<app.SongModel> get localSongs => _localSongs;
  List<app.SongModel> get driveSongs => _driveSongs;
  List<app.SongModel> get allSongs => [..._localSongs, ..._driveSongs];
  bool get isScanning => _isScanning;
  int get scanCount => _scanCount;
  String get scanProgress => _scanProgress;

  bool get isUploadingToDrive => _isUploadingToDrive;
  double get uploadProgress => _uploadProgress;
  String get uploadStatusText => _uploadStatusText;

  Set<String> get downloadingSongIds => _downloadingSongIds;
  Map<String, Map<String, String>> get metadataOverrides => _metadataOverrides;

  /// Total size in bytes of all local songs that have a known fileSize.
  int get localLibrarySizeBytes {
    int total = 0;
    for (final song in _localSongs) {
      total += song.fileSize ?? 0;
    }
    return total;
  }

  /// Clears temporary cached files (e.g. downloaded Drive songs, temp audio).
  Future<void> clearCache() async {
    try {
      final cacheDir = await getTemporaryDirectory();
      if (cacheDir.existsSync()) {
        final contents = cacheDir.listSync();
        for (final entity in contents) {
          try {
            if (entity is File) {
              await entity.delete();
            } else if (entity is Directory) {
              await entity.delete(recursive: true);
            }
          } catch (_) {
            // Skip files that can't be deleted
          }
        }
      }
      appLogger.i('Cache cleared successfully');
    } catch (e) {
      appLogger.e('Error clearing cache: $e');
    }
  }

  List<app.SongModel> getSongsByGenre(String genre) {
    final searchName = genre.toLowerCase().replaceAll(RegExp(r'[-\s]'), '');
    // Search the combined library so Drive tracks also appear under genres.
    return allSongs.where((song) {
      final songGenre = song.genre?.trim().toLowerCase().replaceAll(RegExp(r'[-\s]'), '') ?? '';
      return songGenre == searchName || songGenre.contains(searchName);
    }).toList();
  }

  /// High-performance FTS5 full-text library search
  Future<List<app.SongModel>> searchSongs(String query, {int limit = 50}) async {
    return DatabaseHelper.instance.searchSongs(query, limit: limit);
  }

  Future<void> _loadMetadataOverrides() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString('wavvy_metadata_overrides');
      if (jsonStr != null) {
        final Map<String, dynamic> decoded = json.decode(jsonStr);
        _metadataOverrides = decoded.map((key, value) => MapEntry(key, Map<String, String>.from(value)));
      }
    } catch (e) {
      appLogger.e('Error loading metadata overrides: $e');
    }
  }

  Future<void> updateSongMetadata(String songId, {required String title, required String artist, required String genre}) async {
    _metadataOverrides[songId] = {
      'title': title,
      'artist': artist,
      'genre': genre,
    };
    
    // Update active lists
    for (int i = 0; i < _localSongs.length; i++) {
      if (_localSongs[i].id == songId) {
        _localSongs[i] = _localSongs[i].copyWith(title: title, artist: artist, genre: genre);
      }
    }
    for (int i = 0; i < _driveSongs.length; i++) {
      if (_driveSongs[i].id == songId) {
        _driveSongs[i] = _driveSongs[i].copyWith(title: title, artist: artist, genre: genre);
      }
    }
    
    _recalculateCaches();
    _safeNotify();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('wavvy_metadata_overrides', json.encode(_metadataOverrides));
      
      // Also persist explicitly to SQLite Database
      await DatabaseHelper.instance.updateSongMetadata(songId, title, artist, genre);
    } catch (e) {
      appLogger.e('Error saving metadata overrides: $e');
    }
  }

  Future<void> _loadLikedSongsAndPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _likedSongIds = prefs.getStringList('wavvy_liked_song_ids') ?? [];
      
      final playlistsJson = prefs.getString('wavvy_playlists');
      if (playlistsJson != null) {
        final List<dynamic> decoded = json.decode(playlistsJson);
        _playlists = decoded.map((p) => PlaylistModel.fromJson(p)).toList();
      }
    } catch (e) {
      appLogger.e('Error loading liked songs/playlists: $e');
    }
    _safeNotify();
  }

  // Liked Songs
  List<String> get likedSongIds => _likedSongIds;
  
  List<app.SongModel> get likedSongs {
    final songsMap = {for (var s in allSongs) s.id: s};
    return _likedSongIds
        .map((id) => songsMap[id])
        .whereType<app.SongModel>()
        .toList();
  }

  bool isSongLiked(String id) => _likedSongIds.contains(id);

  Future<void> toggleLikeSong(String id) async {
    if (_likedSongIds.contains(id)) {
      _likedSongIds.remove(id);
    } else {
      _likedSongIds.add(id);
    }
    _safeNotify();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('wavvy_liked_song_ids', _likedSongIds);
    } catch (e) {
      appLogger.e('Error saving liked songs: $e');
    }
  }

  // Playlists
  List<PlaylistModel> get playlists => _playlists;

  Future<void> createPlaylist(String name, String description, String? coverPath, List<String> songIds) async {
    final cleanName = name.trim();
    final cleanDesc = description.trim();

    if (cleanName.isEmpty) throw Exception('Playlist name cannot be empty.');
    if (cleanName.length > 50) throw Exception('Playlist name cannot exceed 50 characters.');
    if (cleanDesc.length > 200) throw Exception('Description cannot exceed 200 characters.');

    final newPlaylist = PlaylistModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: cleanName,
      description: cleanDesc,
      coverPath: coverPath,
      songIds: songIds,
    );
    _playlists.add(newPlaylist);
    _safeNotify();
    await _savePlaylists();
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    _safeNotify();
    await _savePlaylists();
  }

  Future<void> updatePlaylist(PlaylistModel updatedPlaylist) async {
    final index = _playlists.indexWhere((p) => p.id == updatedPlaylist.id);
    if (index != -1) {
      _playlists[index] = updatedPlaylist;
      _safeNotify();
      await _savePlaylists();
    }
  }

  Future<void> _savePlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = json.encode(_playlists.map((p) => p.toJson()).toList());
      await prefs.setString('wavvy_playlists', data);
    } catch (e) {
      appLogger.e('Error saving playlists: $e');
    }
  }

  // Statistics
  int getGenreTrackCount(String targetGenre) {
    int count = 0;
    for (var song in allSongs) {
      if (song.genre != null && song.genre!.toLowerCase().contains(targetGenre.toLowerCase())) {
        count++;
      }
    }
    return count;
  }

  // Local device scanning
  Future<int> scanLocalFiles() async {
    _isScanning = true;
    _scanProgress = 'Requesting storage permission...';
    _scanCount = 0;
    _safeNotify();

    if (kIsWeb) {
      _scanProgress = 'Scanning not available on Web.';
      _isScanning = false;
      _safeNotify();
      return 0;
    }

    try {
      // Request permissions
      bool hasPermission = await _requestStoragePermission();
      if (!hasPermission) {
        _scanProgress = 'Permission denied.';
        _isScanning = false;
        _safeNotify();
        return 0;
      }

      _scanProgress = 'Scanning local files...';
      _safeNotify();

      // Query audio files
      final List<app.SongModel> localAudios = await _queryAudioFiles();
      
      _localSongs = localAudios;
      
      // Save to SQLite for persistence across restarts
      await DatabaseHelper.instance.insertSongs(_localSongs);
      appLogger.i('SQLite persist: saved ${_localSongs.length} local songs to database');
      
      // If Drive songs are not in memory, restore them from SQLite
      if (_driveSongs.isEmpty) {
        try {
          final allDbSongs = await DatabaseHelper.instance.getAllSongs();
          _driveSongs = allDbSongs.where((s) => s.source == app.SongSource.googleDrive).toList();
        } catch (_) {}
      }

      _scanCount = _localSongs.length;
      _scanProgress = 'Found $_scanCount tracks.';
      try {
        _recalculateCaches();
      } catch (e) {
        appLogger.e('Cache recalculation failed: $e');
      }
    } catch (e) {
      appLogger.e('Local scan error: $e');
      _scanCount = _localSongs.length;
      if (_localSongs.isEmpty) {
        _scanProgress = 'Error scanning local files.';
      } else {
        _scanProgress = 'Found $_scanCount tracks.';
      }
      // Rebuild genre/artist caches even if the scan partially failed so any
      // recovered tracks (local + Drive restored from SQLite) still populate
      // the home screen before _safeNotify() fires below.
      try {
        _recalculateCaches();
      } catch (err) {
        appLogger.e('Cache recalculation failed: $err');
      }
      _safeNotify();
    } finally {
      _isScanning = false;
      _safeNotify();
    }
    return _scanCount;
  }

  Future<bool> _requestStoragePermission() async {
    try {
      // Android 13+: READ_EXTERNAL_STORAGE is deprecated, use READ_MEDIA_AUDIO
      // Request audio permission first (maps to READ_MEDIA_AUDIO on API 33+)
      var audioStatus = await Permission.audio.request();
      
      // Storage permission for older Android or fallback
      if (audioStatus.isGranted) return true;
      
      var storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    } catch (e) {
      appLogger.e('Permission request failed (continuing without): $e');
      return false;
    }
  }

  Future<List<app.SongModel>> _queryAudioFiles() async {
    final List<app.SongModel> songs = [];
    final queriedSongs = await _audioQuery.querySongs(
      sortType: null,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );

    for (var song in queriedSongs) {
      // Filter out tracks < 60000ms (1 minute) if duration exists
      if (song.duration != null && song.duration! < 60000) {
        continue;
      }

      final songId = song.id.toString();
      String title = song.title;
      String artist = song.artist ?? 'Unknown Artist';
      String? genre = song.genre;

      if (_metadataOverrides.containsKey(songId)) {
        final override = _metadataOverrides[songId]!;
        title = override['title'] ?? title;
        artist = override['artist'] ?? artist;
        genre = override['genre'] ?? genre;
      }

      songs.add(
        app.SongModel(
          id: songId,
          title: title,
          artist: artist,
          album: song.album,
          durationMs: song.duration,
          filePath: song.data,
          fileSize: song.size,
          genre: genre,
          source: app.SongSource.local,
          isDownloaded: false,
        ),
      );
    }

    for (int i = 0; i < songs.length; i++) {
      try {
        final idInt = int.tryParse(songs[i].id);
        if (idInt == null) continue;
        final artBytes = await _audioQuery.queryArtwork(
          idInt,
          ArtworkType.AUDIO,
          size: 500,
          quality: 80,
        );
        if (artBytes != null && artBytes.isNotEmpty) {
          songs[i].artworkBytes = artBytes;
        }
      } catch (_) {}
    }

    return songs;
  }

  // Google Drive scanning
  Future<int> scanGoogleDrive({bool silent = false}) async {
    if (!silent) {
      _isScanning = true;
      _scanProgress = 'Connecting to Google Drive...';
      _scanCount = 0;
      _safeNotify();
    }

    try {
      final token = await _authService.getDriveToken();
      if (token == null) {
        if (!silent) {
          _scanProgress = 'Please log in with Google to sync Drive.';
          _isScanning = false;
          _safeNotify();
        }
        return 0;
      }

      if (!silent) {
        _scanProgress = 'Scanning Drive for audio files...';
        _safeNotify();
      }

      final driveFiles = await _fetchDriveAudioFiles(token);
      
      _driveSongs = driveFiles.map((file) {
        final songId = file['id'];
        final appProps = file['appProperties'] as Map<String, dynamic>?;
        
        String title = appProps?['title'] ?? file['name'];
        String artist = appProps?['artist'] ?? 'Google Drive';
        String genre = appProps?['genre'] ?? 'Unknown';
        
        if (_metadataOverrides.containsKey(songId)) {
          final override = _metadataOverrides[songId]!;
          title = override['title'] ?? title;
          artist = override['artist'] ?? artist;
          genre = override['genre'] ?? genre;
        }

        return app.SongModel(
          id: songId,
          title: title,
          artist: artist,
          fileSize: int.tryParse(file['size'] ?? '0'),
          source: app.SongSource.googleDrive,
          driveFileId: file['id'],
          isDownloaded: false,
          genre: genre,
        );
      }).toList();

      // Save to SQLite
      await DatabaseHelper.instance.insertSongs(_driveSongs);
      appLogger.i('SQLite persist: saved ${_driveSongs.length} drive songs to database');

      // Load local songs from database so that the combined library is available
      final allDbSongs = await DatabaseHelper.instance.getAllSongs();
      _localSongs = allDbSongs.where((s) => s.source == app.SongSource.local).toList();

      if (!silent) {
        _scanCount = _driveSongs.length;
        if (_scanCount == 0) {
          _scanProgress = 'No tracks found on Google Drive.';
        } else {
          _scanProgress = 'Synced $_scanCount tracks from Drive.';
        }
      }
      _recalculateCaches();
    } catch (e) {
      appLogger.e('Drive scan error: $e');
      if (_localSongs.isEmpty) {
        try {
          final allDbSongs = await DatabaseHelper.instance.getAllSongs();
          _localSongs = allDbSongs.where((s) => s.source == app.SongSource.local).toList();
        } catch (_) {}
      }
      if (!silent) {
        _scanCount = _driveSongs.length;
        if (_driveSongs.isEmpty) {
          _scanProgress = 'Error syncing with Google Drive.';
        } else {
          _scanProgress = 'Synced $_scanCount tracks from Drive.';
        }
      }
      // Rebuild caches from any recovered songs so the UI stays consistent.
      try {
        _recalculateCaches();
      } catch (err) {
        appLogger.e('Cache recalculation failed: $err');
      }
    } finally {
      // Always notify (even for silent background syncs) so refreshed
      // genre/artist caches propagate to the home screen.
      _isScanning = false;
      _safeNotify();
    }
    return _scanCount;
  }

  Future<Map<String, dynamic>> fetchDriveStorage({bool forceRefresh = false}) async {
    // Return cached quota if within TTL and not force-refreshing
    if (!forceRefresh &&
        _cachedDriveQuota != null &&
        _driveQuotaCachedAt != null &&
        DateTime.now().difference(_driveQuotaCachedAt!) < _driveQuotaCacheTtl) {
      return _cachedDriveQuota!;
    }

    final token = await _authService.getDriveToken(promptLogin: false);
    if (token == null) return {'usage': '0', 'limit': '0'};

    final uri = Uri.https('www.googleapis.com', '/drive/v3/about', {'fields': 'storageQuota'});
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final quota = data['storageQuota'] as Map<String, dynamic>;
      _cachedDriveQuota = quota;
      _driveQuotaCachedAt = DateTime.now();
      return quota;
    } else {
      throw Exception('Failed to fetch storage info: ${response.body}');
    }
  }

  Future<List<Map<String, dynamic>>> _fetchDriveAudioFiles(String token) async {
    final List<Map<String, dynamic>> allFiles = [];
    String? pageToken;

    do {
      final queryParams = {
        'q': "mimeType contains 'audio/' and trashed = false",
        'fields': 'nextPageToken, files(id, name, mimeType, size, appProperties)',
        'spaces': 'drive',
      };
      
      if (pageToken != null) {
        queryParams['pageToken'] = pageToken;
      }

      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', queryParams);

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final files = List<Map<String, dynamic>>.from(data['files'] ?? []);
        allFiles.addAll(files);
        pageToken = data['nextPageToken'];
      } else {
        throw Exception('Failed to load Drive files: ${response.body}');
      }
    } while (pageToken != null);

    return allFiles;
  }

  Future<void> downloadDriveSong(app.SongModel song) async {
    final index = _driveSongs.indexWhere((s) => s.id == song.id);
    if (index == -1) return;

    // Check if the song already exists locally
    final localMatch = _localSongs.firstWhere(
      (s) => s.title.toLowerCase() == song.title.toLowerCase() && s.artist.toLowerCase() == song.artist.toLowerCase(),
      orElse: () => app.SongModel(id: '', title: '', artist: '', source: app.SongSource.googleDrive),
    );
    if (localMatch.id.isNotEmpty && localMatch.source == app.SongSource.local) {
      throw Exception('Song already existing in your local device');
    }

    _downloadingSongIds.add(song.id);
    _safeNotify();

    final token = await _authService.getDriveToken();
    if (token == null) {
      _downloadingSongIds.remove(song.id);
      _safeNotify();
      throw Exception('Not logged in to Google Drive');
    }

    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/${song.driveFileId}', {'alt': 'media'});

    try {
      final response = await http.get(uri, headers: {
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        
        final downloadedSong = _driveSongs.removeAt(index);
        downloadedSong.isDownloaded = true;
        downloadedSong.audioBytes = bytes;
        downloadedSong.playableUrl = Uri.dataFromBytes(bytes, mimeType: 'audio/mpeg').toString();
        
        // Save file atomically to persistent storage
        final appDocs = await getApplicationDocumentsDirectory();
        final downloadsDir = Directory(p.join(appDocs.path, 'wavvy_downloads'));
        if (!await downloadsDir.exists()) {
          await downloadsDir.create(recursive: true);
          await MusicCacheService.instance.excludeFromICloudBackup(downloadsDir.path);
        }
        final file = await MusicCacheService.instance.saveAudioAtomically(
          songId: downloadedSong.id,
          bytes: bytes,
          targetDir: downloadsDir,
          filename: '${downloadedSong.id}.mp3',
        );
        final filePath = file.path;

        // Ensure any metadata overrides are applied
        String title = downloadedSong.title;
        String artist = downloadedSong.artist;
        String? genre = downloadedSong.genre;
        if (_metadataOverrides.containsKey(downloadedSong.id)) {
          final override = _metadataOverrides[downloadedSong.id]!;
          title = override['title'] ?? title;
          artist = override['artist'] ?? artist;
          genre = override['genre'] ?? genre;
        }

        final updatedSong = downloadedSong.copyWith(
          title: title,
          artist: artist,
          genre: genre,
          filePath: filePath,
          playableUrl: filePath,
          isDownloaded: true,
          source: app.SongSource.local,
        );
        updatedSong.audioBytes = bytes; // keep in memory for immediate playback if needed
        
        _localSongs.add(updatedSong);
        await DatabaseHelper.instance.insertOrUpdateSong(updatedSong);
      } else {
        throw Exception('Download failed: ${response.statusCode}');
      }
    } catch (e) {
      appLogger.e('Download error: $e');
      rethrow;
    } finally {
      _downloadingSongIds.remove(song.id);
      _safeNotify();
    }
  }



  /// Deletes a local song from the library, database, and optionally from disk.
  /// If the file is an app-managed download (within wavvy_downloads),
  /// the physical file is also removed from disk.
  /// User-owned device files and content:// URIs are NEVER deleted from disk.
  Future<void> deleteLocalSong(String songId) async {
    final index = _localSongs.indexWhere((s) => s.id == songId);
    if (index == -1) return;

    final song = _localSongs[index];

    // Delete from disk ONLY if it is an app-managed download (inside app's wavvy_downloads directory)
    // Never delete user-owned files from the device's external library or content:// URIs
    if (song.filePath != null && !kIsWeb) {
      try {
        final filePath = song.filePath!;
        final isContentUri = filePath.startsWith('content://');

        final appDocs = await getApplicationDocumentsDirectory();
        final downloadsPath = p.join(appDocs.path, 'wavvy_downloads');
        final isAppManaged = !isContentUri && (
          p.isWithin(downloadsPath, filePath) ||
          p.normalize(filePath).startsWith(p.normalize(downloadsPath))
        );

        if (isAppManaged) {
          final file = File(filePath);
          if (await file.exists()) {
            await file.delete();
            appLogger.i('Deleted app-managed download from disk: $filePath');
          }
        } else {
          appLogger.w('Preserving user-owned file on disk: $filePath');
        }
      } catch (e) {
        appLogger.e('Failed to delete file: $e');
      }
    }

    // Remove from in-memory list
    _localSongs.removeAt(index);

    // Remove from database
    await DatabaseHelper.instance.deleteSong(songId);

    _recalculateCaches();
    _safeNotify();
  }

  /// Uploads local songs that are not already present in Google Drive.
  Future<void> uploadLocalSongsToDrive() async {
    final token = await _authService.getDriveToken();
    if (token == null) throw Exception('Not logged in to Google Drive');

    // Get the set of existing drive file names to avoid re-uploading
    final existingDriveNames = _driveSongs.map((s) => s.title.toLowerCase()).toSet();

    final songsToUpload = _localSongs.where((s) {
      return s.filePath != null && !existingDriveNames.contains(s.title.toLowerCase());
    }).toList();

    if (songsToUpload.isEmpty) {
      throw Exception('Song already on Google Drive');
    }

    // Calculate total size for progress tracking
    int totalBytes = 0;
    for (final song in songsToUpload) {
      final file = File(song.filePath!);
      if (await file.exists()) {
        totalBytes += await file.length();
      }
    }

    _isUploadingToDrive = true;
    _uploadProgress = 0.0;
    _uploadStatusText = 'Preparing upload...';
    int uploadedBytes = 0;
    _safeNotify();

    for (final song in songsToUpload) {
      try {
        final file = File(song.filePath!);
        if (!await file.exists()) continue;

        final fileLength = await file.length();
        final simpleUri = Uri.https('www.googleapis.com', '/upload/drive/v3/files', {
          'uploadType': 'media',
        });

        final request = http.StreamedRequest('POST', simpleUri);
        request.headers.addAll({
          'Authorization': 'Bearer $token',
          'Content-Type': 'audio/mpeg',
          'Content-Length': fileLength.toString(),
        });

        DateTime lastUpdate = DateTime.now();

        final stream = file.openRead();
        stream.listen((chunk) {
          request.sink.add(chunk);
          uploadedBytes += chunk.length;
          _uploadProgress = uploadedBytes / totalBytes;

          final now = DateTime.now();
          if (now.difference(lastUpdate).inMilliseconds > 100) {
            lastUpdate = now;
            final uploadedMb = (uploadedBytes / (1024 * 1024)).toStringAsFixed(1);
            final totalMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
            _uploadStatusText = 'Uploading... $uploadedMb MB / $totalMb MB';
            _safeNotify();
          }
        }, onDone: () {
          request.sink.close();
        }, onError: (e) {
          request.sink.addError(e);
        });

        final streamedResponse = await request.send();
        final uploadResponse = await http.Response.fromStream(streamedResponse);

        if (uploadResponse.statusCode == 200) {
          final data = json.decode(uploadResponse.body);
          final fileId = data['id'];
          
          // PATCH the metadata properties to Google Drive
          final patchUri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId');
          final patchBody = json.encode({
            'name': '${song.title} - ${song.artist}.mp3',
            'appProperties': {
              'title': song.title,
              'artist': song.artist,
              'genre': song.genre ?? '',
            }
          });
          
          final patchResponse = await http.patch(
            patchUri,
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: patchBody,
          );
          
          if (patchResponse.statusCode == 200) {
            appLogger.i('Uploaded and synced metadata for ${song.title} to Drive: $fileId');
          } else {
            appLogger.w('Uploaded ${song.title} but failed to sync metadata: ${patchResponse.body}');
          }
        } else {
          appLogger.e('Failed to upload ${song.title}: ${uploadResponse.body}');
        }
      } catch (e) {
        appLogger.e('Error uploading ${song.title}: $e');
      }
    }

    _uploadProgress = 1.0;
    _uploadStatusText = 'Completed';
    _safeNotify();
    
    // Give user a moment to see "Completed"
    await Future.delayed(const Duration(seconds: 2));
    
    _isUploadingToDrive = false;
    _safeNotify();

    // Refresh Drive songs list after upload
    await scanGoogleDrive(silent: true);
  }

  /// Batch 6: Memory and cache cleanup upon logout.
  /// Cancels active sync timers, wipes cached quota and Drive track lists,
  /// and recalculates library caches for a pristine logged-out state.
  void onLogout() {
    _syncTimer?.cancel();
    _syncTimer = null;
    _cachedDriveQuota = null;
    _driveQuotaCachedAt = null;
    _driveSongs = [];
    _isScanning = false;
    _scanProgress = '';
    _scanCount = 0;
    _isUploadingToDrive = false;
    _recalculateCaches();
    _safeNotify();
  }
}
