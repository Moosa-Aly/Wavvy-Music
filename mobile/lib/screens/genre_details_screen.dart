import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../services/music_service.dart';
import '../services/audio_player_service.dart';
import '../utils/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/desktop_vinyl_disc.dart';
import '../widgets/wavvy_background.dart';

class GenreDetailsScreen extends StatefulWidget {
  final String genreName;
  final int? trackCount;
  final String? thumbnailAsset;

  const GenreDetailsScreen({
    super.key,
    required this.genreName,
    this.trackCount,
    this.thumbnailAsset,
  });

  @override
  State<GenreDetailsScreen> createState() => _GenreDetailsScreenState();
}

class _GenreDetailsScreenState extends State<GenreDetailsScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _removeFromGenre(BuildContext context, SongModel song) async {
    final musicService = Provider.of<MusicService>(context, listen: false);
    await musicService.updateSongMetadata(song.id, title: song.title, artist: song.artist, genre: '');
    AppHaptics.mediumImpact(context);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${song.title} removed from ${widget.genreName}'),
          backgroundColor: AppColors.surfaceVariant,
        )
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Make vinyl larger (up to 160px or 40% of screen) for responsive scaling
    final discSize = math.min(screenWidth * 0.40, 160.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: AppColors.background,
      body: Consumer2<MusicService, AudioPlayerService>(
        builder: (context, musicService, audioService, _) {
          final songs = musicService.getSongsByGenre(widget.genreName);
          final currentTrackId = audioService.currentTrack?.id;
          final isPlaying = audioService.isPlaying;
          final playQueue = audioService.playQueue;

          bool isPlayingThisGenre = false;
          if (playQueue.length == songs.length && songs.isNotEmpty && playQueue.isNotEmpty) {
            isPlayingThisGenre = playQueue.first.id == songs.first.id && playQueue.last.id == songs.last.id;
          }

          if (isPlaying && isPlayingThisGenre) {
            if (!_animController.isAnimating) _animController.repeat();
          } else {
            if (_animController.isAnimating) _animController.stop();
          }

          return Stack(
            children: [
              // Seamless Luxury blurred background
              Positioned.fill(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Base Wavvy background
                    const WavvyBackground(child: SizedBox.expand()),
                    if (widget.thumbnailAsset != null) ...[
                      // The image only at the top
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: MediaQuery.of(context).size.height * 0.55,
                        child: Image.asset(
                          widget.thumbnailAsset!,
                          fit: BoxFit.cover,
                        ),
                      ),
                      // Full screen blur and smooth gradient fade into base color
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withOpacity(0.3),
                                  AppColors.background.withOpacity(0.85),
                                  AppColors.background,
                                ],
                                stops: const [0.0, 0.45, 0.7],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.only(left: 8, right: 16, top: 16),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back, color: AppColors.onSurface, size: 28),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          Image.asset(
                            'assets/images/logo.png',
                            width: 32,
                            height: 32,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),

                    // Content
                    Expanded(
                      child: CustomScrollView(
                        physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
                        cacheExtent: 800,
                        slivers: [
                          // Hero section
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Vinyl Disc
                                  SizedBox(
                                    width: discSize,
                                    height: discSize,
                                    child: FittedBox(
                                      fit: BoxFit.contain,
                                      child: AnimatedBuilder(
                                        animation: _animController,
                                        builder: (context, child) {
                                          return DesktopVinylDisc(
                                            imageUrl: widget.thumbnailAsset,
                                            isPlaying: isPlaying,
                                            angle: _animController.value * 2 * math.pi,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  // Info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'GENRE',
                                          style: AppTypography.labelSm.copyWith(
                                            color: AppColors.primaryContainer,
                                            letterSpacing: 1.5,
                                            fontSize: 10,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            widget.genreName,
                                            style: AppTypography.displayLg.copyWith(
                                              color: AppColors.onSurface,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 24,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${songs.length} ${songs.length == 1 ? 'track' : 'tracks'}',
                                          style: AppTypography.bodyMd.copyWith(
                                            color: AppColors.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 12),
                                        // Liquid Glass Play Button (Fixed size)
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: BackdropFilter(
                                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                            child: Container(
                                              width: 120,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: songs.isEmpty 
                                                    ? AppColors.surfaceContainerHigh.withOpacity(0.3)
                                                    : AppColors.primaryContainer.withOpacity(0.15),
                                                borderRadius: BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: songs.isEmpty 
                                                      ? Colors.white.withOpacity(0.05)
                                                      : AppColors.primaryContainer.withOpacity(0.3),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  onTap: songs.isEmpty ? null : () {
                                                    AppHaptics.lightImpact(context);
                                                    if (isPlayingThisGenre) {
                                                      audioService.togglePlayPause();
                                                    } else {
                                                      audioService.playTrack(songs[0], songs, 0);
                                                    }
                                                  },
                                                  splashColor: AppColors.primaryContainer.withOpacity(0.2),
                                                  highlightColor: AppColors.primaryContainer.withOpacity(0.1),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(
                                                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, 
                                                        color: songs.isEmpty 
                                                            ? AppColors.onSurfaceVariant.withOpacity(0.5)
                                                            : AppColors.primaryContainer,
                                                        size: 20,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        isPlayingThisGenre ? (isPlaying ? 'Pause' : 'Playing') : 'Play All',
                                                        style: AppTypography.labelLg.copyWith(
                                                          color: songs.isEmpty 
                                                              ? AppColors.onSurfaceVariant.withOpacity(0.5)
                                                              : AppColors.primaryContainer,
                                                          fontWeight: FontWeight.w600,
                                                          fontSize: 13,
                                                          letterSpacing: 0,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Divider
                          const SliverToBoxAdapter(
                            child: Divider(
                              color: Color(0xFF2A2A2A),
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                            ),
                          ),

                          // Track list
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(12, 12, 12, 120 + MediaQuery.of(context).viewPadding.bottom),
                            sliver: songs.isEmpty
                                ? SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 40),
                                      child: Column(
                                        children: [
                                          Icon(
                                            Icons.queue_music_rounded,
                                            size: 40,
                                            color: AppColors.tertiary.withOpacity(0.5),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'No tracks found in this genre',
                                            style: AppTypography.titleMd.copyWith(
                                              color: AppColors.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final track = songs[index];
                                        final isActive = currentTrackId == track.id;
                                        return Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: () {
                                              AppHaptics.lightImpact(context);
                                              audioService.playTrack(track, songs, index);
                                            },
                                            onLongPress: () {
                                              AppHaptics.mediumImpact(context);
                                              _showRemoveDialog(context, track);
                                            },
                                            borderRadius: BorderRadius.circular(12),
                                            splashColor: AppColors.primaryContainer.withOpacity(0.1),
                                            highlightColor: AppColors.primaryContainer.withOpacity(0.05),
                                            child: Container(
                                              margin: const EdgeInsets.only(bottom: 2),
                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                              decoration: BoxDecoration(
                                                color: isActive
                                                    ? AppColors.primaryContainer.withOpacity(0.08)
                                                    : Colors.transparent,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Row(
                                                children: [
                                                  SizedBox(
                                                    width: 24,
                                                    child: Text(
                                                      '${index + 1}',
                                                      style: AppTypography.labelLg.copyWith(
                                                        color: AppColors.tertiary,
                                                        fontWeight: FontWeight.w500,
                                                        fontSize: 13,
                                                      ),
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  ClipRRect(
                                                    borderRadius: BorderRadius.circular(8),
                                                    child: Container(
                                                      width: 36,
                                                      height: 36,
                                                      decoration: BoxDecoration(
                                                        color: AppColors.primaryContainer.withOpacity(0.08),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: track.artworkBytes != null
                                                          ? Image.memory(track.artworkBytes!, fit: BoxFit.cover)
                                                          : AnimatedSwitcher(
                                                              duration: const Duration(milliseconds: 300),
                                                              child: isActive && isPlaying
                                                                  ? SizedBox(
                                                                      key: const ValueKey('playing'),
                                                                      width: 20,
                                                                      height: 20,
                                                                      child: _buildAnimatedEqBars(),
                                                                    )
                                                                  : Icon(
                                                                      isActive ? Icons.pause_rounded : Icons.music_note_rounded,
                                                                      key: ValueKey<bool>(isActive),
                                                                      color: AppColors.primaryContainer,
                                                                      size: isActive ? 22 : 18,
                                                                    ),
                                                            ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 16),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      mainAxisAlignment: MainAxisAlignment.center,
                                                      children: [
                                                        Text(
                                                          track.title,
                                                          style: AppTypography.bodyLg.copyWith(
                                                            color: isActive ? AppColors.primary : AppColors.onSurface.withOpacity(0.9),
                                                            fontWeight: FontWeight.w500,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          track.artist,
                                                          style: AppTypography.labelLg.copyWith(
                                                            color: AppColors.tertiary.withOpacity(0.7),
                                                            fontSize: 12,
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  IconButton(
                                                    icon: AnimatedSwitcher(
                                                      duration: const Duration(milliseconds: 300),
                                                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                                                      child: Icon(
                                                        musicService.isSongLiked(track.id) ? Icons.favorite : Icons.favorite_border,
                                                        key: ValueKey<bool>(musicService.isSongLiked(track.id)),
                                                        color: musicService.isSongLiked(track.id) ? AppColors.primaryContainer : AppColors.onSurfaceVariant,
                                                        size: 22,
                                                      ),
                                                    ),
                                                    onPressed: () {
                                                      AppHaptics.lightImpact(context);
                                                      musicService.toggleLikeSong(track.id);
                                                    },
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                      childCount: songs.length,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showRemoveDialog(BuildContext context, SongModel track) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        title: const Text('Remove from Genre', style: TextStyle(color: AppColors.onSurface)),
        content: Text('Are you sure you want to remove "${track.title}" from ${widget.genreName}?', 
          style: const TextStyle(color: AppColors.onSurfaceVariant)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: AppColors.primary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeFromGenre(context, track);
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedEqBars() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(3, (index) {
        return _EqBar(index: index, animController: _animController);
      }),
    );
  }
}

class _EqBar extends StatelessWidget {
  final int index;
  final AnimationController animController;

  const _EqBar({required this.index, required this.animController});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animController,
      builder: (context, child) {
        final time = animController.value * math.pi * 10;
        final phaseOffset = index * (math.pi / 2);
        final scale = 0.4 + (math.sin(time + phaseOffset) + 1) / 2 * 0.6;
        
        return Container(
          width: 4,
          height: 16 * scale,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      },
    );
  }
}
