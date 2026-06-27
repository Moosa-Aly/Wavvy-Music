import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'audio_player_service.dart';

class SleepTimerService extends ChangeNotifier {
  final AudioPlayerService _audioPlayer;
  
  Timer? _timer;
  Duration _totalDuration = Duration.zero;
  int _remainingSeconds = 0;
  bool _isActive = false;
  bool _isFadingOut = false;
  double _fadeProgress = 0.0;
  double _originalVolume = 1.0;

  SleepTimerService(this._audioPlayer);

  bool get isActive => _isActive;
  bool get isFadingOut => _isFadingOut;
  int get remainingSeconds => _remainingSeconds;
  Duration get totalDuration => _totalDuration;
  double get progress => _totalDuration.inSeconds > 0 ? 1.0 - (_remainingSeconds / _totalDuration.inSeconds) : 0.0;
  double get fadeProgress => _fadeProgress;

  String get remainingFormatted {
    if (_remainingSeconds <= 0) return "00:00";
    final m = _remainingSeconds ~/ 60;
    final s = _remainingSeconds % 60;
    if (m >= 60) {
      final h = m ~/ 60;
      final remainingM = m % 60;
      return '${h.toString().padLeft(2, '0')}:${remainingM.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void startTimer(Duration duration) {
    _cancelInternal();
    
    _totalDuration = duration;
    _remainingSeconds = duration.inSeconds;
    _originalVolume = _audioPlayer.volume;
    _isActive = true;
    _isFadingOut = false;
    _fadeProgress = 0.0;
    
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  void addTime(Duration extra) {
    if (!_isActive) {
      startTimer(extra);
      return;
    }
    
    // If we are already fading out, abort the fade and restore original volume before adding time
    if (_isFadingOut) {
      _isFadingOut = false;
      _fadeProgress = 0.0;
      _audioPlayer.setVolume(_originalVolume);
    }

    _remainingSeconds += extra.inSeconds;
    _totalDuration = Duration(seconds: _totalDuration.inSeconds + extra.inSeconds);
    notifyListeners();
  }

  void cancelTimer() {
    _cancelInternal();
    notifyListeners();
  }

  void _cancelInternal() {
    _timer?.cancel();
    _timer = null;
    if (_isActive) {
      // Restore volume if we were fading out
      if (_isFadingOut) {
        _audioPlayer.setVolume(_originalVolume);
      }
    }
    _isActive = false;
    _isFadingOut = false;
    _fadeProgress = 0.0;
    _remainingSeconds = 0;
    _totalDuration = Duration.zero;
  }

  void _tick() {
    _remainingSeconds--;

    if (_remainingSeconds <= 0) {
      // Time's up — pause playback, restore volume, cancel timer
      _audioPlayer.pause();
      _audioPlayer.setVolume(_originalVolume);
      _cancelInternal();
      notifyListeners();
      return;
    }

    // Fade-out zone: last 60 seconds (or full duration if < 60s)
    final fadeDuration = min(60, _totalDuration.inSeconds);
    if (_remainingSeconds <= fadeDuration) {
      _isFadingOut = true;
      // Linear interpolation: full volume → 0
      _fadeProgress = 1.0 - (_remainingSeconds / fadeDuration);
      final newVolume = _originalVolume * (1.0 - _fadeProgress);
      _audioPlayer.setVolume(newVolume);
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _cancelInternal();
    super.dispose();
  }
}
