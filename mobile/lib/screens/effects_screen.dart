import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../services/audio_player_service.dart';

class EffectsScreen extends StatefulWidget {
  const EffectsScreen({super.key});

  @override
  State<EffectsScreen> createState() => _EffectsScreenState();
}

class _EffectsScreenState extends State<EffectsScreen> with SingleTickerProviderStateMixin {
  // Current values (10 Bands)
  List<double> _eqValues = List.filled(10, 0.0);
  String _activePreset = 'Flat';
  bool _eqEnabled = false;

  late AnimationController _visController;

  final List<String> _frequencies = ['32', '64', '125', '250', '500', '1K', '2K', '4K', '8K', '16K'];

  // 10-band desktop values
  final Map<String, List<double>> _presets = {
    'Flat': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    'Bass Boost': [8, 6, 4, 0, -2, -2, 0, 2, 4, 4],
    'Acoustic': [4, 4, 2, 0, 2, 2, 4, 4, 6, 4],
    'Electronic': [8, 6, 2, -2, -4, -2, 2, 4, 6, 8],
    'Vocal': [-4, -2, 0, 2, 6, 8, 6, 2, 0, -2],
    'Lofi Room': [4, 6, 4, 2, -2, -4, -6, -8, -10, -12],
    'Concert Hall': [6, 4, 2, 0, -2, 2, 4, 6, 8, 8],
    'Deep Space': [10, 8, 4, -4, -8, -4, 4, 8, 10, 12],
  };

  final Map<String, Map<String, dynamic>> _presetMeta = {
    'Bass Boost': {'icon': Icons.graphic_eq, 'desc': 'Atmospheric tuning for bass boost vibes.'},
    'Acoustic': {'icon': Icons.speaker, 'desc': 'Atmospheric tuning for acoustic vibes.'},
    'Electronic': {'icon': Icons.sync, 'desc': 'Atmospheric tuning for electronic vibes.'},
    'Vocal': {'icon': Icons.mic, 'desc': 'Atmospheric tuning for vocal vibes.'},
    'Lofi Room': {'icon': Icons.coffee, 'desc': 'Atmospheric tuning for lofi room vibes.'},
    'Concert Hall': {'icon': Icons.stadium, 'desc': 'Atmospheric tuning for concert hall vibes.'},
    'Deep Space': {'icon': Icons.rocket_launch, 'desc': 'Atmospheric tuning for deep space vibes.'},
  };

  @override
  void initState() {
    super.initState();
    _visController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
      setState(() {
        _eqEnabled = audioService.eqEnabled;
      });
      _applyEq();
    });
  }

  @override
  void dispose() {
    _visController.dispose();
    super.dispose();
  }

  void _applyEq() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.updateEqualizer(_eqValues);
  }

  void _onSliderChanged(int index, double value) {
    setState(() {
      _eqValues[index] = value;
      _activePreset = 'Custom';
    });
    _applyEq();
  }

  void _applyPreset(String name) {
    if (_presets.containsKey(name)) {
      setState(() {
        _activePreset = name;
        _eqValues = List.from(_presets[name]!);
      });
      _applyEq();
    }
  }

  void _toggleEq(bool value) {
    setState(() => _eqEnabled = value);
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.enableEqualizer(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 16),
                      _buildLiveSignature(),
                      const SizedBox(height: 24),
                      _buildPresetsGrid(),
                      const SizedBox(height: 24),
                      _buildEqSection(),
                      const SizedBox(height: 48), // Bottom padding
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: AppColors.onBackground),
          ),
          Row(
            children: [
              Text(
                'Enable EQ',
                style: AppTypography.labelMd.copyWith(color: AppColors.onSurfaceVariant),
              ),
              Switch(
                value: _eqEnabled,
                onChanged: _toggleEq,
                activeColor: AppColors.primary,
              ),
            ],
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
          'Sculpt your listening experience with high-fidelity acoustic presets.',
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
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
          height: 140, // Increased height to prevent lines escaping box
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20), // More luxury radius
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)), // Luxury border color
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.05),
                blurRadius: 20,
                spreadRadius: -5,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'LIVE SIGNATURE',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 2,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _visController,
                builder: (context, child) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(11, (index) {
                      // Base heights based on desktop UI screenshot
                      final baseHeights = [20, 30, 45, 60, 40, 70, 50, 65, 45, 60, 25];
                      
                      // Calculate height based on animation and isPlaying
                      double currentHeight = baseHeights[index].toDouble();
                      if (isPlaying) {
                        // Add some organic variance if playing
                        double variance = sin(_visController.value * pi * 2 + index) * 15;
                        currentHeight += variance;
                      } else {
                        // Flat if paused
                        currentHeight = baseHeights[index] * 0.4;
                      }
                      
                      // Colors matching desktop UI
                      Color barColor = AppColors.surfaceVariant;
                      if (index == 2 || index == 5 || index == 8) {
                        barColor = AppColors.primary;
                      } else if (index == 3 || index == 6) {
                        barColor = AppColors.primary.withOpacity(0.5);
                      }

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        width: 24, // Thicker bars for sleek look
                        height: currentHeight.clamp(5, 70),
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: barColor == AppColors.primary && isPlaying ? [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 10,
                            )
                          ] : null,
                        ),
                      );
                    }),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPresetsGrid() {
    final gridPresets = _presets.keys.where((k) => k != 'Flat' && k != 'Custom').toList();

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
            childAspectRatio: 2.0, 
          ),
            itemCount: gridPresets.length,
            itemBuilder: (context, index) {
              final presetName = gridPresets[index];
              final meta = _presetMeta[presetName]!;
              final isSelected = _activePreset == presetName;

              return GestureDetector(
                onTap: () => _applyPreset(presetName),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.surfaceVariant.withOpacity(0.3),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                    boxShadow: isSelected ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.1),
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
                          Icon(meta['icon'] as IconData, color: isSelected ? AppColors.primary : AppColors.onSurface, size: 20),
                          if (isSelected) 
                            const Icon(Icons.radio_button_checked, color: AppColors.primary, size: 16)
                          else
                            Icon(Icons.circle_outlined, color: AppColors.onSurfaceVariant.withOpacity(0.3), size: 16),
                        ],
                      ),
                      const Spacer(),
                      Text(presetName, style: AppTypography.labelMd, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        meta['desc'] as String,
                        style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant, fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildEqSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.tune, color: AppColors.onSurfaceVariant, size: 20),
              const SizedBox(width: 8),
              Text('5-Band Parametric EQ', style: AppTypography.titleMd),
              const Spacer(),
              Text(_activePreset, style: AppTypography.labelSm.copyWith(color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 240,
            child: Opacity(
              opacity: _eqEnabled ? 1.0 : 0.4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(5, (index) {
                  return Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: SliderTheme(
                              data: SliderThemeData(
                                trackHeight: 4,
                                activeTrackColor: AppColors.primary,
                                inactiveTrackColor: AppColors.surfaceVariant,
                                thumbColor: Colors.white,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                              ),
                              child: Slider(
                                value: _eqValues[index],
                                min: -12.0,
                                max: 12.0,
                                onChanged: _eqEnabled ? (val) => _onSliderChanged(index, val) : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _frequencies[index],
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _applyPreset('Flat'),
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
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preset saved!')));
                  },
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Save Profile'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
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
}
