import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/audio_player_service.dart';
import '../services/chameleon_theme_service.dart';
import '../utils/app_haptics.dart';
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
  late Animation<Offset> _swipeSlideAnim;
  late Animation<double> _swipeFadeAnim;
  IconData _swipeIcon = Icons.skip_next_rounded;
  bool _swipingForward = true;

  // Gesture hint
  late AnimationController _hintController;
  bool _showHint = true;

  // Play button pulse
  late AnimationController _pulseController;

  // Entry animation
  late AnimationController _entryController;

  @override
  void initState() {
    super.initState();

    // Keep screen awake
    WakelockPlus.enable();

    // Immersive mode — hide system bars
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    // Swipe feedback
    _swipeFeedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _swipeSlideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(0.3, 0),
    ).animate(CurvedAnimation(
      parent: _swipeFeedbackController,
      curve: Curves.easeOutCubic,
    ));
    _swipeFadeAnim = Tween<double>(begin: 0.8, end: 0.0).animate(
      CurvedAnimation(
        parent: _swipeFeedbackController,
        curve: Curves.easeOut,
      ),
    );

    // Gesture hint auto-fade
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      value: 1.0,
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _hintController.reverse().then((_) {
          if (mounted) setState(() => _showHint = false);
        });
      }
    });

    // Play button ambient pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    // Entry animation
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    // Let screen sleep again
    WakelockPlus.disable();

    _swipeFeedbackController.dispose();
    _hintController.dispose();
    _pulseController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  void _showSwipeFeedback({required bool forward}) {
    setState(() {
      _swipingForward = forward;
      _swipeIcon = forward ? Icons.skip_next_rounded : Icons.skip_previous_rounded;
    });

    // Update the slide direction
    _swipeSlideAnim = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(forward ? 0.3 : -0.3, 0),
    ).animate(CurvedAnimation(
      parent: _swipeFeedbackController,
      curve: Curves.easeOutCubic,
    ));

    _swipeFeedbackController.forward(from: 0);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final audio = Provider.of<AudioPlayerService>(context);
    final chameleon = Provider.of<ChameleonThemeService>(context);
    final track = audio.currentTrack;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    final progress = audio.duration.inMilliseconds > 0
        ? (audio.position.inMilliseconds / audio.duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity == null) return;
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
        onDoubleTap: () {
          AppHaptics.heavyImpact(context);
          audio.togglePlayPause();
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

              // ── Main content ──
              SafeArea(
                child: FadeTransition(
                  opacity: _entryController,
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
                      _buildPlayButton(audio, chameleon),

                      const Spacer(flex: 1),

                      // ── Progress Bar ──
                      _buildProgressBar(audio, chameleon, progress),

                      const SizedBox(height: 16),

                      // ── Gesture Hint ──
                      if (_showHint) _buildGestureHint(chameleon),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // ── Swipe feedback overlay ──
              _buildSwipeFeedback(chameleon, screenWidth, screenHeight),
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
          // Close button
          GestureDetector(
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

    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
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
    );
  }

  Widget _buildSongInfo(dynamic track) {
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

  Widget _buildPlayButton(AudioPlayerService audio, ChameleonThemeService chameleon) {
    return GestureDetector(
      onTap: () {
        AppHaptics.heavyImpact(context);
        audio.togglePlayPause();
      },
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final glowIntensity = audio.isPlaying
              ? 0.3 + (_pulseController.value * 0.15)
              : 0.15;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 400),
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
                  blurRadius: audio.isPlaying ? 40 : 20,
                  spreadRadius: audio.isPlaying ? 4 : 0,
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
                audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(audio.isPlaying),
                color: Colors.white,
                size: 64,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar(AudioPlayerService audio, ChameleonThemeService chameleon, double progress) {
    return Padding(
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
                _formatDuration(audio.position),
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
              ),
              Text(
                _formatDuration(audio.duration),
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGestureHint(ChameleonThemeService chameleon) {
    return FadeTransition(
      opacity: _hintController,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chevron_left_rounded,
            color: chameleon.accentColor.withValues(alpha: 0.3),
            size: 20,
          ),
          const SizedBox(width: 4),
          Text(
            'SWIPE TO SKIP',
            style: AppTypography.labelSm.copyWith(
              color: chameleon.accentColor.withValues(alpha: 0.3),
              letterSpacing: 3,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: chameleon.accentColor.withValues(alpha: 0.3),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSwipeFeedback(ChameleonThemeService chameleon, double screenWidth, double screenHeight) {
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
}
