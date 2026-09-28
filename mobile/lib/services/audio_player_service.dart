import '../utils/logger.dart';
import 'package:http/http.dart' as http;
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/song_model.dart';
import '../models/listening_session.dart';
import 'database_helper.dart';
import 'room_service.dart';
import 'auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AudioPlayerService extends ChangeNotifier {
  late final AudioPlayer _player;
  AndroidEqualizer? _equalizer;
  bool _eqEnabled = false;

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

  List<SongModel> _recentTracks = [];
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
  double get volume => _player.volume;

  RoomService? _roomService;
  AuthService? _authService;
  bool _isProcessingRemoteSync = false;

  AudioPlayerService() {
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
      final wasPlaying = _isPlaying;
      _isPlaying = state.playing;
      notifyListeners();

      if (wasPlaying != _isPlaying) {
        _syncListeningStatus();
      }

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

        // Check threshold for recording a play count (30s or 50% of song, whichever is smaller)
        if (!_playCountRecorded && _currentTrack != null) {
          final thresholdMs = min(30000, (_duration.inMilliseconds * 0.5).round());
          if (_accumulatedListenMs >= thresholdMs) {
            _recordPlayCount(_currentTrack!);
            _playCountRecorded = true;
          }
        }
      } else {
        _lastPositionMs = pos.inMilliseconds;
      }

      _position = pos;
      notifyListeners();
      // Periodically save state (e.g. every 10 seconds) to avoid data loss if killed
      if (pos.inSeconds > 0 && pos.inSeconds % 10 == 0) {
        _saveState();
      }
      // Periodically sync host state (every 5 seconds)
      if (pos.inSeconds > 0 && pos.inSeconds % 5 == 0) {
        _notifyHostState();
      }
    });

    _player.durationStream.listen((dur) {
      if (dur != null) {
        _duration = dur;
        notifyListeners();
      }
    });
  }

  void attachRoomService(RoomService room) {
    if (_roomService != room) {
      _roomService?.removeListener(_onRoomStateChanged);
      _roomService = room;
      _roomService!.addListener(_onRoomStateChanged);
    }
  }

  void attachAuthService(AuthService auth) {
    _authService = auth;
  }

  Future<void> _onRoomStateChanged() async {
    final room = _roomService;
    if (room == null || room.roomCode == null || room.isHosting) return;
    
    final state = room.roomState;
    if (state == null) return;

    if (_isProcessingRemoteSync) return;
    _isProcessingRemoteSync = true;

    try {
      final remotePlaying = state['is_playing'] as bool? ?? false;
      final remoteTrackIndex = state['current_track_index'] as int? ?? 0;
      final remoteProgressMs = state['progress_ms'] as int? ?? 0;
      final queueData = state['queue'] as List<dynamic>? ?? [];

      if (queueData.isEmpty) return;

      // Ensure queue is loaded
      if (_playQueue.length != queueData.length || _queueIndex != remoteTrackIndex) {
        _playQueue = queueData.map((s) => SongModel(
          id: s['id'],
          title: s['title'],
          artist: s['artist'],
          source: SongSource.googleDrive, // Assume network streamable
          playableUrl: s['playableUrl'] ?? (s['driveFileId'] != null ? 'https://drive.google.com/uc?export=download&id=${s['driveFileId']}' : null),
          driveFileId: s['driveFileId'],
          durationMs: s['durationMs'] ?? 0,
        )).toList();
        
        _queueIndex = remoteTrackIndex;
        if (_queueIndex >= 0 && _queueIndex < _playQueue.length) {
          await _loadAndPlay(_playQueue[_queueIndex], autoPlay: remotePlaying);
        }
      }

      // Sync Play/Pause
      if (remotePlaying && !_isPlaying) {
        await _player.play();
      } else if (!remotePlaying && _isPlaying) {
        await _player.pause();
      }

      // Sync Position (if off by more than 1.5 seconds)
      if (remotePlaying) {
        final diff = (_position.inMilliseconds - remoteProgressMs).abs();
        if (diff > 1500) {
          await _player.seek(Duration(milliseconds: remoteProgressMs));
        }
      }

    } catch (e) {
      appLogger.e('Sync error: $e');
    } finally {
      _isProcessingRemoteSync = false;
    }
  }

  void _onTrackEnded() {
    if (_repeatMode == 2) {
      seek(Duration.zero);
      _player.play();
    } else {
      skipNext();
    }
  }

  void _notifyHostState() {
    if (_roomService?.isHosting == true && _roomService?.roomCode != null) {
      _roomService!.updatePlaybackState(_queueIndex, _isPlaying, _position.inMilliseconds);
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
    } else if (song.source == SongSource.googleDrive && !song.isDownloaded) {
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
    await _finalizeSession();
    
    _currentTrack = song;
    _position = Duration.zero;
    _sessionStartTime = DateTime.now();
    _accumulatedListenMs = 0;
    _playCountRecorded = false;
    _lastPositionMs = 0;

    notifyListeners();
    _saveState();

    // Add to recents
    _recentTracks.removeWhere((t) => t.id == song.id);
    _recentTracks.insert(0, song);
    if (_recentTracks.length > 10) {
      _recentTracks.removeLast();
    }

    try {
      appLogger.i('Loading track: ${song.title} with quality: $_audioQuality');
      // Here, future logic will apply a bitrate cap based on _audioQuality if using a transcoding backend
      // e.g., if (_audioQuality == 'Low (96kbps)') { url = '$url?bitrate=96' }
      
      final source = await _resolveAudioSource(song);
      if (source == null) {
        appLogger.d("No playable source for track");
        throw Exception('No playable source found for track.');
      }
      
      await _player.setAudioSource(source);
      _currentTrack = song;
      _saveState();
      
      if (autoPlay) {
        await _player.play();
        _syncListeningStatus();
        _notifyHostState();
      }
      notifyListeners();
    } catch (e) {
      appLogger.e('Error loading track: $e');
    }
  }

  Future<void> _syncListeningStatus() async {
    final auth = _authService;
    if (auth == null || auth.firebaseUser == null) return;
    
    final uid = auth.firebaseUser!.uid;
    final profile = auth.userProfileModel;
    if (profile == null || !profile.listeningActivity) return;

    try {
      await Supabase.instance.client.from('profiles').upsert({
        'id': uid,
        'is_listening': _isPlaying,
        'current_track': _currentTrack?.title,
        'current_artist': _currentTrack?.artist,
        'last_updated': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      appLogger.w('Failed to sync listening status: $e');
    }
  }

  Future<void> _finalizeSession() async {
    if (_currentTrack == null || _sessionStartTime == null || _accumulatedListenMs < 2000) return;

    final session = ListeningSession(
      songId: _currentTrack!.id,
      songTitle: _currentTrack!.title,
      artist: _currentTrack!.artist,
      genre: _currentTrack!.genre,
      songDurationMs: _duration.inMilliseconds > 0 ? _duration.inMilliseconds : (_currentTrack!.durationMs ?? 0),
      listenedDurationMs: _accumulatedListenMs,
      startedAt: _sessionStartTime!,
      endedAt: DateTime.now(),
      countedAsPlay: _playCountRecorded,
    );

    try {
      await DatabaseHelper.instance.insertListeningSession(session);
      appLogger.i('Saved listening session for ${_currentTrack!.title} (${_accumulatedListenMs}ms)');
    } catch (e) {
      appLogger.e('Failed to save listening session: $e');
    }
  }

  Future<void> _recordPlayCount(SongModel song) async {
    final auth = _authService;
    if (auth == null || auth.firebaseUser == null) return;

    final profile = auth.userProfileModel;
    if (profile == null || !profile.listeningActivity) return;

    try {
      final client = Supabase.instance.client;
      final response = await client
          .from('play_counts')
          .select()
          .eq('user_uid', auth.firebaseUser!.uid)
          .eq('song_title', song.title)
          .maybeSingle();

      int currentCount = 0;
      if (response != null) {
        currentCount = response['count'] as int? ?? 0;
      }

      await client.from('play_counts').upsert({
        if (response != null && response['id'] != null) 'id': response['id'],
        'user_uid': auth.firebaseUser!.uid,
        'song_title': song.title,
        'artist': song.artist,
        'count': currentCount + 1,
      });
    } catch (e) {
      appLogger.w('Failed to record play count: $e');
    }
  }

  void togglePlayPause() {
    // Guests cannot control playback
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;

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
    _saveState();
    Future.delayed(const Duration(milliseconds: 100), _notifyHostState);
  }

  void skipNext() {
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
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
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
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
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
    
    _lastPositionMs = position.inMilliseconds;
    _player.seek(position);
    _saveState();
    Future.delayed(const Duration(milliseconds: 100), _notifyHostState);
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
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void cycleRepeat() {
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
    _repeatMode = (_repeatMode + 1) % 3;
    notifyListeners();
  }

  // --- Equalizer Logic ---
  
  Future<void> enableEqualizer(bool enable) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _equalizer != null) {
      _eqEnabled = enable;
      await _equalizer!.setEnabled(enable);
      notifyListeners();
    }
  }

  Future<void> updateEqualizer(List<double> uiBands) async {
    // uiBands is a 10-element list representing dB from -12 to +12
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _equalizer != null) {
      final hwParams = await _equalizer!.parameters;
      final hwBands = hwParams.bands;
      if (hwBands.isEmpty) return;

      final minDb = hwParams.minDecibels;
      final maxDb = hwParams.maxDecibels;
      // UI allows -12 to +12
      const double uiMin = -12.0;
      const double uiMax = 12.0;

      double scaleValue(double uiValue) {
        // Normalize UI value (-12 to 12) to 0.0 - 1.0
        double normalized = (uiValue - uiMin) / (uiMax - uiMin);
        // Map to hardware range
        return minDb + (normalized * (maxDb - minDb));
      }

      // Map UI bands to Hardware bands
      double ratio = uiBands.length / hwBands.length;
      for (int i = 0; i < hwBands.length; i++) {
        int uiIndex = (i * ratio).floor().clamp(0, uiBands.length - 1);
        await hwBands[i].setGain(scaleValue(uiBands[uiIndex]));
      }
    }
  }

  @override
  void dispose() {
    _finalizeSession();
    _player.dispose();
    super.dispose();
  }
}
