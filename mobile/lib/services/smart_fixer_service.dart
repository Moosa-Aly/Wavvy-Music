import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/song_model.dart';
import 'music_service.dart';
import 'musicbrainz_service.dart';
import 'acoustid_service.dart';
import 'coverart_service.dart';
import 'fingerprint_service.dart';
import '../utils/filename_parser.dart';
import '../utils/metadata_bridge.dart';
import '../utils/logger.dart';

enum FixerStep { idle, searching, fingerprinting, identifying, fetchingMetadata, downloadingCover, writingTags, done, failed }

class FixerProgress {
  final FixerStep step;
  final String statusText;
  final double progress;
  final String? error;
  final SongModel? song;
  final Map<String, dynamic>? result;

  FixerProgress({
    this.step = FixerStep.idle,
    this.statusText = '',
    this.progress = 0.0,
    this.error,
    this.song,
    this.result,
  });
}

class SmartFixerService extends ChangeNotifier {
  final MusicBrainzService _musicbrainz = MusicBrainzService();
  final AcoustIdService _acoustid = AcoustIdService();
  final CoverArtService _coverart = CoverArtService();
  final FingerprintService _fingerprint = FingerprintService();

  final List<FixerProgress> _batchResults = [];
  FixerProgress _current = FixerProgress();
  bool _isFixing = false;
  int _fixedCount = 0;
  int _failedCount = 0;

  FixerProgress get currentProgress => _current;
  List<FixerProgress> get batchResults => _batchResults;
  bool get isFixing => _isFixing;
  int get fixedCount => _fixedCount;
  int get failedCount => _failedCount;

  bool _isBatchMode = false;

  /// Fix a single song. Try: filename parse → MusicBrainz text search → fingerprint lookup.
  Future<Map<String, dynamic>?> fixSong({
    required SongModel song,
    required MusicService musicService,
  }) async {
    if (_isFixing && !_isBatchMode) return null;
    _isFixing = true;
    _emit(FixerStep.searching, 'Analyzing "${song.title}"...', 0.05);

    Map<String, dynamic>? metadata;

    // ── Step 1: Try filename parsing (free, instant) ──
    String searchTitle = song.title;
    String searchArtist = song.artist;

    if (song.filePath != null) {
      final originalName = song.filePath!.split('/').last;
      final parsed = FilenameParser.parse(originalName);
      if (parsed != null) {
        searchTitle = parsed['title']!;
        searchArtist = parsed['artist']!;
      }
    }

    // ── Step 2: MusicBrainz text search (free, no fingerprint needed) ──
    _emit(FixerStep.searching, 'Searching MusicBrainz for "$searchTitle"...', 0.15);
    metadata = await _musicbrainz.searchByArtistTitle(searchArtist, searchTitle).timeout(
      const Duration(seconds: 15),
      onTimeout: () => null,
    );

    // ── Step 3: If text search failed, try fingerprint ──
    if (metadata == null && song.filePath != null) {
      _emit(FixerStep.fingerprinting, 'Text search failed. Fingerprinting audio...', 0.30);

      final fp = await _fingerprint.generateFingerprint(song.filePath!);
      if (fp != null) {
        _emit(FixerStep.identifying, 'Identifying via AcoustID...', 0.45);

        final recordingId = await _acoustid.lookupRecordingId(
          fingerprint: fp,
          durationSeconds: (song.durationMs ?? 0) ~/ 1000,
        ).timeout(const Duration(seconds: 15), onTimeout: () => null);

        if (recordingId != null) {
          _emit(FixerStep.fetchingMetadata, 'Fetching full metadata...', 0.60);
          metadata = await _musicbrainz.lookupById(recordingId).timeout(
            const Duration(seconds: 15),
            onTimeout: () => null,
          );
        }
      }
    }

    if (metadata == null) {
      _emit(FixerStep.failed, '', 1.0, error: 'Could not identify "${song.title}"');
      if (!_isBatchMode) _isFixing = false;
      _failedCount++;
      notifyListeners();
      return null; // Don't return _pack() on failure
    }

    // ── Step 4: Download cover art ──
    _emit(FixerStep.downloadingCover, 'Downloading album cover...', 0.70);
    Uint8List? coverBytes;

    final rgId = metadata['releaseGroupId'] as String?;
    if (rgId != null && rgId.isNotEmpty) {
      coverBytes = await _coverart.fromMusicBrainz(rgId).timeout(
        const Duration(seconds: 15),
        onTimeout: () => null,
      );
    }
    if (coverBytes == null) {
      coverBytes = await _coverart.searchCover(
        metadata['artist'] as String,
        metadata['album'] as String? ?? '',
      ).timeout(const Duration(seconds: 15), onTimeout: () => null);
    }

    // ── Step 5: Write ID3 tags to file ──
    _emit(FixerStep.writingTags, 'Writing tags to file...', 0.85);

    final tags = <String, String>{
      'title': metadata['title'] as String,
      'artist': metadata['artist'] as String,
      'album': metadata['album'] as String? ?? '',
      'genre': metadata['genre'] as String? ?? '',
      'year': metadata['year'] as String? ?? '',
    };

    if (song.filePath != null) {
      await MetadataBridge.writeTags(song.filePath!, tags);
      if (coverBytes != null) {
        await MetadataBridge.writeCoverArt(song.filePath!, coverBytes);
      }
    }

    // Update in-app state
    await musicService.updateSongMetadata(
      song.id,
      title: tags['title']!,
      artist: tags['artist']!,
      genre: tags['genre'] ?? '',
    );

    if (coverBytes != null) {
      song.artworkBytes = coverBytes;
    }

    _emit(FixerStep.done, '✓ ${tags['title']}', 1.0);
    if (!_isBatchMode) _isFixing = false;
    _fixedCount++;
    notifyListeners();

    return _pack(song, metadata, coverBytes: coverBytes);
  }

  /// Batch fix. Processes sequentially with 350ms delay between calls (API rate limit).
  Future<void> fixBatch({
    required List<SongModel> songs,
    required MusicService musicService,
  }) async {
    _batchResults.clear();
    _fixedCount = 0;
    _failedCount = 0;
    _isFixing = true;
    _isBatchMode = true;
    notifyListeners();

    for (int i = 0; i < songs.length; i++) {
      if (!_isFixing) break;

      _emit(FixerStep.searching, 'Processing ${i + 1} of ${songs.length}...', 0.0);
      final result = await fixSong(song: songs[i], musicService: musicService);
      
      _batchResults.add(FixerProgress(
        step: result != null ? FixerStep.done : FixerStep.failed,
        statusText: result != null ? (result['title'] as String? ?? songs[i].title) : songs[i].title,
        song: songs[i],
        result: result,
      ));
      notifyListeners();

      // Rate limit: 1100ms between API calls (MusicBrainz: 1 req/sec)
      if (i < songs.length - 1) {
        await Future.delayed(const Duration(milliseconds: 1100));
      }
    }

    _isFixing = false;
    _isBatchMode = false;
    notifyListeners();
  }

  void cancel() {
    _isFixing = false;
    notifyListeners();
  }

  void clear() {
    _batchResults.clear();
    _fixedCount = 0;
    _failedCount = 0;
    _current = FixerProgress();
    notifyListeners();
  }

  void _emit(FixerStep step, String text, double progress, {String? error}) {
    _current = FixerProgress(step: step, statusText: text, progress: progress, error: error);
    notifyListeners();
  }

  Map<String, dynamic> _pack(SongModel song, Map<String, dynamic>? meta, {Uint8List? coverBytes}) {
    return {
      'originalTitle': song.title,
      'originalArtist': song.artist,
      'title': meta?['title'] ?? song.title,
      'artist': meta?['artist'] ?? song.artist,
      'album': meta?['album'] ?? '',
      'year': meta?['year'] ?? '',
      'genre': meta?['genre'] ?? '',
      'coverBytes': coverBytes,
    };
  }
}
