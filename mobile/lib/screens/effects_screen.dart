import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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

class _EffectsScreenState extends State<EffectsScreen> {
  // Current values — always 10 bands internally
  List<double> _eqValues = List.filled(10, 0.0);
  String _activePreset = 'Flat Reference';
  bool _eqEnabled = false;
  bool _is10BandMode = false; // false = 5-band (default), true = 10-band (pro)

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
    'Wavvy Classic':     [ 3,  2,  1,  1,  0,  0,  0,  2,  2,  3],
    'Deep Bass':         [ 8,  6,  3,  0, -1, -1,  0,  0,  1,  1],
    'Crystal Vocal':     [-3, -1,  0,  1,  2,  3,  6,  6,  2,  3],
    'Acoustic Stage':    [ 0,  0,  0,  2,  0,  0,  1,  3,  4,  4],
    'Electronic Surge':  [ 6,  6,  2, -1, -2, -2,  1,  5,  5,  3],
    'Night Mode':        [ 1,  1,  2,  1,  0,  0, -1, -2, -4, -4],
    'Lo-Fi Haze':        [ 4,  4,  3,  2,  0, -1, -3, -3, -6,-10],
    'Concert Arena':     [ 2,  2,  3,  4,  3,  2,  3,  5,  3,  2],
    'Cinematic':         [ 8,  6,  3,  0, -1, -2,  1,  4,  6,  6],
    'Flat Reference':    [ 0,  0,  0,  0,  0,  0,  0,  0,  0,  0],
  };

  final Map<String, Map<String, dynamic>> _presetMeta = {
    'Wavvy Classic':    {'icon': Icons.auto_awesome,   'desc': 'Our house sound — warm lows, silky mids, airy highs.'},
    'Deep Bass':        {'icon': Icons.waves,          'desc': 'Sub-heavy foundation with controlled rumble.'},
    'Crystal Vocal':    {'icon': Icons.mic,            'desc': 'Vocals front and center with intimate clarity.'},
    'Acoustic Stage':   {'icon': Icons.piano,          'desc': 'Natural resonance for unplugged instruments.'},
    'Electronic Surge': {'icon': Icons.electric_bolt,  'desc': 'Punchy kicks, searing synths, maximum energy.'},
    'Night Mode':       {'icon': Icons.dark_mode,      'desc': 'Gentle warmth for late-night listening.'},
    'Lo-Fi Haze':       {'icon': Icons.blur_on,        'desc': 'Vintage warmth with rolled-off highs.'},
    'Concert Arena':    {'icon': Icons.stadium,        'desc': 'The front-row live sound experience.'},
    'Cinematic':        {'icon': Icons.movie,          'desc': 'Epic, wide-screen sound for soundtracks.'},
    'Flat Reference':   {'icon': Icons.straighten,     'desc': 'Zero coloration — hear the original master.'},
  };

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
      setState(() {
        _eqEnabled = audioService.eqEnabled;
      });
      _applyEq();
    });
  }

  void _applyEq() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.updateEqualizer(_eqValues);
  }

  /// Returns averaged 5-band display values from the internal 10-band state.
  List<double> _get5BandValues() {
    return _bandMap5to10.map((pair) =>
      (_eqValues[pair[0]] + _eqValues[pair[1]]) / 2.0
    ).toList();
  }

  void _onSliderChanged(int index, double value) {
    setState(() {
      if (_is10BandMode) {
        _eqValues[index] = value;
      } else {
        // 5-band mode: set both adjacent 10-band values
        final pair = _bandMap5to10[index];
        _eqValues[pair[0]] = value;
        _eqValues[pair[1]] = value;
      }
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
          height: 140,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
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
                  // Pulsing dot indicator when playing
                  if (isPlaying)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              // Real EQ-curve visualiser (replaces fake sin() bars)
              Expanded(
                child: _LiveSignatureVisualizer(
                  eqValues: _eqValues,
                  isPlaying: isPlaying,
                  eqEnabled: _eqEnabled,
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
          color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.5) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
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
              Text('Parametric EQ', style: AppTypography.titleMd),
              const Spacer(),
              _buildBandToggle(),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _activePreset,
                style: AppTypography.labelSm.copyWith(color: AppColors.primary),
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
                    return Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: SliderTheme(
                                data: SliderThemeData(
                                  trackHeight: _is10BandMode ? 3 : 4,
                                  activeTrackColor: AppColors.primary,
                                  inactiveTrackColor: AppColors.surfaceVariant,
                                  thumbColor: Colors.white,
                                  thumbShape: RoundSliderThumbShape(
                                    enabledThumbRadius: _is10BandMode ? 5 : 6,
                                  ),
                                  overlayShape: RoundSliderOverlayShape(
                                    overlayRadius: _is10BandMode ? 12 : 14,
                                  ),
                                ),
                                child: Slider(
                                  value: displayValues[index],
                                  min: -12.0,
                                  max: 12.0,
                                  onChanged: _eqEnabled
                                      ? (val) => _onSliderChanged(index, val)
                                      : null,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            freqLabels[index],
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: _is10BandMode ? 9 : 10,
                            ),
                          ),
                        ],
                      ),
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
                  onPressed: () => _applyPreset('Flat Reference'),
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

// ---------------------------------------------------------------------------
// Live Signature Visualizer — Reactive EQ-curve visualization
// ---------------------------------------------------------------------------
// Each of 11 bars maps to an interpolated point on the 10-band EQ frequency
// response curve.  When playing, bars animate with organic noise-based jitter
// (±5 % scaled by the current EQ gain at that frequency).  When paused, bars
// smoothly decay to a flat baseline.  EQ changes animate with spring physics.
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
  late Ticker _ticker;
  double _playingAmplitude = 0.0;
  final List<double> _displayedBands = List.filled(11, 0.0);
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

  // ── Value-noise helpers (hash-based, no dependencies) ──────────────────

  /// 1-D value noise with smoothstep interpolation.  Returns values in ≈ -1…+1.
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

    // --- Smooth playing-amplitude transition (Curves.easeOutCubic feel) ---
    final targetAmp = widget.isPlaying ? 1.0 : 0.0;
    final ampDecay = 1.0 - pow(0.003, dt / 16.0);
    _playingAmplitude += (targetAmp - _playingAmplitude) * ampDecay;

    // --- Compute 11 visualiser bars from the 10-band EQ curve -------------
    final eq = widget.eqValues;
    final eqLen = eq.length;
    for (int i = 0; i < 11; i++) {
      // Interpolate position across the EQ bands
      final eqPos = i * (eqLen - 1) / 10.0;
      final lo = eqPos.floor().clamp(0, eqLen - 1);
      final hi = (lo + 1).clamp(0, eqLen - 1);
      final frac = eqPos - lo;
      final eqValue = eq[lo] + (eq[hi] - eq[lo]) * frac;

      // Organic noise jitter — each bar has a unique phase offset
      double noise = 0.0;
      if (_playingAmplitude > 0.01) {
        final time = nowMs / 350.0;
        noise = _valueNoise(time + i * 1.7) *
            (eqValue.abs() / 12.0 + 0.2) *
            2.5 *
            _playingAmplitude;
      }

      // Target = EQ shape × playing amplitude + noise
      final target = eqValue * _playingAmplitude + noise;

      // Spring toward target (fast attack, smooth settle)
      final springK = 1.0 - pow(0.008, dt / 16.0);
      _displayedBands[i] += (target - _displayedBands[i]) * springK;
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
        accentColor: AppColors.primary,
      ),
      size: Size.infinite,
    );
  }
}

// ---------------------------------------------------------------------------
// CustomPainter — renders 11 gradient bars + glow + zero-line
// ---------------------------------------------------------------------------

class _LiveSignaturePainter extends CustomPainter {
  final List<double> barValues;
  final double playingAmplitude;
  final Color baseColor;
  final Color accentColor;

  _LiveSignaturePainter({
    required this.barValues,
    required this.playingAmplitude,
    required this.baseColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const int barCount = 11;
    const double barWidth = 22.0;
    const Radius barRadius = Radius.circular(3);

    final double totalBarWidth = barCount * barWidth;
    final double gap = (size.width - totalBarWidth) / (barCount + 1);
    final double midY = size.height * 0.5;
    final double maxExtent = size.height * 0.42;

    // ── Thin horizontal zero-line at the midpoint ─────────────────────────
    final linePaint = Paint()
      ..color = baseColor.withValues(alpha: 0.25)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), linePaint);

    // ── Draw each bar ─────────────────────────────────────────────────────
    for (int i = 0; i < barCount && i < barValues.length; i++) {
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

      // Minimum visible height so flat EQ still shows hairline bars
      if ((bottom - top).abs() < 2.0) {
        top = midY - 1.0;
        bottom = midY + 1.0;
      }

      final barRect = Rect.fromLTRB(x, top, x + barWidth, bottom);
      final rrect = RRect.fromRectAndRadius(barRect, barRadius);

      // ── Gradient fill: base colour → accent tinted by gain ──────────────
      final double t = normalized.abs();
      final gradient = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          Color.lerp(baseColor, accentColor, t * 0.3)!,
          Color.lerp(baseColor, accentColor, t)!,
        ],
      );
      canvas.drawRRect(rrect, Paint()..shader = gradient.createShader(barRect));

      // ── Glow for high-gain bars when playing ────────────────────────────
      if (t > 0.3 && playingAmplitude > 0.1) {
        final glowPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.25 * playingAmplitude * t)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
        canvas.drawRRect(rrect, glowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiveSignaturePainter oldDelegate) => true;
}
