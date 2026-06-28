import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../services/audio_player_service.dart';
import '../services/lyrics_service.dart';
import '../models/lyric_line.dart';
import '../models/song_model.dart';
import '../widgets/shimmer_loading.dart';

class LyricsScreen extends StatefulWidget {
  const LyricsScreen({super.key});

  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  final LyricsService _lyricsService = LyricsService();
  List<LyricLine> _lyrics = [];
  final List<GlobalKey> _lyricKeys = [];
  bool _isLoading = true;
  String _error = '';
  int _currentIndex = -1;
  final ScrollController _scrollController = ScrollController();
  SongModel? _currentTrack;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLyrics();
    });
  }

  void _initLyrics() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.addListener(_onAudioUpdate);
    _loadLyricsForTrack(audioService.currentTrack);
  }

  @override
  void dispose() {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    audioService.removeListener(_onAudioUpdate);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLyricsForTrack(SongModel? track) async {
    if (track == null) {
      setState(() {
        _isLoading = false;
        _error = 'No track playing';
      });
      return;
    }

    if (_currentTrack?.title == track.title && _lyrics.isNotEmpty) return;

    setState(() {
      _currentTrack = track;
      _isLoading = true;
      _error = '';
      _currentIndex = -1;
      _lyrics = [];
      _lyricKeys.clear();
    });

    final lyrics = await _lyricsService.fetchLyrics(track.title, track.artist);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (lyrics.isEmpty) {
        _error = 'Lyrics not found for this track.';
      } else {
        _lyrics = lyrics;
        _lyricKeys.clear();
        _lyricKeys.addAll(List.generate(lyrics.length, (_) => GlobalKey()));
      }
    });
  }

  void _onAudioUpdate() {
    if (!mounted) return;
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    
    // Check if track changed
    if (audioService.currentTrack != _currentTrack) {
      _loadLyricsForTrack(audioService.currentTrack);
      return;
    }

    if (_lyrics.isEmpty || _lyrics.first.time.inMilliseconds == -1) return; // Unsynced or empty

    final pos = audioService.position;
    int newIndex = -1;
    for (int i = 0; i < _lyrics.length; i++) {
      if (pos >= _lyrics[i].time - const Duration(milliseconds: 200)) {
        newIndex = i;
      } else {
        break;
      }
    }

    if (newIndex != _currentIndex && newIndex >= 0) {
      setState(() => _currentIndex = newIndex);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToActiveLine();
      });
    }
  }

  void _scrollToActiveLine() {
    if (!mounted) return;
    if (!_scrollController.hasClients) return;
    if (_currentIndex < 0 || _currentIndex >= _lyricKeys.length) return;
    final context = _lyricKeys[_currentIndex].currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: const Alignment(0, 0), // Center ambient glow for karaoke feel
        child: SafeArea(
          child: Column(
            children: [
              _buildTopBar(context),
              Expanded(
                child: _buildBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 64.0),
        child: Align(
          alignment: Alignment.topCenter,
          child: ShimmerLyricsBlock(),
        ),
      );
    }

    if (_error.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lyrics_outlined, size: 48, color: AppColors.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                _error,
                textAlign: TextAlign.center,
                style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    final isSynced = _lyrics.isNotEmpty && _lyrics.first.time.inMilliseconds != -1;
    final halfHeight = MediaQuery.of(context).size.height / 2;

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.symmetric(horizontal: 40, vertical: halfHeight - 60),
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.hardEdge,
      child: Column(
        children: List.generate(_lyrics.length, (index) {
          final isActive = isSynced ? index == _currentIndex : false;
          final isPassed = isSynced ? index < _currentIndex : false;
          final lyric = _lyrics[index];

          return GestureDetector(
            onTap: () {
              if (isSynced) {
                final audioService = Provider.of<AudioPlayerService>(context, listen: false);
                audioService.seek(lyric.time);
              }
            },
            child: Container(
              key: _lyricKeys[index],
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              color: Colors.transparent, // Makes the full width tappable
              child: AnimatedScale(
                scale: isActive ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  style: AppTypography.displayLg.copyWith(
                    color: isActive
                        ? AppColors.primary
                        : (isPassed
                            ? AppColors.onSurfaceVariant.withValues(alpha: 0.25)
                            : (isSynced ? AppColors.onSurfaceVariant.withValues(alpha: 0.5) : AppColors.onSurface)),
                    fontWeight: isActive ? FontWeight.w800 : (isSynced ? FontWeight.w700 : FontWeight.w600),
                    fontSize: isSynced ? 28 : 24,
                    height: 1.3,
                    letterSpacing: -0.5,
                    shadows: isActive
                        ? [
                            Shadow(
                              color: AppColors.primaryContainer.withValues(alpha: 0.5),
                              blurRadius: 24,
                            ),
                            Shadow(
                              color: AppColors.primaryContainer.withValues(alpha: 0.2),
                              blurRadius: 48,
                            ),
                          ]
                        : [],
                  ),
                  child: Text(
                    lyric.text,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 16, top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.onSurface,
              size: 32,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'LYRICS',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primaryContainer,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 16,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      _currentTrack?.title ?? 'Unknown',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.onSurfaceVariant,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
