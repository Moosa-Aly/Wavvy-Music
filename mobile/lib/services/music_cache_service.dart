import 'dart:collection';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';
import '../utils/logger.dart';
import 'database_helper.dart';

/// In-Memory Least Recently Used (LRU) Cache for SongModel instances (Tier 1 RAM).
/// Provides bounded, constant O(1) (~0.05ms) access times for 100-200 active track models.
class L1SongLruCache {
  final int capacity;
  final LinkedHashMap<String, SongModel> _cache = LinkedHashMap<String, SongModel>();

  L1SongLruCache({this.capacity = 150}) {
    if (capacity < 1) {
      throw ArgumentError('L1 LRU cache capacity must be at least 1');
    }
  }

  /// Retrieves a SongModel by its ID, promoting it to Most Recently Used (MRU).
  SongModel? get(String id) {
    if (!_cache.containsKey(id)) return null;
    final song = _cache.remove(id)!;
    _cache[id] = song;
    return song;
  }

  /// Inserts or updates a SongModel, evicting the Least Recently Used (LRU) entry if capacity is reached.
  void put(SongModel song) {
    if (_cache.containsKey(song.id)) {
      _cache.remove(song.id);
    } else if (_cache.length >= capacity) {
      final oldestKey = _cache.keys.first;
      _cache.remove(oldestKey);
    }
    _cache[song.id] = song;
  }

  /// Inserts multiple SongModel instances.
  void putAll(Iterable<SongModel> songs) {
    for (final song in songs) {
      put(song);
    }
  }

  /// Invalidates (removes) a cached entry by ID.
  SongModel? invalidate(String id) {
    return _cache.remove(id);
  }

  /// Invalidates multiple cached entries. If [ids] is null, clears the entire cache.
  void invalidateAll([Iterable<String>? ids]) {
    if (ids == null) {
      _cache.clear();
    } else {
      for (final id in ids) {
        _cache.remove(id);
      }
    }
  }

  /// Checks if a song is cached in L1 without mutating LRU order.
  bool contains(String id) => _cache.containsKey(id);

  /// Current number of items in L1 cache.
  int get length => _cache.length;

  /// True if L1 cache is empty.
  bool get isEmpty => _cache.isEmpty;

  /// Clears all entries from L1 cache.
  void clear() => _cache.clear();

  /// Returns an unmodifiable snapshot of cached songs.
  List<SongModel> get values => List.unmodifiable(_cache.values);
}

/// 4-Tier Music Caching & Download Engine
/// - Tier 1 (L1 RAM): In-Memory LRU cache for 100–200 active track models (0.05ms access)
/// - Tier 2 (L2 SQLite): Persistent metadata, playlists, history, download states (DatabaseHelper)
/// - Tier 3 (Disk Audio): Audio file cache with atomic download (.tmp -> final file) & active playback protection
/// - Tier 4 (Disk Artwork): Resized thumbnails (300x300) on disk, never in DB
class MusicCacheService {
  static final MusicCacheService instance = MusicCacheService._internal();

  factory MusicCacheService() => instance;

  static const MethodChannel _cacheChannel = MethodChannel('com.wavvy.music/cache');

  /// Quota Constants
  static const int defaultAudioQuotaBytes = 2 * 1024 * 1024 * 1024; // 2 GB
  static const int defaultArtworkQuotaBytes = 250 * 1024 * 1024; // 250 MB

  // Tier 1 LRU Cache
  L1SongLruCache _l1Cache;
  L1SongLruCache get l1Cache => _l1Cache;

  // Active Playback Eviction Protection
  String? _activePlaybackTrackId;
  String? _activePlaybackFilePath;

  // Directory Overrides for Testing / Diagnostics
  Directory? _customAudioCacheDir;
  Directory? _customArtworkCacheDir;

  MusicCacheService._internal({int l1Capacity = 150})
      : _l1Cache = L1SongLruCache(capacity: l1Capacity);

  // --- Tier 1 (L1 RAM) API ---

  /// Retrieves a track from L1 RAM cache. Returns null if not cached.
  SongModel? getL1Song(String id) => _l1Cache.get(id);

  /// Stores a track in L1 RAM cache.
  void putL1Song(SongModel song) => _l1Cache.put(song);

  /// Stores multiple tracks in L1 RAM cache.
  void putAllL1Songs(Iterable<SongModel> songs) => _l1Cache.putAll(songs);

  /// Reactive Cache Invalidation for a single track ID.
  void invalidateSong(String id) {
    _l1Cache.invalidate(id);
    appLogger.d('MusicCacheService: Invalidate L1 entry for $id');
  }

  /// Reactive Cache Invalidation for a list of track IDs.
  void invalidateSongs(Iterable<String> ids) {
    _l1Cache.invalidateAll(ids);
    appLogger.d('MusicCacheService: Invalidate ${ids.length} L1 entries');
  }

  /// Clears all Tier 1 memory entries.
  void clearL1Cache() => _l1Cache.clear();

  // --- Tier 1 + Tier 2 (Coordinated Retrieval) ---

  /// Coordinated 2-Tier track lookup:
  /// 1. Checks Tier 1 (L1 RAM LRU) for instant O(1) hit (~0.05ms).
  /// 2. Falls back to Tier 2 (L2 SQLite) via DatabaseHelper.getSongById(id).
  /// 3. If found in SQLite, populates Tier 1 RAM cache and returns.
  Future<SongModel?> getSong(String id) async {
    // Tier 1 Hit
    final l1Track = _l1Cache.get(id);
    if (l1Track != null) return l1Track;

    if (kIsWeb) return null;

    // Tier 2 Hit (SQLite)
    try {
      final dbTrack = await DatabaseHelper.instance.getSongById(id);
      if (dbTrack != null) {
        _l1Cache.put(dbTrack);
        return dbTrack;
      }
    } catch (e) {
      appLogger.e('MusicCacheService.getSong Tier 2 lookup error: $e');
    }

    return null;
  }

  // --- Tier 3 (Disk Audio Cache & Atomic Download Engine) ---

  /// Returns the audio cache directory, creating it and applying iOS backup exclusion if needed.
  Future<Directory> getAudioCacheDirectory() async {
    if (_customAudioCacheDir != null) return _customAudioCacheDir!;
    if (kIsWeb) throw UnsupportedError('File system not supported on web');

    final baseDir = await getApplicationSupportDirectory();
    final audioDir = Directory(p.join(baseDir.path, 'wavvy_audio_cache'));
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
      await excludeFromICloudBackup(audioDir.path);
    }
    return audioDir;
  }

  /// Returns the app-managed downloads directory.
  Future<Directory> getDownloadsDirectory() async {
    if (kIsWeb) throw UnsupportedError('File system not supported on web');
    final appDocs = await getApplicationDocumentsDirectory();
    final downloadsDir = Directory(p.join(appDocs.path, 'wavvy_downloads'));
    if (!await downloadsDir.exists()) {
      await downloadsDir.create(recursive: true);
      await excludeFromICloudBackup(downloadsDir.path);
    }
    return downloadsDir;
  }

  /// Searches Tier 3 Disk Audio Cache and Downloads directory for a cached song file.
  Future<File?> getAudioFile(String songId) async {
    if (kIsWeb || songId.isEmpty) return null;

    try {
      // 1. Check in downloads directory
      final downloadsDir = await getDownloadsDirectory();
      final downloadFile = File(p.join(downloadsDir.path, '$songId.mp3'));
      if (await downloadFile.exists() && await downloadFile.length() > 0) {
        return downloadFile;
      }

      // 2. Check in audio cache directory
      final audioDir = await getAudioCacheDirectory();
      final cacheFile = File(p.join(audioDir.path, '$songId.mp3'));
      if (await cacheFile.exists() && await cacheFile.length() > 0) {
        return cacheFile;
      }
    } catch (e) {
      appLogger.e('MusicCacheService.getAudioFile failed for $songId: $e');
    }

    return null;
  }

  /// Returns true if an audio file exists locally on disk for the given song.
  Future<bool> isAudioCached(String songId) async {
    final file = await getAudioFile(songId);
    return file != null;
  }

  /// Standardized Atomic File Writer:
  /// Writes data to a temporary file (`.tmp.<timestamp>`) and atomically renames to [finalPath].
  /// If an error or cancellation occurs, the partial `.tmp` file is safely deleted.
  Future<File> saveAudioAtomically({
    required String songId,
    required List<int> bytes,
    Directory? targetDir,
    String? filename,
  }) async {
    if (kIsWeb) throw UnsupportedError('Disk writing not supported on web');
    if (bytes.isEmpty) {
      throw ArgumentError('Audio byte content cannot be empty');
    }

    final dir = targetDir ?? await getAudioCacheDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final finalFilename = filename ?? '$songId.mp3';
    final finalPath = p.join(dir.path, finalFilename);
    final tempPath = p.join(dir.path, '$finalFilename.tmp.${DateTime.now().millisecondsSinceEpoch}');
    final tempFile = File(tempPath);
    final finalFile = File(finalPath);

    try {
      // 1. Write full byte stream to temporary file
      await tempFile.writeAsBytes(bytes, flush: true);

      // Verify file integrity
      final writtenSize = await tempFile.length();
      if (writtenSize != bytes.length) {
        throw StateError('Incomplete write: expected ${bytes.length} bytes, wrote $writtenSize');
      }

      // 2. Atomic rename to final path (replacing existing if present)
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tempFile.rename(finalPath);

      appLogger.i('MusicCacheService: Atomically saved audio file to $finalPath (${bytes.length} bytes)');
      return finalFile;
    } catch (e) {
      // Cleanup partial .tmp file on error / interruption
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
          appLogger.w('MusicCacheService: Cleaned up partial temporary file $tempPath');
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Cleans up any orphaned `.tmp` files left by crashes or aborted downloads.
  Future<int> cleanupOrphanedTempFiles([Directory? dir]) async {
    if (kIsWeb) return 0;
    int cleaned = 0;

    try {
      final targetDirs = <Directory>[];
      if (dir != null) {
        targetDirs.add(dir);
      } else {
        targetDirs.add(await getAudioCacheDirectory());
        targetDirs.add(await getDownloadsDirectory());
        targetDirs.add(await getArtworkCacheDirectory());
      }

      for (final d in targetDirs) {
        if (!await d.exists()) continue;
        final entities = d.listSync();
        for (final entity in entities) {
          if (entity is File && (entity.path.contains('.tmp') || entity.path.endsWith('.tmp'))) {
            try {
              await entity.delete();
              cleaned++;
              appLogger.d('MusicCacheService: Purged orphaned temp file: ${entity.path}');
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      appLogger.e('MusicCacheService.cleanupOrphanedTempFiles error: $e');
    }

    return cleaned;
  }

  // --- Active Playback Protection ---

  /// Registers the currently active playing track to guarantee it is NEVER evicted by cache cleaners.
  void setActivePlayback({String? trackId, String? filePath}) {
    _activePlaybackTrackId = trackId;
    _activePlaybackFilePath = filePath;
    appLogger.d('MusicCacheService: Active playback protected: ID=$trackId, Path=$filePath');
  }

  /// Determines if a file is currently active in playback.
  bool isCurrentlyPlaying(File file, [String? songId]) {
    if (_activePlaybackTrackId != null) {
      if (songId != null && songId == _activePlaybackTrackId) return true;
      if (p.basename(file.path).startsWith(_activePlaybackTrackId!)) return true;
    }
    if (_activePlaybackFilePath != null) {
      final activeNormalized = p.normalize(_activePlaybackFilePath!);
      final fileNormalized = p.normalize(file.path);
      if (activeNormalized == fileNormalized) return true;
      if (p.basename(activeNormalized) == p.basename(fileNormalized)) return true;
    }
    return false;
  }

  /// Enforces Tier 3 Disk Audio Cache quota (default 2 GB).
  /// Never evicts the currently playing track.
  /// Evicts oldest accessed/modified files first until cache size drops below target.
  Future<int> enforceAudioCacheQuota({
    int quotaBytes = defaultAudioQuotaBytes,
    Set<String>? protectedTrackIds,
  }) async {
    if (kIsWeb) return 0;

    int freedBytes = 0;
    try {
      final audioDir = await getAudioCacheDirectory();
      if (!await audioDir.exists()) return 0;

      final files = audioDir
          .listSync()
          .whereType<File>()
          .where((f) => !f.path.contains('.tmp'))
          .toList();

      int totalBytes = 0;
      final fileStats = <File, FileStat>{};
      for (final f in files) {
        final stat = f.statSync();
        fileStats[f] = stat;
        totalBytes += stat.size;
      }

      if (totalBytes <= quotaBytes) {
        return 0; // Within quota limit
      }

      // Evict candidates down to 85% of quota to avoid flapping
      final targetBytes = (quotaBytes * 0.85).round();

      // Sort files by modified timestamp ascending (oldest first)
      files.sort((a, b) => (fileStats[a]?.modified ?? DateTime.now())
          .compareTo(fileStats[b]?.modified ?? DateTime.now()));

      for (final file in files) {
        if (totalBytes <= targetBytes) break;

        final basename = p.basenameWithoutExtension(file.path);
        // Eviction Protection: NEVER evict active playback track or explicitly protected tracks
        if (isCurrentlyPlaying(file, basename)) {
          appLogger.i('MusicCacheService: Skipping eviction for active playback file ${file.path}');
          continue;
        }
        if (protectedTrackIds != null && protectedTrackIds.contains(basename)) {
          continue;
        }

        final fileSize = fileStats[file]?.size ?? 0;
        try {
          await file.delete();
          totalBytes -= fileSize;
          freedBytes += fileSize;
          appLogger.i('MusicCacheService: Evicted audio cache file ${file.path} ($fileSize bytes)');
        } catch (e) {
          appLogger.w('MusicCacheService: Failed to evict file ${file.path}: $e');
        }
      }
    } catch (e) {
      appLogger.e('MusicCacheService.enforceAudioCacheQuota error: $e');
    }

    return freedBytes;
  }

  // --- Tier 4 (Disk Artwork Cache) ---

  /// Returns the artwork cache directory, applying iOS backup exclusion if needed.
  Future<Directory> getArtworkCacheDirectory() async {
    if (_customArtworkCacheDir != null) return _customArtworkCacheDir!;
    if (kIsWeb) throw UnsupportedError('File system not supported on web');

    final baseDir = await getApplicationSupportDirectory();
    final artDir = Directory(p.join(baseDir.path, 'wavvy_artwork_cache'));
    if (!await artDir.exists()) {
      await artDir.create(recursive: true);
      await excludeFromICloudBackup(artDir.path);
    }
    return artDir;
  }

  /// Looks up resized thumbnail artwork (300x300) on disk.
  Future<File?> getArtworkFile(String songId) async {
    if (kIsWeb || songId.isEmpty) return null;

    try {
      final artDir = await getArtworkCacheDirectory();
      // Check 300x300 thumbnail first
      final thumbFile = File(p.join(artDir.path, '${songId}_300x300.jpg'));
      if (await thumbFile.exists() && await thumbFile.length() > 0) {
        return thumbFile;
      }

      // Check standard art file fallback
      final standardFile = File(p.join(artDir.path, '$songId.jpg'));
      if (await standardFile.exists() && await standardFile.length() > 0) {
        return standardFile;
      }
    } catch (e) {
      appLogger.e('MusicCacheService.getArtworkFile failed for $songId: $e');
    }

    return null;
  }

  /// Retrieves cached artwork bytes from disk.
  Future<Uint8List?> getCachedArtworkBytes(String songId) async {
    final file = await getArtworkFile(songId);
    if (file != null) {
      try {
        return await file.readAsBytes();
      } catch (e) {
        appLogger.e('MusicCacheService.getCachedArtworkBytes read error: $e');
      }
    }
    return null;
  }

  /// Atomically saves thumbnail artwork (300x300) to disk.
  /// Never stores image BLOBs in the SQLite database.
  Future<File> saveArtworkAtomically({
    required String songId,
    required Uint8List bytes,
    Directory? targetDir,
  }) async {
    if (kIsWeb) throw UnsupportedError('Disk writing not supported on web');
    if (bytes.isEmpty) {
      throw ArgumentError('Artwork byte content cannot be empty');
    }

    final dir = targetDir ?? await getArtworkCacheDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final finalFilename = '${songId}_300x300.jpg';
    final finalPath = p.join(dir.path, finalFilename);
    final tempPath = p.join(dir.path, '$finalFilename.tmp.${DateTime.now().millisecondsSinceEpoch}');
    final tempFile = File(tempPath);
    final finalFile = File(finalPath);

    try {
      await tempFile.writeAsBytes(bytes, flush: true);

      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await tempFile.rename(finalPath);

      appLogger.d('MusicCacheService: Atomically saved thumbnail artwork to $finalPath');
      return finalFile;
    } catch (e) {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Enforces Tier 4 Disk Artwork Cache quota (default 250 MB).
  Future<int> enforceArtworkCacheQuota({int quotaBytes = defaultArtworkQuotaBytes}) async {
    if (kIsWeb) return 0;

    int freedBytes = 0;
    try {
      final artDir = await getArtworkCacheDirectory();
      if (!await artDir.exists()) return 0;

      final files = artDir
          .listSync()
          .whereType<File>()
          .where((f) => !f.path.contains('.tmp'))
          .toList();

      int totalBytes = 0;
      final fileStats = <File, FileStat>{};
      for (final f in files) {
        final stat = f.statSync();
        fileStats[f] = stat;
        totalBytes += stat.size;
      }

      if (totalBytes <= quotaBytes) {
        return 0;
      }

      final targetBytes = (quotaBytes * 0.85).round();

      // Sort by modified ascending (oldest first)
      files.sort((a, b) => (fileStats[a]?.modified ?? DateTime.now())
          .compareTo(fileStats[b]?.modified ?? DateTime.now()));

      for (final file in files) {
        if (totalBytes <= targetBytes) break;
        final size = fileStats[file]?.size ?? 0;
        try {
          await file.delete();
          totalBytes -= size;
          freedBytes += size;
        } catch (_) {}
      }
    } catch (e) {
      appLogger.e('MusicCacheService.enforceArtworkCacheQuota error: $e');
    }

    return freedBytes;
  }

  // --- iOS iCloud Backup Exclusion ---

  /// Excludes the specified directory or file path from iOS iCloud backup
  /// via NSURLIsExcludedFromBackupKey using the native method channel bridge.
  /// Safely returns true on Android, Windows, and web without error.
  Future<bool> excludeFromICloudBackup(String path) async {
    if (kIsWeb) return true;
    if (!Platform.isIOS) return true;

    try {
      final result = await _cacheChannel.invokeMethod<bool>('excludeFromBackup', {
        'path': path,
      });
      appLogger.i('MusicCacheService: Excluded path from iCloud backup: $path ($result)');
      return result ?? true;
    } on MissingPluginException {
      // In tests or environments without native handler
      return true;
    } catch (e) {
      appLogger.w('MusicCacheService: Failed to exclude $path from iCloud backup: $e');
      return false;
    }
  }

  // --- Diagnostics & Testing Utilities ---

  /// Clears all L1 cache and resets internal state.
  void clearAll() {
    _l1Cache.clear();
    _activePlaybackTrackId = null;
    _activePlaybackFilePath = null;
  }

  @visibleForTesting
  void resetForTesting({int l1Capacity = 150}) {
    _l1Cache = L1SongLruCache(capacity: l1Capacity);
    _activePlaybackTrackId = null;
    _activePlaybackFilePath = null;
    _customAudioCacheDir = null;
    _customArtworkCacheDir = null;
  }

  @visibleForTesting
  void setCustomDirectoriesForTesting({
    Directory? audioDir,
    Directory? artworkDir,
  }) {
    _customAudioCacheDir = audioDir;
    _customArtworkCacheDir = artworkDir;
  }
}
