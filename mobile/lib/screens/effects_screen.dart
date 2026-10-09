import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../services/audio_player_service.dart';
import '../services/database_helper.dart';

class EffectsScreen extends StatefulWidget {
  const EffectsScreen({super.key});

  @override
  State<EffectsScreen> createState() => _EffectsScreenState();
}

class _EffectsScreenState extends State<EffectsScreen> {
  // Wavvy signature electric brand orange (0xFFFF5F1F)
  static const Color _brandOrange = AppColors.primaryContainer;

  // Current values — always 10 bands internally
  List<double> _eqValues = List.filled(10, 0.0);
  String _activePreset = 'Reference';
  bool _eqEnabled = false;
  bool _is10BandMode = false; // false = 5-band (default), true = 10-band (pro)
  int _eqResetEpoch = 0;
  List<Map<String, dynamic>> _customPresets = []; // user-saved presets from SQLite

  // Frequency labels per mode
  static const List<String> _frequencies10Band = ['32', '64', '125', '250', '500', '1K', '2K', '4K', '8K', '16K'];
  static const List<String> _frequencies5Band = ['60', '230', '910', '3.6K', '14K'];

  // 5-band ↔ 10-band mapping: each 5-band slider controls a pair of adjacent 10-band entries
  static const List<List<int>> _bandMap5to10 = [
    [0, 1],  // 60Hz  → 32Hz, 64Hz
    [2, 3],  // 230Hz → 125Hz, 250Hz
    [4, 5],  // 910Hz → 500Hz, 1kHz
    [6, 7],  // 3.6kHz → 2kHz, 4kHz
    [8, 9],  // 14kHz → 8kHz, 16kHz
  ];

  // 10-band EQ curves — acoustically calibrated against standard ISO frequency
  // response targets.  Bands: 32Hz · 64Hz · 125Hz · 250Hz · 500Hz · 1kHz · 2kHz · 4kHz · 8kHz · 16kHz
  final Map<String, List<double>> _presets = {
    'Reference':  [ 0,  0,  0,  0,  0,  0,  0,  0,  0,  0],
    'Classic':    [ 3,  2,  1,  1,  0,  0,  0,  2,  2,  3],
    'Deep':       [ 8,  6,  3,  0, -1, -1,  0,  0,  1,  1],
    'Vocal':      [-3, -1,  0,  1,  2,  3,  6,  6,  2,  3],
    'Acoustic':   [ 0,  0,  0,  2,  0,  0,  1,  3,  4,  4],
    'Electronic': [ 6,  6,  2, -1, -2, -2,  1,  5,  5,  3],
    'Night':      [ 1,  1,  2,  1,  0,  0, -1, -2, -4, -4],
    'Lofi':       [ 4,  4,  3,  2,  0, -1, -3, -3, -6,-10],
    'Concert':    [ 2,  2,  3,  4,  3,  2,  3,  5,  3,  2],
    'Cinema':     [ 8,  6,  3,  0, -1, -2,  1,  4,  6,  6],
  };

  final Map<String, Map<String, dynamic>> _presetMeta = {
    'Reference':  {'icon': Icons.straighten,          'desc': 'Zero coloration for pure studio sound'},
    'Classic':    {'asset': 'assets/images/logo.png', 'desc': 'Signature acoustic profile with airy highs'},
    'Deep':       {'icon': Icons.waves,               'desc': 'Sub heavy power with controlled rumble'},
    'Vocal':      {'icon': Icons.mic,                 'desc': 'Intimate presence and crystalline clarity'},
    'Acoustic':   {'icon': Icons.piano,               'desc': 'Natural resonance for unplugged warmth'},
    'Electronic': {'icon': Icons.electric_bolt,       'desc': 'Punchy bass and aggressive high energy'},
    'Night':      {'icon': Icons.dark_mode,           'desc': 'Gentle warmth crafted for late hours'},
    'Lofi':       {'icon': Icons.blur_on,             'desc': 'Vintage tape warmth with relaxed highs'},
    'Concert':    {'icon': Icons.stadium,             'desc': 'Expansive front row spatial dimension'},
    'Cinema':     {'icon': Icons.movie,               'desc': 'Wide soundstage for immersive scores'},
  };

  Animation<double>? _routeAnimation;
  AnimationStatusListener? _animationStatusListener;
  bool _transitionInitialized = false;

  @override
  void initState() {
    super.initState();

    // Fast synchronous read of in-memory audio state so initial frame renders
    // the active preset and EQ curve immediately with zero visual flicker during transition.
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    _eqEnabled = audioService.eqEnabled;
    String loadedPreset = audioService.activePresetId;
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
    if (legacyPresetMap.containsKey(loadedPreset)) {
      loadedPreset = legacyPresetMap[loadedPreset]!;
    }
    _activePreset = loadedPreset;
    // Restore band values: use built-in curve if a built-in preset,
    // otherwise use the persisted custom band values.
    if (_presets.containsKey(_activePreset)) {
      _eqValues = List.from(_presets[_activePreset]!);
    } else {
      final persisted = audioService.currentEqBands;
      if (persisted.length == 10) {
        _eqValues = List.from(persisted);
      } else {
        _eqValues = List.filled(10, 0.0);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_transitionInitialized) {
      _transitionInitialized = true;
      final routeAnimation = ModalRoute.of(context)?.animation;
      if (routeAnimation != null) {
        if (routeAnimation.isCompleted) {
          _onRouteTransitionComplete();
        } else {
          _routeAnimation = routeAnimation;
          _animationStatusListener = (status) {
            if (status == AnimationStatus.completed) {
              if (_routeAnimation != null && _animationStatusListener != null) {
                _routeAnimation!.removeStatusListener(_animationStatusListener!);
                _animationStatusListener = null;
              }
              _onRouteTransitionComplete();
            }
          };
          routeAnimation.addStatusListener(_animationStatusListener!);
        }
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _onRouteTransitionComplete();
        });
      }
    }
  }

  void _onRouteTransitionComplete() {
    if (!mounted) return;
    // Hardware audio method-channel sync and SQLite custom presets I/O
    // execute only after the 350-400ms transition completes smoothly at 60/120fps.
    _applyEq();
    _loadCustomPresets().then((_) {
      if (mounted && !_presets.containsKey(_activePreset)) {
        final exists = _customPresets.any((p) => p['name'] == _activePreset);
        if (!exists && _activePreset != 'Custom') {
          // Fall back gracefully to Reference if the custom preset was deleted
          _applyPreset('Reference');
        }
      }
    });
  }

  @override
  void dispose() {
    if (_routeAnimation != null && _animationStatusListener != null) {
      _routeAnimation!.removeStatusListener(_animationStatusListener!);
      _animationStatusListener = null;
    }
    super.dispose();
  }

  Future<void> _loadCustomPresets() async {
    final presets = await DatabaseHelper.instance.getCustomEqPresets();
    if (mounted) {
      setState(() => _customPresets = presets);
    }
  }

  void _applyEq() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.updateEqualizer(_eqValues);
    audioService.persistEqState(
      eqEnabled: _eqEnabled,
      activePresetId: _activePreset,
      bands: _eqValues,
    );
  }

  void _resetEq() {
    setState(() {
      _eqResetEpoch++;
      _activePreset = 'Reference';
      _eqValues = List.filled(10, 0.0);
    });
    _applyEq();
  }

  /// Returns averaged 5-band display values from the internal 10-band state.
  List<double> _get5BandValues() {
    return _bandMap5to10.map((pair) =>
      (_eqValues[pair[0]] + _eqValues[pair[1]]) / 2.0
    ).toList();
  }

  void _onSliderChanged(int index, double value) {
    if (_is10BandMode) {
      _eqValues[index] = value;
    } else {
      // 5-band mode: set both adjacent 10-band values
      final pair = _bandMap5to10[index];
      _eqValues[pair[0]] = value;
      _eqValues[pair[1]] = value;
    }
    // Only switch active preset label to Custom once, avoiding repeated parent rebuilds during drag
    if (_activePreset != 'Custom') {
      setState(() => _activePreset = 'Custom');
    }
    // Real-time hardware DSP update (fast in-memory/method-channel sync without disk I/O)
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.updateEqualizer(_eqValues);
  }

  void _onSliderChangeEnd(int index, double value) {
    // Persist finalized EQ curve to SharedPreferences only when user finishes drag gesture
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.persistEqState(
      eqEnabled: _eqEnabled,
      activePresetId: _activePreset,
      bands: _eqValues,
    );
  }

  void _applyPreset(String name) {
    if (!_eqEnabled) {
      _eqEnabled = true;
      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
      audioService.enableEqualizer(true);
    }
    if (_presets.containsKey(name)) {
      setState(() {
        _eqResetEpoch++;
        _eqEnabled = true;
        _activePreset = name;
        _eqValues = List.from(_presets[name]!);
      });
      _applyEq();
    } else {
      // Check custom presets from SQLite
      final matches = _customPresets.where((p) => p['name'] == name);
      if (matches.isNotEmpty) {
        try {
          final bandsRaw = jsonDecode(matches.first['bands'] as String);
          if (bandsRaw is List) {
            final bands = bandsRaw.map((e) => (e as num).toDouble()).toList();
            List<double> finalBands;
            if (bands.length == 10) {
              finalBands = bands;
            } else if (bands.length == 5) {
              // Expand legacy 5 bands to 10 bands
              finalBands = List<double>.filled(10, 0.0);
              for (int i = 0; i < 5; i++) {
                finalBands[_bandMap5to10[i][0]] = bands[i];
                finalBands[_bandMap5to10[i][1]] = bands[i];
              }
            } else {
              finalBands = List<double>.filled(10, 0.0);
            }
            setState(() {
              _eqResetEpoch++;
              _eqEnabled = true;
              _activePreset = name;
              _eqValues = finalBands;
            });
            _applyEq();
          }
        } catch (_) {
          _applyPreset('Reference');
        }
      }
    }
  }

  void _toggleEq(bool value) {
    setState(() => _eqEnabled = value);
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.enableEqualizer(value);
    audioService.persistEqState(
      eqEnabled: value,
      activePresetId: _activePreset,
      bands: _eqValues,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        accentOverride: AppColors.primaryContainer,
        glowAlignment: Alignment.topRight,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      _buildHeader(),
                      const SizedBox(height: 20),
                      _buildLiveSignature(),
                      const SizedBox(height: 20),
                      _buildPresetsGrid(),
                      const SizedBox(height: 20),
                      RepaintBoundary(
                        child: _buildEqSection(),
                      ),
                      const SizedBox(height: 36), // Bottom safe area
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: AppColors.onBackground),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sound Architecture',
          style: AppTypography.headlineLgMobile,
        ),
        const SizedBox(height: 4),
        Text(
          'Precision acoustic tuning and spatial profiles.',
          style: AppTypography.bodySm.copyWith(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveSignature() {
    return Selector<AudioPlayerService, bool>(
      selector: (context, audio) => audio.isPlaying,
      builder: (context, isPlaying, child) {
        return Container(
          width: double.infinity,
          height: 165,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _brandOrange.withValues(alpha: 0.18),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: _brandOrange.withValues(alpha: 0.08),
                blurRadius: 24,
                spreadRadius: -2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _brandOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'LIVE SIGNATURE',
                      style: AppTypography.labelSm.copyWith(
                        color: _brandOrange,
                        letterSpacing: 2,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Pulsing dot indicator when playing
                  if (isPlaying)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _brandOrange,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _brandOrange.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Real EQ-curve visualiser with RepaintBoundary
              Expanded(
                child: RepaintBoundary(
                  child: _LiveSignatureVisualizer(
                    eqValues: _eqValues,
                    isPlaying: isPlaying,
                    eqEnabled: _eqEnabled,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPresetsGrid() {
    // All 10 presets shown in the grid (only filter the virtual 'Custom' state)
    final gridPresets = _presets.keys.where((k) => k != 'Custom').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Atmospheric Presets', style: AppTypography.titleLg),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.48, 
          ),
            itemCount: gridPresets.length,
            itemBuilder: (context, index) {
              final presetName = gridPresets[index];
              final meta = _presetMeta[presetName]!;
              final isSelected = _activePreset == presetName;

              return GestureDetector(
                onTap: () => _applyPreset(presetName),
                child: _buildPresetCard(
                  name: presetName,
                  icon: meta['icon'] as IconData?,
                  assetIcon: meta['asset'] as String?,
                  description: meta['desc'] as String,
                  isSelected: isSelected,
                ),
              );
            },
          ),

        // --- Custom presets section ---
        if (_customPresets.isNotEmpty) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 0.5,
                  color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Your Presets',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant,
                    letterSpacing: 1.5,
                    fontSize: 10,
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  height: 0.5,
                  color: AppColors.surfaceVariant.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.48,
            ),
            itemCount: _customPresets.length,
            itemBuilder: (context, index) {
              final preset = _customPresets[index];
              final name = preset['name'] as String;
              final isSelected = _activePreset == name;

              return GestureDetector(
                onTap: () => _applyPreset(name),
                onLongPress: () => _showDeletePresetDialog(preset),
                child: _buildPresetCard(
                  name: name,
                  icon: Icons.music_note,
                  description: '${preset['bandMode'] == 5 ? '5' : '10'}-band custom preset',
                  isSelected: isSelected,
                  isCustom: true,
                  onEdit: () => _showEditPresetDialog(preset),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildPresetCard({
    required String name,
    IconData? icon,
    String? assetIcon,
    required String description,
    required bool isSelected,
    bool isCustom = false,
    VoidCallback? onEdit,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? _brandOrange : AppColors.surfaceVariant.withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: isSelected ? [
          BoxShadow(
            color: _brandOrange.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: 1,
          )
        ] : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (assetIcon != null)
                Image.asset(
                  assetIcon,
                  height: 16,
                  color: isSelected ? _brandOrange : AppColors.onSurface,
                )
              else if (icon != null)
                Icon(icon, color: isSelected ? _brandOrange : AppColors.onSurface, size: 20),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isCustom && onEdit != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onEdit,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: _brandOrange,
                            size: 13,
                          ),
                        ),
                      ),
                    ),
                  if (isSelected) 
                    const Icon(Icons.radio_button_checked, color: _brandOrange, size: 16)
                  else
                    Icon(Icons.circle_outlined, color: AppColors.onSurfaceVariant.withValues(alpha: 0.3), size: 16),
                ],
              ),
            ],
          ),
          const Spacer(),
          Text(name, style: AppTypography.labelMd, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(
            description,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: 10,
              height: 1.25,
              letterSpacing: 0.1,
            ),
            softWrap: true,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _showDeletePresetDialog(Map<String, dynamic> preset) async {
    final name = preset['name'] as String;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _brandOrange.withValues(alpha: 0.2)),
        ),
        title: Text('Delete Preset', style: AppTypography.titleMd),
        content: Text(
          'Are you sure you want to delete "$name"? This cannot be undone.',
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await DatabaseHelper.instance.deleteEqPreset(preset['id'] as String);
      // If the deleted preset was active, revert to Reference
      if (_activePreset == name) {
        _applyPreset('Reference');
      }
      await _loadCustomPresets();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Preset "$name" deleted'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showEditPresetDialog(Map<String, dynamic> preset) async {
    final currentName = preset['name'] as String;
    final id = preset['id'] as String;
    final nameController = TextEditingController(text: currentName);
    String? errorText;

    try {
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final screenWidth = MediaQuery.of(context).size.width;
            final dialogWidth = min(screenWidth * 0.88, 380.0);

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Container(
                width: dialogWidth,
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard.withValues(alpha: 0.98),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _brandOrange.withValues(alpha: 0.2),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _brandOrange.withValues(alpha: 0.08),
                      blurRadius: 30,
                      spreadRadius: -5,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Edit Preset', style: AppTypography.titleMd),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close, size: 20, color: AppColors.onSurfaceVariant),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rename your custom acoustic profile.',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Name text field
                      TextField(
                        controller: nameController,
                        maxLength: 24,
                        autofocus: true,
                        style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                        decoration: InputDecoration(
                          hintText: 'Preset name',
                          hintStyle: AppTypography.bodyMd.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          errorText: errorText,
                          filled: true,
                          fillColor: AppColors.background,
                          counterStyle: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: AppColors.surfaceVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _brandOrange),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Actions: Cancel & Save
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.onSurfaceVariant,
                                side: BorderSide(color: AppColors.surfaceVariant.withValues(alpha: 0.5)),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () async {
                                final newName = nameController.text.trim();
                                if (newName.isEmpty) {
                                  setDialogState(() => errorText = 'Please enter a name.');
                                  return;
                                }

                                if (_presets.containsKey(newName)) {
                                  setDialogState(() => errorText = 'A built-in preset with this name already exists.');
                                  return;
                                }

                                if (newName != currentName) {
                                  final taken = await DatabaseHelper.instance.isPresetNameTaken(newName);
                                  if (taken) {
                                    setDialogState(() => errorText = 'You already have a preset named "$newName".');
                                    return;
                                  }
                                }

                                await DatabaseHelper.instance.updateEqPresetName(id, newName);

                                if (mounted && context.mounted) {
                                  final messenger = ScaffoldMessenger.of(context);
                                  Navigator.pop(context);
                                  if (_activePreset == currentName) {
                                    setState(() => _activePreset = newName);
                                    _applyEq();
                                  }
                                  await _loadCustomPresets();
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('Preset renamed to "$newName"'),
                                      behavior: SnackBarBehavior.floating,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _brandOrange,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Save'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    } finally {
      nameController.dispose();
    }
  }

  Widget _buildBandToggle() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleSegment('5-BAND', !_is10BandMode),
          _buildToggleSegment('10-BAND', _is10BandMode),
        ],
      ),
    );
  }

  Widget _buildToggleSegment(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        if ((label == '10-BAND') != _is10BandMode) {
          setState(() => _is10BandMode = !_is10BandMode);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _brandOrange.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? _brandOrange.withValues(alpha: 0.5) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: isSelected ? _brandOrange : AppColors.onSurfaceVariant,
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildEqSection() {
    final int bandCount = _is10BandMode ? 10 : 5;
    final List<String> freqLabels = _is10BandMode ? _frequencies10Band : _frequencies5Band;
    final List<double> displayValues = _is10BandMode ? _eqValues : _get5BandValues();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.tune, color: AppColors.onSurfaceVariant, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text('Parametric EQ', style: AppTypography.titleMd, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              _buildBandToggle(),
              const SizedBox(width: 6),
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: _eqEnabled,
                  onChanged: _toggleEq,
                  activeThumbColor: _brandOrange,
                  activeTrackColor: _brandOrange.withValues(alpha: 0.5),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _activePreset,
                style: AppTypography.labelSm.copyWith(color: _brandOrange),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: SizedBox(
              key: ValueKey<bool>(_is10BandMode),
              height: 240,
              child: Opacity(
                opacity: _eqEnabled ? 1.0 : 0.4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(bandCount, (index) {
                    return _EqSliderColumn(
                      key: ValueKey<String>('eq_slider_${_is10BandMode ? 10 : 5}_${index}_$_eqResetEpoch'),
                      index: index,
                      label: freqLabels[index],
                      value: displayValues[index],
                      enabled: _eqEnabled,
                      is10Band: _is10BandMode,
                      onChanged: (val) => _onSliderChanged(index, val),
                      onChangeEnd: (val) => _onSliderChangeEnd(index, val),
                    );
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resetEq,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reset'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.onSurface,
                    side: const BorderSide(color: AppColors.surfaceVariant),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _onSaveProfilePressed,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Save Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Save Preset & Limits — Centered luxury dialog, 6-preset cap enforcement
  // ---------------------------------------------------------------------------

  void _onSaveProfilePressed() {
    if (_customPresets.length >= 6) {
      _showPresetLimitDialog();
      return;
    }
    _showSavePresetDialog();
  }

  void _showPresetLimitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _brandOrange.withValues(alpha: 0.2)),
        ),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: _brandOrange, size: 22),
            const SizedBox(width: 10),
            Text('Preset Limit Reached', style: AppTypography.titleMd),
          ],
        ),
        content: Text(
          'Custom preset limit reached (6/6). Please delete or edit an existing preset.',
          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK', style: TextStyle(color: _brandOrange, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _showSavePresetDialog() async {
    final nameController = TextEditingController();
    String? errorText;

    try {
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final screenWidth = MediaQuery.of(context).size.width;
              final dialogWidth = min(screenWidth * 0.88, 380.0);

              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Container(
                  width: dialogWidth,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard.withValues(alpha: 0.98),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _brandOrange.withValues(alpha: 0.2),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _brandOrange.withValues(alpha: 0.08),
                        blurRadius: 30,
                        spreadRadius: -5,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Save Custom Preset', style: AppTypography.titleMd),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.close, size: 20, color: AppColors.onSurfaceVariant),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Name your current EQ curve to quickly recall it later.',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Sleek neon hairline curve preview
                        Container(
                          height: 52,
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.surfaceVariant.withValues(alpha: 0.35),
                            ),
                          ),
                          child: CustomPaint(
                            painter: _MiniEqCurvePainter(
                              values: _eqValues,
                              color: _brandOrange,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Name text field
                        TextField(
                          controller: nameController,
                          maxLength: 24,
                          autofocus: true,
                          style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                          decoration: InputDecoration(
                            hintText: 'Preset name',
                            hintStyle: AppTypography.bodyMd.copyWith(
                              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                            ),
                            errorText: errorText,
                            filled: true,
                            fillColor: AppColors.background,
                            counterStyle: AppTypography.labelSm.copyWith(
                              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: AppColors.surfaceVariant),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _brandOrange),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Actions: Cancel & Save
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.onSurfaceVariant,
                                  side: BorderSide(color: AppColors.surfaceVariant.withValues(alpha: 0.5)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () async {
                                  final name = nameController.text.trim();
                                  if (name.isEmpty) {
                                    setDialogState(() => errorText = 'Please enter a name.');
                                    return;
                                  }

                                  if (_presets.containsKey(name)) {
                                    setDialogState(() => errorText = 'A built-in preset with this name already exists.');
                                    return;
                                  }

                                  final taken = await DatabaseHelper.instance.isPresetNameTaken(name);
                                  if (taken) {
                                    setDialogState(() => errorText = 'You already have a preset named "$name".');
                                    return;
                                  }

                                  if (_customPresets.length >= 6) {
                                    setDialogState(() => errorText = 'Limit reached: maximum 6 custom presets.');
                                    return;
                                  }

                                  final id = '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(99999)}';
                                  final nowMs = DateTime.now().millisecondsSinceEpoch;

                                  await DatabaseHelper.instance.insertEqPreset({
                                    'id': id,
                                    'name': name,
                                    'bands': jsonEncode(_eqValues),
                                    'bandMode': _is10BandMode ? 10 : 5,
                                    'isDefault': 0,
                                    'createdAt': nowMs,
                                    'updatedAt': nowMs,
                                  });

                                  if (mounted && context.mounted) {
                                    final messenger = ScaffoldMessenger.of(context);
                                    Navigator.pop(context);
                                    setState(() => _activePreset = name);
                                    _applyEq();
                                    _loadCustomPresets();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text('Preset "$name" saved!'),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _brandOrange,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('Save Preset'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
    }
  }
}

// ---------------------------------------------------------------------------
// Isolated EQ Slider Column — 120Hz isolated dragging without full-tree rebuilds
// ---------------------------------------------------------------------------

class _EqSliderColumn extends StatefulWidget {
  final int index;
  final String label;
  final double value;
  final bool enabled;
  final bool is10Band;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  const _EqSliderColumn({
    super.key,
    required this.index,
    required this.label,
    required this.value,
    required this.enabled,
    required this.is10Band,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  State<_EqSliderColumn> createState() => _EqSliderColumnState();
}

class _EqSliderColumnState extends State<_EqSliderColumn> {
  static const Color _brandOrange = AppColors.primaryContainer;
  late double _localValue;

  @override
  void initState() {
    super.initState();
    _localValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant _EqSliderColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _localValue = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: widget.is10Band ? 3 : 4,
                  activeTrackColor: _brandOrange,
                  inactiveTrackColor: AppColors.surfaceVariant,
                  thumbColor: _brandOrange,
                  overlayColor: _brandOrange.withValues(alpha: 0.2),
                  thumbShape: RoundSliderThumbShape(
                    enabledThumbRadius: widget.is10Band ? 5 : 6,
                  ),
                  overlayShape: RoundSliderOverlayShape(
                    overlayRadius: widget.is10Band ? 12 : 14,
                  ),
                ),
                child: Slider(
                  value: _localValue.clamp(-12.0, 12.0),
                  min: -12.0,
                  max: 12.0,
                  activeColor: _brandOrange,
                  inactiveColor: AppColors.surfaceVariant,
                  onChanged: widget.enabled
                      ? (val) {
                          setState(() => _localValue = val);
                          widget.onChanged(val);
                        }
                      : null,
                  onChangeEnd: widget.enabled ? widget.onChangeEnd : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.label,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
              fontSize: widget.is10Band ? 9 : 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Mini EQ Curve Painter — sleek glowing neon hairline preview
// ---------------------------------------------------------------------------

class _MiniEqCurvePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _MiniEqCurvePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final midY = size.height / 2;
    final maxExtent = size.height * 0.42;

    // Zero reference hairline
    final zeroPaint = Paint()
      ..color = AppColors.surfaceVariant.withValues(alpha: 0.45)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), zeroPaint);

    final path = Path();

    for (int i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y = midY - (values[i] / 12.0) * maxExtent;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = (i - 1) * size.width / (values.length - 1);
        final cpX = (prevX + x) / 2;
        final prevY = midY - (values[i - 1] / 12.0) * maxExtent;
        path.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }

    // Outer glowing neon bloom
    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawPath(path, glowPaint);

    // Sharp neon hairline stroke
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _MiniEqCurvePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

// ---------------------------------------------------------------------------
// Live Signature Visualizer — Reactive EQ-curve visualization
// ---------------------------------------------------------------------------
// 13 dynamic frequency bars map across the 10-band EQ frequency curve.
// When playing, bars animate with organic multi-octave value noise and a
// rhythmic breathing baseline (~1.8 Hz, ±2.8 dB), injecting vibrant life even
// on flat Reference EQ. Bars interpolate with smooth spring-damper physics and
// gracefully decay over 350ms to a clean baseline when paused.
// ---------------------------------------------------------------------------

class _LiveSignatureVisualizer extends StatefulWidget {
  final List<double> eqValues;
  final bool isPlaying;
  final bool eqEnabled;

  const _LiveSignatureVisualizer({
    required this.eqValues,
    required this.isPlaying,
    required this.eqEnabled,
  });

  @override
  State<_LiveSignatureVisualizer> createState() =>
      _LiveSignatureVisualizerState();
}

class _LiveSignatureVisualizerState extends State<_LiveSignatureVisualizer>
    with SingleTickerProviderStateMixin {
  static const int _barCount = 13;
  late Ticker _ticker;
  double _playingAmplitude = 0.0;
  final List<double> _displayedBands = List.filled(_barCount, 0.0);
  int _lastTickMs = 0;

  // ── Lifecycle ──────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ── Value-noise helpers (hash-based, zero dependencies) ──────────────────

  /// 1-D value noise with smoothstep interpolation. Returns values in ≈ -1…+1.
  static double _valueNoise(double x) {
    final xi = x.floor();
    final xf = x - xi;
    final u = xf * xf * (3.0 - 2.0 * xf); // smoothstep
    return _lerpD(_hash(xi), _hash(xi + 1), u);
  }

  static double _hash(int n) {
    var x = ((n & 0xFFFFFFFF) ^ 0xDEADBEEF);
    x = ((x >> 16) ^ x) * 0x45d9f3b;
    x = ((x >> 16) ^ x) * 0x45d9f3b;
    x = (x >> 16) ^ x;
    return (x & 0xFFFF) / 32768.0 - 1.0;
  }

  static double _lerpD(double a, double b, double t) => a + (b - a) * t;

  // ── Per-frame tick ─────────────────────────────────────────────────────

  void _onTick(Duration elapsed) {
    final nowMs = elapsed.inMilliseconds;
    final dt =
        _lastTickMs == 0 ? 16.0 : (nowMs - _lastTickMs).toDouble().clamp(1.0, 100.0);
    _lastTickMs = nowMs;

    // --- Graceful playback amplitude transition (fast attack, 350ms graceful decay) ---
    final targetAmp = widget.isPlaying ? 1.0 : 0.0;
    final ampTau = widget.isPlaying ? 120.0 : 350.0;
    final ampDecay = 1.0 - exp(-dt / ampTau);
    _playingAmplitude += (targetAmp - _playingAmplitude) * ampDecay;
    if (!widget.isPlaying && _playingAmplitude < 0.001) {
      _playingAmplitude = 0.0;
    }

    // --- Compute 13 visualiser bars interpolated from the 10-band EQ curve ---
    final eq = widget.eqValues;
    final eqLen = eq.length;
    final timeSec = nowMs / 1000.0;

    for (int i = 0; i < _barCount; i++) {
      // Smooth cosine interpolation across the 10 EQ bands
      final eqPos = i * (eqLen - 1) / (_barCount - 1).toDouble();
      final lo = eqPos.floor().clamp(0, eqLen - 1);
      final hi = (lo + 1).clamp(0, eqLen - 1);
      final frac = eqPos - lo;
      final smoothFrac = (1.0 - cos(frac * pi)) / 2.0;
      final eqValue = widget.eqEnabled
          ? (eq[lo] + (eq[hi] - eq[lo]) * smoothFrac)
          : 0.0;

      // Organic dynamic wave dynamics & rhythmic breathing
      double dynamicFluctuation = 0.0;
      if (_playingAmplitude > 0.005) {
        // Multi-octave value noise
        final noise1 = _valueNoise(timeSec * 2.8 + i * 1.35);
        final noise2 = _valueNoise(timeSec * 5.6 + i * 2.71);
        final multiOctaveNoise = noise1 * 0.7 + noise2 * 0.3;

        // Rhythmic breathing baseline (~1.8 Hz sine wave with spatial phase shift)
        final breathingSine = sin(timeSec * (2 * pi * 1.8) + i * 0.38);

        // Baseline organic wave fluctuation: ±2.8 dB when Reference (eqValue == 0)
        final organicWave = (breathingSine * 1.6 + multiOctaveNoise * 1.2);

        // Organic jitter scaled by EQ curve magnitude and playback state
        final eqScaling = 1.0 + (eqValue.abs() / 12.0) * 0.75;

        dynamicFluctuation = organicWave * eqScaling * _playingAmplitude;
      }

      // Target = (EQ shape × playing amplitude) + dynamic fluctuation
      final target =
          ((eqValue * _playingAmplitude) + dynamicFluctuation).clamp(-12.0, 12.0);

      // Smooth spring-damper interpolation (fast attack, silky settle)
      final springK = 1.0 - exp(-dt / 70.0);
      _displayedBands[i] += (target - _displayedBands[i]) * springK;

      if (!widget.isPlaying &&
          _playingAmplitude == 0.0 &&
          _displayedBands[i].abs() < 0.02) {
        _displayedBands[i] = 0.0;
      }
    }

    if (mounted) setState(() {});
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LiveSignaturePainter(
        barValues: _displayedBands,
        playingAmplitude: _playingAmplitude,
        baseColor: AppColors.surfaceVariant,
        accentColor: AppColors.primaryContainer,
      ),
      size: Size.infinite,
    );
  }
}

// ---------------------------------------------------------------------------
// CustomPainter — renders 13 gradient bars + dynamic glow + zero-line
// ---------------------------------------------------------------------------

class _LiveSignaturePainter extends CustomPainter {
  final List<double> barValues;
  final double playingAmplitude;
  final Color baseColor;
  final Color accentColor;

  static const Color _electricOrange = Color(0xFFFF5F1F);
  static const Color _crestOrange = Color(0xFFFF9E79);

  _LiveSignaturePainter({
    required this.barValues,
    required this.playingAmplitude,
    required this.baseColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final int barCount = barValues.length;
    if (barCount == 0) return;

    // Dynamic bar width and spacing based on available canvas width
    final double barWidth =
        (size.width / (barCount + (barCount + 1) * 0.45)).clamp(10.0, 24.0);
    final double totalBarWidth = barCount * barWidth;
    final double gap = (size.width - totalBarWidth) / (barCount + 1);
    final double midY = size.height * 0.5;
    final double maxExtent = size.height * 0.44;
    const Radius barRadius = Radius.circular(4); // rounded pill ends

    // ── Thin horizontal zero-line at the midpoint ─────────────────────────
    final linePaint = Paint()
      ..color = baseColor.withValues(alpha: 0.20)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);

    // ── Draw each bar ─────────────────────────────────────────────────────
    for (int i = 0; i < barCount; i++) {
      final double x = gap + i * (barWidth + gap);
      final double value = barValues[i].clamp(-12.0, 12.0);
      final double normalized = value / 12.0;
      final double extent = normalized * maxExtent;

      double top, bottom;
      if (extent >= 0) {
        top = midY - extent;
        bottom = midY;
      } else {
        top = midY;
        bottom = midY + extent.abs();
      }

      // Minimum visible height (2px) so flat baseline is always cleanly defined
      if ((bottom - top).abs() < 2.0) {
        top = midY - 1.0;
        bottom = midY + 1.0;
      }

      final barRect = Rect.fromLTRB(x, top, x + barWidth, bottom);
      final rrect = RRect.fromRectAndRadius(barRect, barRadius);

      // ── Gradient fill: base (_electricOrange) to crest (_crestOrange) ────
      final double t = normalized.abs().clamp(0.0, 1.0);
      final Color effectiveBase = Color.lerp(
        baseColor.withValues(alpha: 0.35),
        _electricOrange,
        (0.25 + 0.75 * t) * playingAmplitude.clamp(0.0, 1.0),
      )!;
      final Color effectiveCrest = Color.lerp(
        baseColor.withValues(alpha: 0.45),
        _crestOrange,
        (0.35 + 0.65 * t) * playingAmplitude.clamp(0.0, 1.0),
      )!;

      final gradient = LinearGradient(
        begin: extent >= 0 ? Alignment.bottomCenter : Alignment.topCenter,
        end: extent >= 0 ? Alignment.topCenter : Alignment.bottomCenter,
        colors: [effectiveBase, effectiveCrest],
      );
      canvas.drawRRect(rrect, Paint()..shader = gradient.createShader(barRect));

      // ── Peak bloom & dynamic glow for high-amplitude energetic bars ─────
      if (t > 0.22 && playingAmplitude > 0.08) {
        final double glowIntensity =
            ((t - 0.22) / 0.78).clamp(0.0, 1.0) * playingAmplitude;
        final glowPaint = Paint()
          ..color =
              _electricOrange.withValues(alpha: (0.30 * glowIntensity).clamp(0.0, 0.45))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
        canvas.drawRRect(rrect, glowPaint);

        // Peak tip radial bloom
        if (t > 0.55 && playingAmplitude > 0.25) {
          final crestOffset =
              Offset(x + barWidth / 2, extent >= 0 ? top : bottom);
          final tipPaint = Paint()
            ..color = _crestOrange.withValues(alpha: 0.35 * glowIntensity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
          canvas.drawCircle(crestOffset, barWidth * 0.45, tipPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiveSignaturePainter oldDelegate) => true;
}
