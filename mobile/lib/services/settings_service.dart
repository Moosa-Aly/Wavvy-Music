import '../utils/logger.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'volume_handler_stub.dart' if (dart.library.io) 'volume_handler_io.dart';

class SettingsService extends ChangeNotifier {
  // Playback State
  String _audioQuality = 'Original source';
  double _defaultVolume = 100;
  double _crossfadeTransition = 5;
  bool _crossfade = true;
  bool _gaplessPlayback = true;
  bool _volumeNormalization = true;
  bool _monoAudio = false;

  // Cloud Sync State
  bool _autoUpload = false;
  String _syncFrequency = 'Manual only';

  // Together State
  String _togetherPrivacy = 'Anyone with code';
  bool _showPlayingOnProfile = true;
  bool _allowQueueControl = true;

  // App State
  bool _reduceMotion = false;
  bool _hapticsEnabled = true;
  bool _appNotifications = false;

  // Privacy State
  bool _publicListening = true;
  bool _recentlyPlayed = true;
  bool _shareStats = true;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // Getters
  String get audioQuality => _audioQuality;
  double get defaultVolume => _defaultVolume;
  double get crossfadeTransition => _crossfadeTransition;
  bool get crossfade => _crossfade;
  bool get gaplessPlayback => _gaplessPlayback;
  bool get volumeNormalization => _volumeNormalization;
  bool get monoAudio => _monoAudio;

  bool get autoUpload => _autoUpload;
  String get syncFrequency => _syncFrequency;

  String get togetherPrivacy => _togetherPrivacy;
  bool get showPlayingOnProfile => _showPlayingOnProfile;
  bool get allowQueueControl => _allowQueueControl;

  bool get reduceMotion => _reduceMotion;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get appNotifications => _appNotifications;

  bool get publicListening => _publicListening;
  bool get recentlyPlayed => _recentlyPlayed;
  bool get shareStats => _shareStats;

  SettingsService() {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    
    _audioQuality = prefs.getString('set_audioQuality') ?? 'Original source';
    _defaultVolume = prefs.getDouble('set_defaultVolume') ?? 100;
    _crossfadeTransition = prefs.getDouble('set_crossfadeTransition') ?? 5;
    _crossfade = prefs.getBool('set_crossfade') ?? true;
    _gaplessPlayback = prefs.getBool('set_gaplessPlayback') ?? true;
    _volumeNormalization = prefs.getBool('set_volumeNormalization') ?? true;
    _monoAudio = prefs.getBool('set_monoAudio') ?? false;

    _autoUpload = prefs.getBool('set_autoUpload') ?? false;
    _syncFrequency = prefs.getString('set_syncFrequency') ?? 'Manual only';

    _togetherPrivacy = prefs.getString('set_togetherPrivacy') ?? 'Anyone with code';
    _showPlayingOnProfile = prefs.getBool('set_showPlayingOnProfile') ?? true;
    _allowQueueControl = prefs.getBool('set_allowQueueControl') ?? true;

    _reduceMotion = prefs.getBool('set_reduceMotion') ?? false;
    _hapticsEnabled = prefs.getBool('set_hapticsEnabled') ?? true;
    _appNotifications = prefs.getBool('set_appNotifications') ?? false;

    _publicListening = prefs.getBool('set_publicListening') ?? true;
    _recentlyPlayed = prefs.getBool('set_recentlyPlayed') ?? true;
    _shareStats = prefs.getBool('set_shareStats') ?? true;

    // Apply display mode based on reduce motion setting
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        if (_reduceMotion) {
          final modes = await FlutterDisplayMode.supported;
          DisplayMode? lowMode;
          for (var m in modes) {
            if (m.refreshRate >= 59.0 && m.refreshRate <= 61.0) {
              lowMode = m;
              break;
            }
          }
          if (lowMode != null) {
            await FlutterDisplayMode.setPreferredMode(lowMode);
          }
        } else {
          await FlutterDisplayMode.setHighRefreshRate();
        }
      } catch (e) {
        appLogger.e('Failed to set refresh rate: $e');
      }
    }

    // Sync volume with device if not web
    if (!kIsWeb) {
      double currentVolume = await VolumeHandler.getVolume();
      _defaultVolume = currentVolume * 100;
      
      VolumeHandler.init((volume) {
        _defaultVolume = volume * 100;
        prefs.setDouble('set_defaultVolume', _defaultVolume);
        notifyListeners();
      });
    }

    _initialized = true;
    notifyListeners();
  }

  // Setters
  Future<void> setAudioQuality(String value) async {
    if (_audioQuality == value) return;
    _audioQuality = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('set_audioQuality', value);
    notifyListeners();
  }

  Future<void> setDefaultVolume(double value) async {
    if (_defaultVolume == value) return;
    _defaultVolume = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('set_defaultVolume', value);
    if (!kIsWeb) {
      await VolumeHandler.setVolume(value / 100);
    }
    notifyListeners();
  }

  Future<void> setCrossfadeTransition(double value) async {
    if (_crossfadeTransition == value) return;
    _crossfadeTransition = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('set_crossfadeTransition', value);
    notifyListeners();
  }

  Future<void> setCrossfade(bool value) async {
    if (_crossfade == value) return;
    _crossfade = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_crossfade', value);
    notifyListeners();
  }

  Future<void> setGaplessPlayback(bool value) async {
    if (_gaplessPlayback == value) return;
    _gaplessPlayback = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_gaplessPlayback', value);
    notifyListeners();
  }

  Future<void> setVolumeNormalization(bool value) async {
    if (_volumeNormalization == value) return;
    _volumeNormalization = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_volumeNormalization', value);
    notifyListeners();
  }

  Future<void> setMonoAudio(bool value) async {
    if (_monoAudio == value) return;
    _monoAudio = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_monoAudio', value);
    notifyListeners();
  }

  Future<void> setAutoUpload(bool value) async {
    if (_autoUpload == value) return;
    _autoUpload = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_autoUpload', value);
    notifyListeners();
  }

  Future<void> setSyncFrequency(String value) async {
    if (_syncFrequency == value) return;
    _syncFrequency = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('set_syncFrequency', value);
    notifyListeners();
  }

  Future<void> setTogetherPrivacy(String value) async {
    if (_togetherPrivacy == value) return;
    _togetherPrivacy = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('set_togetherPrivacy', value);
    notifyListeners();
  }

  Future<void> setShowPlayingOnProfile(bool value) async {
    if (_showPlayingOnProfile == value) return;
    _showPlayingOnProfile = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_showPlayingOnProfile', value);
    notifyListeners();
  }

  Future<void> setAllowQueueControl(bool value) async {
    if (_allowQueueControl == value) return;
    _allowQueueControl = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_allowQueueControl', value);
    notifyListeners();
  }

  Future<void> setReduceMotion(bool value) async {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_reduceMotion', value);
    
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        if (_reduceMotion) {
          final modes = await FlutterDisplayMode.supported;
          DisplayMode? lowMode;
          for (var m in modes) {
            if (m.refreshRate >= 59.0 && m.refreshRate <= 61.0) {
              lowMode = m;
              break;
            }
          }
          if (lowMode != null) {
            await FlutterDisplayMode.setPreferredMode(lowMode);
          }
        } else {
          await FlutterDisplayMode.setHighRefreshRate();
        }
      } catch (e) {
        appLogger.e('Failed to set refresh rate: $e');
      }
    }
    
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    if (_hapticsEnabled == value) return;
    _hapticsEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_hapticsEnabled', value);
  }

  Future<void> setAppNotifications(bool value) async {
    if (_appNotifications == value) return;
    _appNotifications = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_appNotifications', value);
    notifyListeners();
  }

  Future<void> setPublicListening(bool value) async {
    if (_publicListening == value) return;
    _publicListening = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_publicListening', value);
    notifyListeners();
  }

  Future<void> setRecentlyPlayed(bool value) async {
    if (_recentlyPlayed == value) return;
    _recentlyPlayed = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_recentlyPlayed', value);
    notifyListeners();
  }

  Future<void> setShareStats(bool value) async {
    if (_shareStats == value) return;
    _shareStats = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('set_shareStats', value);
    notifyListeners();
  }
}
