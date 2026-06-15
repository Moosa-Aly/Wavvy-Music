import '../utils/logger.dart';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/song_model.dart';
import 'room_service.dart';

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

  List<SongModel> _recentTracks = [];

  SongModel? get currentTrack => _currentTrack;
  List<SongModel> get playQueue => _playQueue;
  int get queueIndex => _queueIndex;
  
  bool get isPlaying => _isPlaying;
  bool get isShuffle => _isShuffle;
  int get repeatMode => _repeatMode;
  
  Duration get position => _position;
  Duration get duration => _duration;
  
  List<SongModel> get recentTracks => _recentTracks;
  bool get eqEnabled => _eqEnabled;
  double get volume => _player.volume;

  RoomService? _roomService;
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
      _position = pos;
      notifyListeners();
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

  Future<void> _onRoomStateChanged() async {
    final room = _roomService;
    if (room == null || room.roomCode == null || room.isHosting) return;
    
    final state = room.roomState;
    if (state == null) return;

    if (_isProcessingRemoteSync) return;
    _isProcessingRemoteSync = true;

    try {
      final remotePlaying = state['isPlaying'] as bool? ?? false;
      final remoteTrackIndex = state['currentTrackIndex'] as int? ?? 0;
      final remoteProgressMs = state['progressMs'] as int? ?? 0;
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

  Future<void> playTrack(SongModel song, List<SongModel> contextQueue, int index) async {
    _playQueue = contextQueue;
    _queueIndex = index;
    
    await _loadAndPlay(song);
  }

  Future<void> _loadAndPlay(SongModel song, {bool autoPlay = true}) async {
    _currentTrack = song;
    notifyListeners();

    // Add to recents
    _recentTracks.removeWhere((t) => t.id == song.id);
    _recentTracks.insert(0, song);
    if (_recentTracks.length > 10) {
      _recentTracks.removeLast();
    }

    try {
      if (kIsWeb && song.playableUrl != null) {
        await _player.setUrl(song.playableUrl!);
      } else if (song.filePath != null) {
        await _player.setFilePath(song.filePath!);
      } else if (song.playableUrl != null) {
        await _player.setUrl(song.playableUrl!);
      } else {
        appLogger.d("No playable source for track");
        return;
      }
      
      if (autoPlay) {
        _player.play();
        _notifyHostState();
      }
    } catch (e) {
      appLogger.d("Playback error: $e");
    }
  }

  void togglePlayPause() {
    // Guests cannot control playback
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;

    if (_player.playing) {
      _player.pause();
    } else {
      if (_currentTrack != null) {
        _player.play();
      }
    }
    Future.delayed(const Duration(milliseconds: 100), _notifyHostState);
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
    // Guests cannot seek
    if (_roomService?.roomCode != null && _roomService?.isHosting == false) return;
    
    _player.seek(position);
    Future.delayed(const Duration(milliseconds: 100), _notifyHostState);
  }

  void setVolume(double volume) {
    _player.setVolume(volume);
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
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _equalizer != null) {
      _eqEnabled = enable;
      await _equalizer!.setEnabled(enable);
      notifyListeners();
    }
  }

  Future<void> updateEqualizer(List<double> uiBands) async {
    // uiBands is a 5-element list representing Bass, Low-Mid, Mid, High-Mid, Treble
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _equalizer != null) {
      final hwParams = await _equalizer!.parameters;
      final hwBands = hwParams.bands;
      if (hwBands.isEmpty) return;

      if (hwBands.length == 5) {
        // Direct 1:1 mapping
        for (int i = 0; i < 5; i++) {
          await hwBands[i].setGain(uiBands[i]);
        }
      } else if (hwBands.length == 10) {
        // Map 5 UI bands to 10 hardware bands
        await hwBands[0].setGain(uiBands[0]);
        await hwBands[1].setGain(uiBands[0]);
        await hwBands[2].setGain(uiBands[1]);
        await hwBands[3].setGain(uiBands[1]);
        await hwBands[4].setGain(uiBands[2]);
        await hwBands[5].setGain(uiBands[2]);
        await hwBands[6].setGain(uiBands[3]);
        await hwBands[7].setGain(uiBands[3]);
        await hwBands[8].setGain(uiBands[4]);
        await hwBands[9].setGain(uiBands[4]);
      } else {
        // Generic mapping
        double ratio = uiBands.length / hwBands.length;
        for (int i = 0; i < hwBands.length; i++) {
          int uiIndex = (i * ratio).floor().clamp(0, 4);
          await hwBands[i].setGain(uiBands[uiIndex]);
        }
      }
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
