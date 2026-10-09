import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../services/chameleon_theme_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/app_haptics.dart';
import '../utils/logger.dart';
import '../widgets/wavvy_background.dart';

class DriveModeScreen extends StatefulWidget {
  const DriveModeScreen({super.key});

  @override
  State<DriveModeScreen> createState() => _DriveModeScreenState();
}

class _DriveModeScreenState extends State<DriveModeScreen>
    with TickerProviderStateMixin {
  // Swipe feedback animation
  late AnimationController _swipeFeedbackController;
  late CurvedAnimation _swipeCurvedAnim;
  late CurvedAnimation _fadeCurvedAnim;
  late Animation<Offset> _swipeSlideAnim;
  late Animation<double> _swipeFadeAnim;
  IconData _swipeIcon = Icons.skip_next_rounded;

  // Gesture hint auto-fade
  late AnimationController _hintController;

  // Play button pulse
  late AnimationController _pulseController;

  // Hold-to-scrub continuous seek engine
  Timer? _scrubTimer;
  bool _isScrubbing = false;
  bool _scrubForward = true;
  Duration _scrubTargetPosition = Duration.zero;
  DateTime? _scrubStartTime;

  @override
  void initState() {
    super.initState();

    // Keep screen awake while in Drive Mode
    unawaited(WakelockPlus.enable().catchError((e) {
      appLogger.w('Wakelock enable failed in DriveMode: $e');
    }));

    // Swipe feedback controller and reused curved animations (prevents listener leaks)
    _swipeFeedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _swipeCurvedAnim = CurvedAnimation(
      parent: _swipeFeedbackController,
      curve: Curves.easeOutCubic,
    );
    _fadeCurvedAnim = CurvedAnimation(
      parent: _swipeFeedbackController,
      curve: Curves.easeOut,
    );
    _swipeSlideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.3, 0),
    ).animate(_swipeCurvedAnim);
    _swipeFadeAnim = Tween<double>(begin: 0.8, end: 0.0).animate(_fadeCurvedAnim);

    // Gesture hint auto-fade: stays visible for 3s then fades out smoothly
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      value: 1.0,
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _hintController.reverse();
      }
    });

    // Play button ambient pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scrubTimer?.cancel();
    unawaited(WakelockPlus.disable().catchError((e) {
      appLogger.w('Wakelock disable failed in DriveMode: $e');
    }));

    _swipeCurvedAnim.dispose();
    _fadeCurvedAnim.dispose();
    _swipeFeedbackController.dispose();
    _hintController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _showSwipeFeedback({required bool forward}) {
    setState(() {
      _swipeIcon = forward ? Icons.skip_next_rounded : Icons.skip_previous_rounded;
    });

    // Re-bind slide direction using the already allocated curved animation
    _swipeSlideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(forward ? 0.3 : -0.3, 0),
    ).animate(_swipeCurvedAnim);

    _swipeFeedbackController.forward(from: 0);
  }

  void _startScrubbing({required bool forward, required BuildContext context}) {
    final audio = Provider.of<AudioPlayerService>(context, listen: false);
    if (audio.currentTrack == null || audio.duration <= Duration.zero) return;

    AppHaptics.mediumImpact(context);
    _scrubTimer?.cancel();

    setState(() {
      _isScrubbing = true;
      _scrubForward = forward;
      _scrubStartTime = DateTime.now();
      _scrubTargetPosition = audio.position;
    });

    _scrubTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final elapsedMs = DateTime.now().difference(_scrubStartTime!).inMilliseconds;
      // Progressive acceleration: 2s per tick (<1500ms), 5s per tick (>=1500ms)
      final stepSeconds = elapsedMs > 1500 ? 5 : 2;
      final step = Duration(seconds: stepSeconds);
      final trackDuration = audio.duration;

      Duration nextPos;
      if (_scrubForward) {
        nextPos = _scrubTargetPosition + step;
        if (nextPos >= trackDuration) {
          nextPos = trackDuration;
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.selectionClick();
        }
      } else {
        nextPos = _scrubTargetPosition - step;
        if (nextPos <= Duration.zero) {
          nextPos = Duration.zero;
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.selectionClick();
        }
      }

      _scrubTargetPosition = nextPos;
      audio.seek(nextPos);
      setState(() {});
    });
  }

  void _stopScrubbing() {
    if (!_isScrubbing) return;
    _scrubTimer?.cancel();
    _scrubTimer = null;
    AppHaptics.lightImpact(context);
    setState(() {
      _isScrubbing = false;
    });
  }

  static String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    final mStr = minutes.toString().padLeft(hours > 0 ? 2 : 1, '0');
    final sStr = seconds.toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$mStr:$sStr' : '$mStr:$sStr';
  }

  @override
  Widget build(BuildContext context) {
    // Narrow selectors: avoid 5Hz full-screen rebuilds on position stream ticks
    final isPlaying = context.select<AudioPlayerService, bool>((a) => a.isPlaying);
    final track = context.select<AudioPlayerService, SongModel?>((a) => a.currentTrack);
    final chameleon = Provider.of<ChameleonThemeService>(context);

    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Horizontal swipe to skip next / prev
        onHorizontalDragEnd: (details) {
          if (_isScrubbing) return;
          if (details.primaryVelocity == null) return;
          final audio = Provider.of<AudioPlayerService>(context, listen: false);
          if (details.primaryVelocity! < -300) {
            // Swipe LEFT → Next track
            AppHaptics.mediumImpact(context);
            audio.skipNext();
            _showSwipeFeedback(forward: true);
          } else if (details.primaryVelocity! > 300) {
            // Swipe RIGHT → Previous track
            AppHaptics.mediumImpact(context);
            audio.skipPrev();
            _showSwipeFeedback(forward: false);
          }
        },
        // Hold to scrub: right side = fast forward, left side = rewind
        onLongPressStart: (details) {
          final isForward = details.globalPosition.dx > (screenWidth * 0.5);
          _startScrubbing(forward: isForward, context: context);
        },
        onLongPressEnd: (_) => _stopScrubbing(),
        onLongPressCancel: () => _stopScrubbing(),
        // Double tap anywhere to toggle play/pause
        onDoubleTap: () {
          AppHaptics.heavyImpact(context);
          Provider.of<AudioPlayerService>(context, listen: false).togglePlayPause();
        },
        child: WavvyBackground(
          accentOverride: chameleon.accentColor,
          glowAlignment: const Alignment(0.0, -0.2),
          child: Stack(
            children: [
              // ── Ambient glow behind album art ──
              Positioned(
                top: screenHeight * 0.15,
                left: 0,
                right: 0,
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    final pulseValue = 0.08 + (_pulseController.value * 0.08);
                    return Container(
                      height: 240,
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 0.9,
                          colors: [
                            chameleon.accentColor.withValues(alpha: pulseValue),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // ── Main Content ──
              SafeArea(
                child: Column(
                  children: [
                    // ── Top Bar ──
                    _buildTopBar(context, chameleon),

                    const Spacer(flex: 2),

                    // ── Album Art ──
                    _buildAlbumArt(chameleon, screenWidth),

                    const SizedBox(height: 32),

                    // ── Song Info ──
                    _buildSongInfo(track),

                    const Spacer(flex: 2),

                    // ── Giant Play Button ──
                    _buildPlayButton(isPlaying, chameleon),

                    const Spacer(flex: 1),

                    // ── Isolated Progress Bar Strip (RepaintBoundary) ──
                    _DriveProgressBar(chameleon: chameleon),

                    const SizedBox(height: 16),

                    // ── Fixed-Dimension Gesture Hint Slot (Zero Layout Shift) ──
                    SizedBox(
                      height: 28,
                      child: IgnorePointer(
                        child: FadeTransition(
                          opacity: _hintController,
                          child: _buildGestureHint(chameleon),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),

              // ── Swipe feedback overlay ──
              _buildSwipeFeedback(chameleon),

              // ── Live Hold-to-Scrub HUD Overlay ──
              if (_isScrubbing)
                _buildScrubHUD(chameleon, screenWidth),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ChameleonThemeService chameleon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Close button with semantics
          Semantics(
            button: true,
            label: 'Exit Drive Mode',
            child: GestureDetector(
              onTap: () {
                AppHaptics.lightImpact(context);
                Navigator.pop(context);
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainerHigh.withValues(alpha: 0.6),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  color: AppColors.onSurface,
                  size: 24,
                ),
              ),
            ),
          ),

          // Drive Mode label
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.directions_car_rounded,
                color: chameleon.accentColor,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'DRIVE MODE',
                style: AppTypography.labelMd.copyWith(
                  color: chameleon.accentColor,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          // Invisible spacer to center the label
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildAlbumArt(ChameleonThemeService chameleon, double screenWidth) {
    final artSize = screenWidth * 0.45;
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final cacheDimension = (artSize * dpr).round();

    return RepaintBoundary(
      child: Container(
        width: artSize,
        height: artSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: chameleon.accentColor.withValues(alpha: 0.35),
              blurRadius: 50,
              spreadRadius: 5,
            ),
            BoxShadow(
              color: chameleon.accentColor.withValues(alpha: 0.15),
              blurRadius: 100,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: chameleon.currentArtwork != null
              ? Image.memory(
                  chameleon.currentArtwork!,
                  width: artSize,
                  height: artSize,
                  cacheWidth: cacheDimension,
                  cacheHeight: cacheDimension,
                  gaplessPlayback: true,
                  fit: BoxFit.cover,
                )
              : Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        chameleon.accentColorDark,
                        chameleon.accentColor,
                      ],
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.music_note_rounded,
                      color: Colors.white.withValues(alpha: 0.5),
                      size: artSize * 0.4,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSongInfo(SongModel? track) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          Text(
            track?.title ?? 'No Track Playing',
            style: AppTypography.headlineLgMobile.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 28,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            track?.artist ?? 'Unknown Artist',
            style: AppTypography.bodyLg.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
              fontSize: 18,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildPlayButton(bool isPlaying, ChameleonThemeService chameleon) {
    return Semantics(
      button: true,
      label: isPlaying ? 'Pause' : 'Play',
      child: GestureDetector(
        onTap: () {
          AppHaptics.heavyImpact(context);
          Provider.of<AudioPlayerService>(context, listen: false).togglePlayPause();
        },
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              final glowIntensity = isPlaying
                  ? 0.3 + (_pulseController.value * 0.15)
                  : 0.15;

              return Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      chameleon.accentColorLight,
                      chameleon.accentColor,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: chameleon.accentColor.withValues(alpha: glowIntensity),
                      blurRadius: isPlaying ? 40 : 20,
                      spreadRadius: isPlaying ? 4 : 0,
                    ),
                    BoxShadow(
                      color: chameleon.accentColor.withValues(alpha: glowIntensity * 0.4),
                      blurRadius: 80,
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(isPlaying),
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGestureHint(ChameleonThemeService chameleon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.chevron_left_rounded,
          color: chameleon.accentColor.withValues(alpha: 0.4),
          size: 18,
        ),
        const SizedBox(width: 4),
        Text(
          'SWIPE: TRACK • HOLD: SCRUB',
          style: AppTypography.labelSm.copyWith(
            color: chameleon.accentColor.withValues(alpha: 0.45),
            letterSpacing: 2,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 4),
        Icon(
          Icons.chevron_right_rounded,
          color: chameleon.accentColor.withValues(alpha: 0.4),
          size: 18,
        ),
      ],
    );
  }

  Widget _buildSwipeFeedback(ChameleonThemeService chameleon) {
    return AnimatedBuilder(
      animation: _swipeFeedbackController,
      builder: (context, child) {
        if (!_swipeFeedbackController.isAnimating && _swipeFeedbackController.value == 0) {
          return const SizedBox.shrink();
        }
        return Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: SlideTransition(
                position: _swipeSlideAnim,
                child: FadeTransition(
                  opacity: _swipeFadeAnim,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: chameleon.accentColor.withValues(alpha: 0.15),
                    ),
                    child: Icon(
                      _swipeIcon,
                      color: chameleon.accentColor,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScrubHUD(ChameleonThemeService chameleon, double screenWidth) {
    final audio = Provider.of<AudioPlayerService>(context, listen: false);
    final diffSeconds = (_scrubTargetPosition.inSeconds - audio.position.inSeconds).abs();
    final sign = _scrubForward ? '+' : '-';

    return Center(
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
          margin: const EdgeInsets.symmetric(horizontal: 32),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHighest.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: chameleon.accentColor.withValues(alpha: 0.7),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: chameleon.accentColor.withValues(alpha: 0.35),
                blurRadius: 36,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _scrubForward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
                    color: chameleon.accentColor,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _scrubForward ? 'FAST FORWARD' : 'REWIND',
                    style: AppTypography.labelMd.copyWith(
                      color: chameleon.accentColor,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${_formatDuration(_scrubTargetPosition)} / ${_formatDuration(audio.duration)}',
                style: AppTypography.titleLg.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: chameleon.accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$sign${diffSeconds}s',
                  style: AppTypography.labelSm.copyWith(
                    color: chameleon.accentColorLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Isolated progress bar strip: rebuilds only itself on 5Hz position ticks.
class _DriveProgressBar extends StatelessWidget {
  final ChameleonThemeService chameleon;

  const _DriveProgressBar({required this.chameleon});

  @override
  Widget build(BuildContext context) {
    final position = context.select<AudioPlayerService, Duration>((a) => a.position);
    final duration = context.select<AudioPlayerService, Duration>((a) => a.duration);

    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          children: [
            // Progress track
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    // Background track
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    // Active track
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          gradient: LinearGradient(
                            colors: [
                              chameleon.accentColorLight,
                              chameleon.accentColor,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Time labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _DriveModeScreenState._formatDuration(position),
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    fontSize: 14,
                  ),
                ),
                Text(
                  _DriveModeScreenState._formatDuration(duration),
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
