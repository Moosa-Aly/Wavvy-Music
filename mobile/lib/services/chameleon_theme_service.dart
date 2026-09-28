import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart' hide SongModel;
import 'package:palette_generator/palette_generator.dart';
import '../models/song_model.dart';
import '../theme/app_colors.dart';
import 'audio_player_service.dart';
import '../utils/logger.dart';

class _ChameleonPalette {
  final Color accent;
  final Color light;
  final Color dark;
  final Uint8List? artBytes;

  _ChameleonPalette({
    required this.accent,
    required this.light,
    required this.dark,
    required this.artBytes,
  });
}

class ChameleonThemeService extends ChangeNotifier {
  final AudioPlayerService _audioPlayer;
  final OnAudioQuery _audioQuery = OnAudioQuery();
  
  // State
  Color _accentColor = AppColors.primaryContainer;
  Color _accentColorLight = AppColors.primary;
  Color _accentColorDark = AppColors.inversePrimary;
  bool _isExtracting = false;
  Uint8List? _currentArtwork;
  bool _hasCustomPalette = false;

  // Cache
  final Map<String, _ChameleonPalette> _colorCache = {};
  String? _lastTrackId;
  final Map<String, Uint8List> _artistArtworkCache = {};

  ChameleonThemeService(this._audioPlayer) {
    _audioPlayer.addListener(_onAudioUpdate);
    // Initialize if a track is already playing
    if (_audioPlayer.currentTrack != null) {
      _onTrackChanged(_audioPlayer.currentTrack);
    }
  }

  // Getters
  Color get accentColor => _accentColor;
  Color get accentColorLight => _accentColorLight;
  Color get accentColorDark => _accentColorDark;
  bool get isExtracting => _isExtracting;
  Uint8List? get currentArtwork => _currentArtwork;
  bool get hasCustomPalette => _hasCustomPalette;

  Uint8List? getArtistArtwork(String artistName) => _artistArtworkCache[artistName];

  void _onAudioUpdate() {
    final track = _audioPlayer.currentTrack;
    if (track?.id != _lastTrackId) {
      _onTrackChanged(track);
    }
  }

  Future<void> _onTrackChanged(SongModel? track) async {
    if (track == null) {
      _applyDefaultPalette();
      _lastTrackId = null;
      return;
    }
    
    _lastTrackId = track.id;

    // 1. Check cache
    if (_colorCache.containsKey(track.id)) {
      _applyPalette(_colorCache[track.id]!);
      return;
    }

    // 2. Extract artwork
    _isExtracting = true;
    notifyListeners();

    Uint8List? artBytes;
    final int? audioId = int.tryParse(track.id);
    if (audioId != null) {
      try {
        artBytes = await _audioQuery.queryArtwork(
          audioId,
          ArtworkType.AUDIO,
          size: 200,
          quality: 50,
        );
      } catch (e) {
        appLogger.d("Error extracting artwork for chameleon: $e");
      }
    }

    if (artBytes == null || artBytes.isEmpty) {
      _applyDefaultPalette();
      return;
    }

    // Cache artwork by artist name
    final artist = track.artist.trim();
    if (artist.isNotEmpty && artist != 'Unknown Artist' && !_artistArtworkCache.containsKey(artist)) {
      _artistArtworkCache[artist] = artBytes;
    }

    // 3. Generate palette
    try {
      final palette = await PaletteGenerator.fromImageProvider(
        MemoryImage(artBytes),
        maximumColorCount: 8,
      );

      // 4. Pick best color
      final Color extracted = palette.vibrantColor?.color
          ?? palette.dominantColor?.color
          ?? palette.mutedColor?.color
          ?? AppColors.primaryContainer;

      // 5. Ensure contrast using HSL
      final HSLColor hsl = HSLColor.fromColor(extracted);
      final Color corrected = hsl.withSaturation(
        hsl.saturation.clamp(0.4, 0.9)
      ).withLightness(
        hsl.lightness.clamp(0.45, 0.65)
      ).toColor();

      // 6. Create palette
      final chameleonPalette = _ChameleonPalette(
        accent: corrected,
        light: hsl.withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0)).toColor(),
        dark: hsl.withLightness((hsl.lightness - 0.2).clamp(0.0, 1.0)).toColor(),
        artBytes: artBytes,
      );

      // Cache limit to 20
      if (_colorCache.length >= 20) {
        final firstKey = _colorCache.keys.first;
        _colorCache.remove(firstKey);
      }
      _colorCache[track.id] = chameleonPalette;

      // 7. Apply if still current track
      if (_lastTrackId == track.id) {
        _applyPalette(chameleonPalette);
      }
    } catch (e) {
      appLogger.e("Error generating palette: $e");
      _applyDefaultPalette();
    }
  }

  void _applyPalette(_ChameleonPalette palette) {
    _accentColor = palette.accent;
    _accentColorLight = palette.light;
    _accentColorDark = palette.dark;
    _currentArtwork = palette.artBytes;
    _hasCustomPalette = true;
    _isExtracting = false;
    notifyListeners();
  }

  void _applyDefaultPalette() {
    _accentColor = AppColors.primaryContainer;
    _accentColorLight = AppColors.primary;
    _accentColorDark = AppColors.inversePrimary;
    _currentArtwork = null;
    _hasCustomPalette = false;
    _isExtracting = false;
    notifyListeners();
  }
  
  void resetToDefault() {
    _applyDefaultPalette();
  }

  @override
  void dispose() {
    _audioPlayer.removeListener(_onAudioUpdate);
    super.dispose();
  }
}
