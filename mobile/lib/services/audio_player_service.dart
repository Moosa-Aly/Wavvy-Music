import 'dart:async';
import '../utils/logger.dart';
import 'package:http/http.dart' as http;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/song_model.dart';
import '../models/listening_session.dart';
import 'database_helper.dart';
import 'music_cache_service.dart';
import 'auth_service.dart';


class AudioPlayerService extends ChangeNotifier with WidgetsBindingObserver {
  late final AudioPlayer _player;
  AndroidEqualizer? _equalizer;
  bool _eqEnabled = false;
  List<double> _currentEqBands = List.filled(10, 0.0);
  String _activePresetId = 'Reference';
  int _eqUpdateEpoch = 0;
  bool _isUpdatingHwEq = false;
  Timer? _persistEqTimer;

  // Batch 4: Position write throttling & concurrency guards
  static const Duration _progressThrottleInterval = Duration(seconds: 20);
  DateTime? _lastProgressSaveTime;
  Timer? _saveStateDebounceTimer;
  int _loadEpoch = 0;

  SongModel? _currentTrack;
  List<SongModel> _playQueue = [];
  int _queueIndex = -1;
  
  bool _isPlaying = false;
  bool _isShuffle = false;
  int _repeatMode = 0; // 0=off, 1=all, 2=one
  
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  // Session tracking
  DateTime? _sessionStartTime;
  int _accumulatedListenMs = 0;
  bool _playCountRecorded = false;
  int _lastPositionMs = 0;

  final List<SongModel> _recentTracks = [];
  String _audioQuality = 'Original source';

  SongModel? get currentTrack => _currentTrack;
  List<SongModel> get playQueue => _playQueue;
  int get queueIndex => _queueIndex;
  
  bool get isPlaying => _isPlaying;
  bool get isShuffle => _isShuffle;
  int get repeatMode => _repeatMode;
  
  Duration get position => _position;
  Duration get duration => _duration;
  
  List<SongModel> get recentTracks => _recentTracks;
  String get audioQuality => _audioQuality;
  bool get eqEnabled => _eqEnabled;
  String get activePresetId => _activePresetId;
  List<double> get currentEqBands => List.unmodifiable(_currentEqBands);
  double get volume => _player.volume;


  AuthService? _authService;


  AudioPlayerService() {
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _equalizer = AndroidEqualizer();
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(
          androidAudioEffects: [_equalizer!],
        ),
      );
    } else {
      _player = AudioPlayer();
    }
    _initStreams();
    _loadSavedState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      flushState();
    }
  }

  /// Debounced state persistence for rapid UI interactions (e.g. scrubbing, rapid skipping)
  void _debounceSaveState() {
    _saveStateDebounceTimer?.cancel();
    _saveStateDebounceTimer = Timer(const Duration(milliseconds: 300), () {
      _lastProgressSaveTime = DateTime.now();
      _saveState();
      if (_currentTrack != null) {
        DatabaseHelper.instance.savePlaybackProgress(
          songId: _currentTrack!.id,
          positionMs: _position.inMilliseconds,
          durationMs: _duration.inMilliseconds,
          isPlaying: _isPlaying,
        );
      }
    });
  }

  /// Immediately flushes volatile playback progress and history to durable storage.
  Future<void> flushState() async {
    _saveStateDebounceTimer?.cancel();
    _lastProgressSaveTime = DateTime.now();
    await _saveState();
    if (_currentTrack != null) {
      await DatabaseHelper.instance.savePlaybackProgress(
        songId: _currentTrack!.id,
        positionMs: _position.inMilliseconds,
        durationMs: _duration.inMilliseconds,
        isPlaying: _isPlaying,
      );
    }
  }

  Future<void> _loadSavedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trackStr = prefs.getString('last_track');
      final positionMs = prefs.getInt('last_position');

      if (trackStr != null) {
        final trackMap = jsonDecode(trackStr);
        _currentTrack = SongModel.fromMap(trackMap);
        if (positionMs != null) {
          _position = Duration(milliseconds: positionMs);
        }
        if (_currentTrack?.durationMs != null && _currentTrack!.durationMs! > 0) {
          _duration = Duration(milliseconds: _currentTrack!.durationMs!);
        }
        
        // Prepare the audio source but do not auto-play
        final source = await _resolveAudioSource(_currentTrack!);
        if (source != null) {
          await _player.setAudioSource(source);
        }

        if (positionMs != null) {
          await _player.seek(_position);
        }
        notifyListeners();
      }

      // SQLite playback state fallback if position was not restored
      if (_position == Duration.zero) {
        final sqliteProgress = await DatabaseHelper.instance.getPlaybackState();
        if (sqliteProgress != null) {
          final posMs = sqliteProgress['position_ms'] as int?;
          if (posMs != null && posMs > 0) {
            _position = Duration(milliseconds: posMs);
          }
        }
      }

      // --- Restore persisted EQ state ---
      _eqEnabled = prefs.getBool('eq_enabled') ?? false;
      _activePresetId = prefs.getString('eq_active_preset_id') ?? 'Reference';
      const legacyPresetMap = {
        'Flat Reference': 'Reference',
        'Wavvy Classic': 'Classic',
        'Deep Bass': 'Deep',
        'Crystal Vocal': 'Vocal',
        'Acoustic Stage': 'Acoustic',
        'Electronic Surge': 'Electronic',
        'Night Mode': 'Night',
        'Lo-Fi Haze': 'Lofi',
        'Concert Arena': 'Concert',
        'Cinematic': 'Cinema',
      };
      if (legacyPresetMap.containsKey(_activePresetId)) {
        _activePresetId = legacyPresetMap[_activePresetId]!;
      }
      final bandsJson = prefs.getString('eq_custom_bands');
      if (bandsJson != null) {
        final decoded = jsonDecode(bandsJson) as List;
        _currentEqBands = decoded.map((e) => (e as num).toDouble()).toList();
      }
      notifyListeners();
    } catch (e) {
      appLogger.e('Error loading saved state: $e');
    }
  }

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_currentTrack != null) {
        prefs.setString('last_track', jsonEncode(_currentTrack!.toMap()));
        prefs.setInt('last_position', _position.inMilliseconds);
      }
    } catch (e) {
      appLogger.e('Error saving state: $e');
    }
  }

  void _initStreams() {
    _player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      notifyListeners();

      if (state.processingState == ProcessingState.completed) {
        _onTrackEnded();
      }
    });

    _player.positionStream.listen((pos) {
      if (_isPlaying && _duration.inMilliseconds > 0) {
        final currentMs = pos.inMilliseconds;
        final delta = currentMs - _lastPositionMs;
        // If delta is small (not a seek), accumulate play time
        if (delta > 0 && delta < 2000) {
          _accumulatedListenMs += delta;
        }
        _lastPositionMs = currentMs;

        // Check threshold for recording a play count (min 15s or 50% of song, capped at 30s)
        if (!_playCountRecorded && _currentTrack != null) {
          final halfDuration = (_duration.inMilliseconds * 0.5).round();
          final thresholdMs = max(15000, min(30000, halfDuration));
          if (_accumulatedListenMs >= thresholdMs) {
            _recordPlayCount(_currentTrack!);
            _playCountRecorded = true;
          }
        }
      } else {
        _lastPositionMs = pos.inMilliseconds;
      }

      // Live volatile playback position maintained in-memory (60fps reactive UI updates)
      _position = pos;
      notifyListeners();

      // Batch 4: Throttled progress persistence to SQLite & SharedPreferences (max once per 20 seconds)
      final now = DateTime.now();
      if (_lastProgressSaveTime == null ||
          now.difference(_lastProgressSaveTime!) >= _progressThrottleInterval) {
        _lastProgressSaveTime = now;
        _saveState();
        if (_currentTrack != null) {
          DatabaseHelper.instance.savePlaybackProgress(
            songId: _currentTrack!.id,
            positionMs: pos.inMilliseconds,
            durationMs: _duration.inMilliseconds,
            isPlaying: _isPlaying,
          );
        }
      }
    });

    _player.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });
  }



  void attachAuthService(AuthService auth) {
    _authService = auth;
  }



  void _onTrackEnded() {
    _finalizeSession();

    if (_repeatMode == 2) {
      // Repeat-one: Reset counters for clean loop recording
      _sessionStartTime = DateTime.now();
      _accumulatedListenMs = 0;
      _playCountRecorded = false;
      _lastPositionMs = 0;
      seek(Duration.zero);
      _player.play();
    } else {
      skipNext();
    }
  }



  void setAudioQuality(String quality) {
    _audioQuality = quality;
    appLogger.i('Audio quality set to $_audioQuality');
    notifyListeners();
  }

  Future<AudioSource?> _resolveAudioSource(SongModel song) async {
    if (kIsWeb && song.playableUrl != null) {
      return AudioSource.uri(Uri.parse(song.playableUrl!));
    }

    // Tier 3 Disk Audio Cache lookup: check for local cached audio before network streaming
    final cachedFile = await MusicCacheService.instance.getAudioFile(song.id);
    if (cachedFile != null && await cachedFile.exists()) {
      appLogger.i('AudioPlayerService: Playing from Tier 3 Disk Audio Cache: ${cachedFile.path}');
      return AudioSource.uri(Uri.file(cachedFile.path));
    }

    if (song.source == SongSource.googleDrive && !song.isDownloaded) {
      if (song.driveFileId == null) {
        appLogger.e("Cannot stream Drive track: null driveFileId (likely a local file from host)");
        return null; // Guest cannot play host's local file
      }
      final token = await _authService?.getStreamingToken();
      if (token != null) {
        final url = 'https://www.googleapis.com/drive/v3/files/${song.driveFileId}?alt=media';
        
        // Resolve redirect manually since ExoPlayer drops headers on redirect
        String finalUrl = url;
        final client = http.Client();
        try {
          final request = http.Request('GET', Uri.parse(url))
            ..followRedirects = false
            ..headers['Authorization'] = 'Bearer $token';
          final response = await client.send(request);
          if (response.statusCode >= 300 && response.statusCode < 400) {
            finalUrl = response.headers['location'] ?? url;
          }
        } catch (e) {
          appLogger.e("Failed to resolve Drive redirect: $e");
        } finally {
          client.close();
        }

        final uri = Uri.parse(finalUrl);
        final headers = uri.host.contains('googleapis.com') ? {'Authorization': 'Bearer $token'} : null;
        
        return AudioSource.uri(
          uri,
          headers: headers,
        );
      } else {
        appLogger.e("Cannot stream Drive track: no token");
        throw Exception('Cannot stream Drive track: Authentication failed.');
      }
    } else if (song.filePath != null) {
      return AudioSource.uri(Uri.file(song.filePath!));
    } else if (song.playableUrl != null) {
      return AudioSource.uri(Uri.parse(song.playableUrl!));
    }
    return null;
  }

  Future<void> playTrack(SongModel song, List<SongModel> contextQueue, int index) async {
    _playQueue = contextQueue;
    _queueIndex = index;
    
    await _loadAndPlay(song);
  }

  Future<void> _loadAndPlay(SongModel song, {bool autoPlay = true}) async {
    final currentEpoch = ++_loadEpoch;

    // Snapshot prior track & session before state mutation
    final prevTrack = _currentTrack;
    final prevStartTime = _sessionStartTime;
    final prevListenedMs = _accumulatedListenMs;
    final prevCountRecorded = _playCountRecorded;

    // Reset session tracking for incoming track
    _currentTrack = song;
    // Register active playback with Tier 3 cache cleaner to guarantee eviction immunity
    MusicCacheService.instance.setActivePlayback(
      trackId: song.id,
      filePath: song.filePath,
    );
    _position = Duration.zero;
    _duration = song.durationMs != null ? Duration(milliseconds: song.durationMs!) : Duration.zero;
    _sessionStartTime = DateTime.now();
    _accumulatedListenMs = 0;
    _playCountRecorded = false;
    _lastPositionMs = 0;

    // Asynchronously finalize previous session ONLY if played >= 15 seconds (15000ms)
    // Rapid song skips (< 15s) are cleanly dropped with zero DB write storms!
    if (prevTrack != null && prevStartTime != null && prevListenedMs >= 15000) {
      _saveSessionForTrack(
        track: prevTrack,
        startTime: prevStartTime,
        listenedMs: prevListenedMs,
        durationMs: prevTrack.durationMs ?? 0,
        countedAsPlay: prevCountRecorded,
      );
    }

    notifyListeners();

    // Debounce state persistence so rapid skipping doesn't hammer disk I/O
    _debounceSaveState();

    // Add to recents
    _recentTracks.removeWhere((t) => t.id == song.id);
    _recentTracks.insert(0, song);
    if (_recentTracks.length > 10) {
      _recentTracks.removeLast();
    }

    try {
      appLogger.i('Loading track: ${song.title} (epoch: $currentEpoch)');
      final source = await _resolveAudioSource(song);

      // If a newer track load started while resolving source, discard this obsolete load!
      if (currentEpoch != _loadEpoch) {
        appLogger.d('Aborting obsolete track load for "${song.title}" (epoch $currentEpoch < $_loadEpoch)');
        return;
      }

      if (source == null) {
        appLogger.d("No playable source for track");
        throw Exception('No playable source found for track.');
      }

      await _player.setAudioSource(source);

      // Verify epoch again after setting audio source
      if (currentEpoch != _loadEpoch) {
        return;
      }

      // If EQ was enabled, apply it safely now that an audio session is active
      if (_eqEnabled && _equalizer != null) {
        try {
          await _equalizer!.setEnabled(true);
          await updateEqualizer(_currentEqBands);
        } catch (e) {
          appLogger.e('Error applying equalizer on track start: $e');
        }
      }

      if (autoPlay) {
        await _player.play();
      }
      notifyListeners();
    } catch (e) {
      if (currentEpoch == _loadEpoch) {
        appLogger.e('Error loading track: $e');
      }
    }
  }

  Future<void> _saveSessionForTrack({
    required SongModel track,
    required DateTime startTime,
    required int listenedMs,
    required int durationMs,
    required bool countedAsPlay,
  }) async {
    if (listenedMs < 15000) return;

    final session = ListeningSession(
      songId: track.id,
      songTitle: track.title,
      artist: track.artist,
      genre: track.genre,
      songDurationMs: durationMs,
      listenedDurationMs: listenedMs,
      startedAt: startTime,
      endedAt: DateTime.now(),
      countedAsPlay: countedAsPlay,
    );

    try {
      await DatabaseHelper.instance.insertListeningSession(session);
      appLogger.i('Saved listening session for ${track.title} (${listenedMs}ms)');
    } catch (e) {
      appLogger.e('Failed to save listening session: $e');
    }
  }

  Future<void> _finalizeSession() async {
    if (_currentTrack == null || _sessionStartTime == null || _accumulatedListenMs < 15000) return;

    final track = _currentTrack!;
    final startTime = _sessionStartTime!;
    final listenedMs = _accumulatedListenMs;
    final counted = _playCountRecorded;
    final dur = _duration.inMilliseconds > 0 ? _duration.inMilliseconds : (track.durationMs ?? 0);

    await _saveSessionForTrack(
      track: track,
      startTime: startTime,
      listenedMs: listenedMs,
      durationMs: dur,
      countedAsPlay: counted,
    );
  }

  Future<void> _recordPlayCount(SongModel song) async {
    try {
      await DatabaseHelper.instance.recordSongPlay(song.id);
      appLogger.i('DatabaseHelper: recorded play count and lastPlayedAt for "${song.title}"');
    } catch (e) {
      appLogger.e('Failed to record song play count in DB: $e');
    }
  }

  void togglePlayPause() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  Future<void> play() async {
    if (_currentTrack != null) {
      await _player.play();
    }
  }

  Future<void> pause() async {
    await _player.pause();
    await flushState();
  }

  void skipNext() {
    if (_playQueue.isEmpty) return;

    int nextIdx = _queueIndex + 1;
    
    if (_isShuffle) {
      nextIdx = Random().nextInt(_playQueue.length);
    } else if (nextIdx >= _playQueue.length) {
      if (_repeatMode == 1) {
        nextIdx = 0;
      } else {
        _player.stop();
        _isPlaying = false;
        notifyListeners();
        return;
      }
    }

    _queueIndex = nextIdx;
    _loadAndPlay(_playQueue[nextIdx], autoPlay: true);
  }

  void skipPrev() {
    if (_playQueue.isEmpty) return;

    if (_position.inSeconds > 3) {
      seek(Duration.zero);
      return;
    }

    int prevIdx = _queueIndex - 1;
    if (prevIdx < 0) {
      if (_repeatMode == 1) {
        prevIdx = _playQueue.length - 1;
      } else {
        seek(Duration.zero);
        return;
      }
    }

    _queueIndex = prevIdx;
    _loadAndPlay(_playQueue[prevIdx], autoPlay: true);
  }

  void seek(Duration position) {
    final clamped = position < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && position > _duration ? _duration : position);
    _lastPositionMs = clamped.inMilliseconds;
    _position = clamped;
    _player.seek(clamped).catchError((e) {
      appLogger.e('Error seeking: $e');
    });
    _debounceSaveState();
  }

  void setVolume(double volume) {
    _player.setVolume(volume);
    notifyListeners();
  }

  void updateTrackMetadata(String songId, String title, String artist, String? genre) {
    bool changed = false;
    if (_currentTrack != null && _currentTrack!.id == songId) {
      _currentTrack = _currentTrack!.copyWith(title: title, artist: artist, genre: genre);
      changed = true;
    }
    for (int i = 0; i < _playQueue.length; i++) {
      if (_playQueue[i].id == songId) {
        _playQueue[i] = _playQueue[i].copyWith(title: title, artist: artist, genre: genre);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    _repeatMode = (_repeatMode + 1) % 3;
    notifyListeners();
  }

  // --- Equalizer Logic ---
  
  Future<void> enableEqualizer(bool enable) async {
    _eqEnabled = enable;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _equalizer != null) {
      try {
        await _equalizer!.setEnabled(enable);
        if (enable) {
          await updateEqualizer(_currentEqBands);
        }
      } catch (e) {
        appLogger.e('Error toggling equalizer: $e');
      }
    }
    notifyListeners();
  }

  Future<void> updateEqualizer(List<double> uiBands) async {
    _currentEqBands = List.from(uiBands);
    notifyListeners();

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || _equalizer == null) {
      return;
    }

    final currentEpoch = ++_eqUpdateEpoch;
    
    // Trailing micro-debounce to absorb rapid tapping jitter
    await Future.delayed(const Duration(milliseconds: 30));
    if (currentEpoch != _eqUpdateEpoch) return; // Superceded by newer request

    if (_isUpdatingHwEq) return;
    _isUpdatingHwEq = true;

    try {
      final hwParams = await _equalizer!.parameters.timeout(
        const Duration(milliseconds: 300),
      );
      final hwBands = hwParams.bands;
      if (hwBands.isEmpty) return;

      final minDb = hwParams.minDecibels;
      final maxDb = hwParams.maxDecibels;
      const double uiMin = -12.0;
      const double uiMax = 12.0;

      double scaleValue(double uiValue) {
        double normalized = (uiValue.clamp(uiMin, uiMax) - uiMin) / (uiMax - uiMin);
        return minDb + (normalized * (maxDb - minDb));
      }

      final int uiCount = _currentEqBands.length;
      final int hwCount = hwBands.length;

      for (int i = 0; i < hwCount; i++) {
        // If a new update arrived while looping, abort early
        if (currentEpoch != _eqUpdateEpoch) break;
        final double uiPos = hwCount > 1 ? i * (uiCount - 1) / (hwCount - 1) : 0;
        final int lo = uiPos.floor().clamp(0, uiCount - 1);
        final int hi = (lo + 1).clamp(0, uiCount - 1);
        final double frac = uiPos - lo;
        final double interpolated = _currentEqBands[lo] + (_currentEqBands[hi] - _currentEqBands[lo]) * frac;
        await hwBands[i].setGain(scaleValue(interpolated));
      }
    } catch (e) {
      appLogger.e('updateEqualizer: hardware sync error: $e');
    } finally {
      _isUpdatingHwEq = false;
      // If a newer epoch arrived while we were processing, trigger final sync
      if (_eqUpdateEpoch != currentEpoch) {
        updateEqualizer(_currentEqBands);
      }
    }
  }

  /// Persists the full EQ state (enabled, active preset, band values) to
  /// SharedPreferences so it survives app restarts.
  /// Debounced with a 250ms trailing quiet buffer to prevent disk I/O bottlenecks.
  Future<void> persistEqState({
    required bool eqEnabled,
    required String activePresetId,
    required List<double> bands,
  }) async {
    _eqEnabled = eqEnabled;
    _activePresetId = activePresetId;
    _currentEqBands = List.from(bands);
    notifyListeners();

    _persistEqTimer?.cancel();
    _persistEqTimer = Timer(const Duration(milliseconds: 250), () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('eq_enabled', _eqEnabled);
        await prefs.setString('eq_active_preset_id', _activePresetId);
        await prefs.setString('eq_custom_bands', jsonEncode(_currentEqBands));
      } catch (e) {
        appLogger.e('Error persisting EQ state: $e');
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveStateDebounceTimer?.cancel();
    _persistEqTimer?.cancel();
    _finalizeSession();
    MusicCacheService.instance.setActivePlayback(trackId: null, filePath: null);
    _player.dispose();
    super.dispose();
  }
}
