import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../services/music_service.dart';
import '../models/song_model.dart';
import '../services/lyrics_service.dart';
import '../models/lyric_line.dart';
import 'lyrics_screen.dart';
import 'effects_screen.dart';
import '../utils/app_haptics.dart';
import '../widgets/queue_sheet.dart';
import '../widgets/playlist_selection_sheet.dart';
import '../widgets/volume_slider_popup.dart';
import '../widgets/vinyl_disc_card.dart'; // For CurvedTextPainter

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with TickerProviderStateMixin {
  double _volume = 0.75;
  bool _isMuted = false;
  double _previousVolume = 0.75;

  late AnimationController _discController;
  late AnimationController _pulseController;
  late AnimationController _entryController;

  final LyricsService _lyricsService = LyricsService();
  List<LyricLine> _lyrics = [];
  bool _isLoadingLyrics = false;
  int _currentLyricIndex = -1;
  SongModel? _lastLyricTrack;

  @override
  void initState() {
    super.initState();

    // Spinning vinyl disc
    _discController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    // Pulsing glow behind disc
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    // Entry animation
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
      audioService.addListener(_onAudioUpdate);
      _loadLyricsForTrack(audioService.currentTrack);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final audioService = Provider.of<AudioPlayerService>(context);
    if (audioService.isPlaying && !_discController.isAnimating) {
      _discController.repeat();
    } else if (!audioService.isPlaying && _discController.isAnimating) {
      _discController.stop();
    }
  }

  @override
  void dispose() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.removeListener(_onAudioUpdate);
    _discController.dispose();
    _pulseController.dispose();
    _entryController.dispose();
    super.dispose();
  }

  void _onAudioUpdate() {
    if (!mounted) return;
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    
    // Check if track changed
    if (audioService.currentTrack != _lastLyricTrack) {
      _loadLyricsForTrack(audioService.currentTrack);
    } else if (_lyrics.isNotEmpty) {
      // Update current lyric index
      final position = audioService.position;
      int newIndex = -1;
      for (int i = 0; i < _lyrics.length; i++) {
        if (position >= _lyrics[i].time) {
          newIndex = i;
        } else {
          break;
        }
      }
      if (newIndex != _currentLyricIndex) {
        setState(() {
          _currentLyricIndex = newIndex;
        });
      }
    }
  }

  Future<void> _loadLyricsForTrack(SongModel? track) async {
    if (!mounted) return;
    setState(() {
      _lastLyricTrack = track;
      _isLoadingLyrics = true;
      _lyrics = [];
      _currentLyricIndex = -1;
    });

    if (track == null) {
      setState(() => _isLoadingLyrics = false);
      return;
    }

    try {
      final lyricsList = await _lyricsService.fetchLyrics(track.title, track.artist);
      if (!mounted) return;
      if (lyricsList.isNotEmpty) {
        setState(() {
          _lyrics = lyricsList;
        });
      }
    } catch (e) {
      // Ignored
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLyrics = false;
        });
      }
    }
  }

  void _togglePlay() {
    AppHaptics.mediumImpact(context);
    Provider.of<AudioPlayerService>(context, listen: false).togglePlayPause();
  }

  void _toggleLike() {
    AppHaptics.lightImpact(context);
    final currentTrack = Provider.of<AudioPlayerService>(context, listen: false).currentTrack;
    if (currentTrack != null) {
      Provider.of<MusicService>(context, listen: false).toggleLikeSong(currentTrack.id);
    }
  }

  void _toggleShuffle() {
    AppHaptics.lightImpact(context);
    Provider.of<AudioPlayerService>(context, listen: false).toggleShuffle();
  }

  void _cycleRepeat() {
    AppHaptics.lightImpact(context);
    Provider.of<AudioPlayerService>(context, listen: false).cycleRepeat();
  }

  void _toggleMute() {
    AppHaptics.lightImpact(context);
    setState(() {
      _isMuted = !_isMuted;
      if (_isMuted) {
        _previousVolume = _volume;
        _volume = 0.0;
      } else {
        _volume = _previousVolume > 0 ? _previousVolume : 0.5;
      }
    });
  }

  void _onVolumeDrag(DragUpdateDetails details) {
    setState(() {
      _isMuted = false;
      _volume -= details.delta.dy / 100.0;
      _volume = _volume.clamp(0.0, 1.0);
    });
  }

  String _formatTime(double fraction, {int totalSeconds = 217}) {
    final secs = (fraction * totalSeconds).round();
    final m = secs ~/ 60;
    final s = secs % 60;
    return '${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    final currentTrack = context.select<AudioPlayerService, SongModel?>((a) => a.currentTrack);
    final isLiked = context.select<MusicService, bool>((m) => currentTrack != null && m.isSongLiked(currentTrack.id));
    
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final discSize = math.min(screenWidth * 0.65, screenHeight * 0.32);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: const Alignment(0.0, -0.4),
        child: Stack(
          children: [
            // Secondary ambient glow behind the disc area
            Positioned(
              top: screenHeight * 0.12,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final pulseValue = 0.06 + (_pulseController.value * 0.06);
                  return Container(
                    height: discSize + 80,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 0.8,
                        colors: [
                          AppColors.primaryContainer.withValues(alpha: pulseValue),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Main content
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Top bar
                  _buildTopBar(context),

                  // Fixed Top Content (Disc, Info) with Flexible to prevent overflow
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Vinyl Disc (moved up and smaller)
                        Flexible(
                          flex: 5,
                          child: _buildVinylSection(discSize, currentTrack?.title ?? 'WAVVY MUSIC'),
                        ),

                        const SizedBox(height: 16),

                        // Song info
                        Flexible(
                          flex: 2,
                          child: _buildSongInfo(currentTrack),
                        ),
                      ],
                    ),
                  ),

                  // Bottom pinned controls (Seek bar, Media controls, partition)
                  SafeArea(
                    top: false,
                    bottom: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Seek bar
                        _buildSeekBar(audioService),

                        const SizedBox(height: 16),

                        // Main Controls
                        _buildMainControls(audioService),

                        const SizedBox(height: 24),

                        // Elegant Partition Line
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: Container(
                            height: 1,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  AppColors.primaryContainer.withValues(alpha: 0.25),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),

                  // Pinned Extra Actions (Navigation Bar Placement)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildExtraActions(isLiked),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Down arrow to dismiss
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.onSurface,
                size: 32,
              ),
            ),
          ),

          // Logo in the middle
          Image.asset(
            'assets/images/logo.png',
            width: 28,
            height: 28,
            color: AppColors.primary,
          ),

          // Effects button only on the right
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () {
                Navigator.of(context).push(
                  PageRouteBuilder(
                    transitionDuration: const Duration(milliseconds: 500),
                    reverseTransitionDuration: const Duration(milliseconds: 400),
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        const EffectsScreen(),
                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
                      final curved = CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                        reverseCurve: Curves.easeInCubic,
                      );
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(1, 0), // Slide from right
                          end: Offset.zero,
                        ).animate(curved),
                        child: child,
                      );
                    },
                  ),
                );
              },
              icon: const Icon(
                Icons.tune_rounded,
                color: AppColors.onSurfaceVariant,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildVinylSection(double discSize, String songName) {
    return SizedBox(
      width: discSize + 20,
      height: discSize + 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Spinning vinyl disc
          AnimatedBuilder(
            animation: _discController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _discController.value * 2 * math.pi,
                child: child,
              );
            },
            child: _buildDisc(discSize, songName),
          ),
        ],
      ),
    );
  }

  Widget _buildDisc(double size, String songName) {
    final labelSize = size * 0.45;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF070707),
        border: Border.all(
          color: const Color.fromRGBO(255, 181, 156, 0.15),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.12),
            blurRadius: 60,
          ),
        ],
        gradient: SweepGradient(
          startAngle: 18 * math.pi / 180,
          endAngle: 2 * math.pi + (18 * math.pi / 180),
          colors: const [
            Color(0xFF050505),
            Color(0xFF191817),
            Color(0xFF060606),
            Color(0xFF262321),
            Color(0xFF070707),
            Color(0xFF11100f),
            Color(0xFF040404),
            Color(0xFF050505),
          ],
          stops: const [0.0, 0.18, 0.34, 0.47, 0.62, 0.77, 1.0, 1.0],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Grooves
          for (double r = labelSize / 2 + 8; r < size / 2 - 8; r += 8)
            Container(
              width: r * 2,
              height: r * 2,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.03),
                  width: 0.5,
                ),
              ),
            ),

          // Sweep highlight
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  startAngle: 20 * math.pi / 180,
                  endAngle: 2 * math.pi + (20 * math.pi / 180),
                  colors: const [
                    Colors.transparent,
                    Color.fromRGBO(255, 255, 255, 0.07),
                    Colors.transparent,
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.12, 0.22, 1.0],
                ),
              ),
            ),
          ),

          // Label (center)
          Container(
            width: labelSize,
            height: labelSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.3, -0.3),
                radius: 0.9,
                colors: [
                  Color(0xFFFFDBCF),
                  AppColors.primaryContainer,
                  Color(0xFFCC4C19),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color.fromRGBO(5, 5, 5, 0.62),
                  spreadRadius: 4,
                ),
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  blurRadius: 30,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Specular highlight
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-0.36, -0.52),
                        radius: 0.24,
                        colors: [
                          Color.fromRGBO(255, 255, 255, 0.28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                // Center hole
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0A0A0A),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Song name on the black vinyl part (Curved)
          CustomPaint(
            size: Size(size, size),
            painter: CurvedTextPainter(
              text: _safeSongName(songName),
              textStyle: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 4,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              radius: size * 0.35,
            ),
          ),
        ],
      ),
    );
  }

  String _safeSongName(String name) {
    String t = name.toUpperCase();
    if (t.length > 50) {
      return '${t.substring(0, 47)}...';
    }
    return t;
  }

  Widget _buildSongInfo(SongModel? track) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          // Song title
          Text(
            track?.title ?? 'Unknown Track',
            style: AppTypography.displayLg.copyWith(
              color: AppColors.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 22,
              letterSpacing: -0.8,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          // Artist
          Text(
            track?.artist ?? 'Unknown Artist',
            style: AppTypography.bodyLg.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          // Album / Genre tag
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: AppColors.primaryContainer.withValues(alpha: 0.15),
              ),
            ),
            child: Text(
              track?.genre ?? 'Unknown',
              style: AppTypography.labelSm.copyWith(
                color: AppColors.primaryContainer,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeekBar(AudioPlayerService audioService) {
    return Selector<AudioPlayerService, (Duration, Duration)>(
      selector: (context, audio) => (audio.position, audio.duration),
      builder: (context, data, child) {
        final position = data.$1.inMilliseconds.toDouble();
        final duration = data.$2.inMilliseconds.toDouble();
        double progressFraction = duration > 0 ? position / duration : 0.0;
        
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              // Custom seek bar
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                  activeTrackColor: AppColors.primaryContainer,
                  inactiveTrackColor: AppColors.surfaceContainerHigh,
                  thumbColor: AppColors.primary,
                  overlayColor: AppColors.primaryContainer.withValues(alpha: 0.15),
                ),
                child: Slider(
                  value: progressFraction,
                  onChanged: (v) {
                    final newPosition = Duration(milliseconds: (v * duration).round());
                    Provider.of<AudioPlayerService>(context, listen: false).seek(newPosition);
                  },
                ),
              ),
              // Time labels
              Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatTime(progressFraction, totalSeconds: data.$2.inSeconds),
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _formatTime(1.0, totalSeconds: data.$2.inSeconds),
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildMainControls(AudioPlayerService audioService) {
    return Consumer<AudioPlayerService>(
      builder: (context, audio, child) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Shuffle
              _buildControlButton(
                icon: Icons.shuffle_rounded,
                isActive: audio.isShuffle,
                size: 22,
                onTap: _toggleShuffle,
              ),

              // Previous
              _buildControlButton(
                icon: Icons.skip_previous_rounded,
                size: 32,
                onTap: () {
                  AppHaptics.lightImpact(context);
                  audio.skipPrev();
                },
              ),

              // Play/Pause (hero button)
              GestureDetector(
                onTap: _togglePlay,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFF7A3D),
                        AppColors.primaryContainer,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryContainer.withValues(alpha: audio.isPlaying ? 0.4 : 0.2),
                        blurRadius: audio.isPlaying ? 28 : 16,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: AppColors.primaryContainer.withValues(alpha: audio.isPlaying ? 0.15 : 0.05),
                        blurRadius: 60,
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      key: ValueKey(audio.isPlaying),
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                ),
              ),

              // Next
              _buildControlButton(
                icon: Icons.skip_next_rounded,
                size: 32,
                onTap: () {
                  AppHaptics.lightImpact(context);
                  audio.skipNext();
                },
              ),

              // Repeat
              _buildControlButton(
                icon: audio.repeatMode == 2 ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                isActive: audio.repeatMode > 0,
                size: 22,
                onTap: _cycleRepeat,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    bool isActive = false,
    double size = 24,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive
              ? AppColors.primaryContainer.withValues(alpha: 0.12)
              : Colors.transparent,
        ),
        child: Icon(
          icon,
          color: isActive
              ? AppColors.primaryContainer
              : AppColors.onSurfaceVariant.withValues(alpha: 0.7),
          size: size,
        ),
      ),
    );
  }

  Widget _buildExtraActions(bool isLiked) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Like
          GestureDetector(
            onTap: _toggleLike,
            child: Icon(
              isLiked ? Icons.favorite : Icons.favorite_border,
              color: isLiked ? AppColors.primaryContainer : AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              size: 24,
            ),
          ),
          // Add to Playlist
          GestureDetector(
            onTap: () {
              AppHaptics.lightImpact(context);
              final track = Provider.of<AudioPlayerService>(context, listen: false).currentTrack;
              if (track != null) {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  builder: (_) => PlaylistSelectionSheet(song: track),
                );
              }
            },
            child: Icon(
              Icons.playlist_add_rounded,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              size: 26,
            ),
          ),
          // Lyrics
          GestureDetector(
            onTap: () {
              AppHaptics.lightImpact(context);
              Navigator.of(context).push(
                PageRouteBuilder(
                  transitionDuration: const Duration(milliseconds: 500),
                  reverseTransitionDuration: const Duration(milliseconds: 400),
                  pageBuilder: (context, animation, secondaryAnimation) => const LyricsScreen(),
                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
                    return SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(curved),
                      child: FadeTransition(opacity: curved, child: child),
                    );
                  },
                ),
              );
            },
            child: Icon(
              Icons.lyrics_outlined,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              size: 24,
            ),
          ),
          // Volume Popup
          GestureDetector(
            onTap: () {
              AppHaptics.lightImpact(context);
              showDialog(
                context: context,
                barrierColor: Colors.transparent,
                builder: (context) {
                  return Stack(
                    children: [
                      Positioned(
                        bottom: 120, // positioned right above the bar
                        right: 80,
                        child: Material(
                          color: Colors.transparent,
                          child: const VolumeSliderPopup()
                        ),
                      )
                    ],
                  );
                }
              );
            },
            child: Icon(
              _isMuted || _volume == 0 ? Icons.volume_off_rounded : (_volume < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded),
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              size: 24,
            ),
          ),
          // Queue
          GestureDetector(
            onTap: () {
              AppHaptics.lightImpact(context);
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => const QueueSheet(),
              );
            },
            child: Icon(
              Icons.queue_music_rounded,
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
