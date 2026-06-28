import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/desktop_vinyl_disc.dart';
import '../widgets/wavvy_background.dart';

import '../models/song_model.dart';
import 'package:provider/provider.dart';
import '../services/music_service.dart';
import '../services/audio_player_service.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final String playlistId;
  final String playlistName;
  final String? coverPath;
  final bool isLikedPlaylist;
  final List<SongModel> tracks;

  const PlaylistDetailScreen({
    super.key,
    required this.playlistId,
    required this.playlistName,
    this.coverPath,
    this.isLikedPlaylist = false,
    this.tracks = const [],
  });

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> with SingleTickerProviderStateMixin {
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

  @override
  Widget build(BuildContext context) {
    final int trackCount = widget.tracks.length;
    final int estMinutes = (trackCount * 3.5).ceil();
    final musicService = Provider.of<MusicService>(context, listen: false);
    final audioService = Provider.of<AudioPlayerService>(context);

    final currentTrackId = audioService.currentTrack?.id;
    final isThisPlaylistPlaying = widget.tracks.any((t) => t.id == currentTrackId);
    final isPlaying = audioService.isPlaying && isThisPlaylistPlaying;

    if (isPlaying) {
      if (!_animController.isAnimating) _animController.repeat();
    } else {
      if (_animController.isAnimating) _animController.stop();
    }
    
    final screenWidth = MediaQuery.of(context).size.width;
    final discSize = math.min(screenWidth * 0.35, 145.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.centerLeft,
        child: SafeArea(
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
                          // Vinyl Disc with special label for Liked Songs
                          SizedBox(
                            width: discSize,
                            height: discSize,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: _buildVinylDisc(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PLAYLIST',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.primaryContainer,
                                    letterSpacing: 1.5,
                                    fontSize: 10,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.playlistName,
                                  style: AppTypography.displayLg.copyWith(
                                    color: AppColors.onSurface,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 24,
                                    letterSpacing: -0.5,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$trackCount ${trackCount == 1 ? 'track' : 'tracks'} · $estMinutes min est.',
                                  style: AppTypography.bodyMd.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 12),
                                // Buttons row
                                Row(
                                  children: [
                                    // Play All
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primaryContainer.withValues(alpha: 0.3),
                                            blurRadius: 20,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ElevatedButton.icon(
                                        onPressed: widget.tracks.isEmpty ? null : () {
                                          if (isThisPlaylistPlaying) {
                                            audioService.togglePlayPause();
                                          } else {
                                            audioService.playTrack(widget.tracks[0], widget.tracks, 0);
                                          }
                                        },
                                        icon: Icon(
                                          isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, 
                                          color: AppColors.onPrimaryContainer,
                                          size: 20,
                                        ),
                                        label: Text(
                                          isThisPlaylistPlaying ? (isPlaying ? 'Pause' : 'Resume') : 'Play All',
                                          style: AppTypography.labelLg.copyWith(
                                            color: AppColors.onPrimaryContainer,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                            letterSpacing: 0,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          disabledBackgroundColor: Colors.transparent,
                                          disabledForegroundColor: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(999),
                                            side: BorderSide(
                                              color: widget.tracks.isEmpty ? AppColors.surfaceContainerHigh : Colors.transparent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!widget.isLikedPlaylist) ...[
                                      const SizedBox(width: 12),
                                      // Delete button (only for non-liked playlists)
                                      InkWell(
                                        onTap: () async {
                                          final confirm = await showDialog<bool>(
                                            context: context,
                                            builder: (context) => AlertDialog(
                                              backgroundColor: AppColors.surfaceContainer,
                                              title: const Text('Delete Playlist', style: TextStyle(color: AppColors.onSurface)),
                                              content: const Text('Are you sure you want to delete this playlist?', style: TextStyle(color: AppColors.onSurfaceVariant)),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(context, false),
                                                  child: const Text('Cancel', style: TextStyle(color: AppColors.primary)),
                                                ),
                                                TextButton(
                                                  onPressed: () => Navigator.pop(context, true),
                                                  child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (confirm == true) {
                                            await musicService.deletePlaylist(widget.playlistId);
                                            if (context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(999),
                                        child: Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.surfaceContainerHigh,
                                            border: Border.all(
                                              color: AppColors.surfaceContainerHighest,
                                              width: 1,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.delete_outline,
                                            color: AppColors.onSurfaceVariant,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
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
                    sliver: widget.tracks.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.queue_music_rounded,
                                    size: 40,
                                    color: AppColors.tertiary.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No tracks yet',
                                    style: AppTypography.titleMd.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Add tracks from your Library.',
                                    style: AppTypography.bodyLg.copyWith(
                                      color: AppColors.tertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final track = widget.tracks[index];
                                final isActive = Provider.of<AudioPlayerService>(context).currentTrack?.id == track.id;
                                return Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      audioService.playTrack(widget.tracks[index], widget.tracks, index);
                                    },
                                    borderRadius: BorderRadius.circular(12),
                                    splashColor: AppColors.primaryContainer.withValues(alpha: 0.1),
                                    highlightColor: AppColors.primaryContainer.withValues(alpha: 0.05),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 2),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? AppColors.primaryContainer.withValues(alpha: 0.08)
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
                                                color: AppColors.primaryContainer.withValues(alpha: 0.08),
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
                                                    color: isActive ? AppColors.primary : AppColors.onSurface.withValues(alpha: 0.9),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  track.artist,
                                                  style: AppTypography.labelLg.copyWith(
                                                    color: AppColors.tertiary.withValues(alpha: 0.7),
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
                                              musicService.toggleLikeSong(track.id);
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: widget.tracks.length,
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

  Widget _buildVinylDisc() {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return widget.isLikedPlaylist
            ? _LikedSongsVinylDisc(angle: _animController.value * 2 * math.pi)
            : DesktopVinylDisc(
                imageUrl: widget.coverPath,
                isPlaying: false,
                angle: _animController.value * 2 * math.pi,
              );
      },
    );
  }
}

/// Custom vinyl disc for Liked Songs with a heart icon in the center label
class _LikedSongsVinylDisc extends StatelessWidget {
  final double angle;
  
  const _LikedSongsVinylDisc({this.angle = 0.0});

  @override
  Widget build(BuildContext context) {
    const double shellSize = 280.0;
    const double recordSize = 270.0;
    const double labelSize = 160.0;

    return SizedBox(
      width: shellSize,
      height: shellSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Shell (rounded square)
          Container(
            width: shellSize,
            height: shellSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A2420), Color(0xFF181210)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
          ),

          // Record disc, grooves, and label wrapped together for rotation
          Transform.rotate(
            angle: angle,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Record disc
          Container(
            width: recordSize,
            height: recordSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF1A1A1A), Color(0xFF0D0D0D), Color(0xFF1A1A1A)],
                stops: [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
          ),

          // Grooves
          ...List.generate(6, (i) {
            final size = 140.0 + i * 12.0;
            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.03 + (i % 2) * 0.01),
                  width: 0.5,
                ),
              ),
            );
          }),

          // Label - Orange with heart
          Container(
            width: labelSize,
            height: labelSize,
              decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.3, -0.3),
                colors: [Color(0xFFFFDBCF), AppColors.primaryContainer],
                stops: [0.0, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 12,
                ),
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  blurRadius: 20,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.favorite,
                color: AppColors.onPrimaryContainer,
                size: 52,
              ),
            ),
          ),
        ],
      ),
    ),

          // Tonearm
          Positioned(
            top: 12,
            right: 28,
            child: Transform.rotate(
              angle: 0.15,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  // Pivot
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        center: Alignment(-0.3, -0.3),
                        colors: [Color(0xFF888888), Color(0xFF333333)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  // Arm
                  Container(
                    width: 3,
                    height: 70,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF777777), Color(0xFF444444)],
                      ),
                    ),
                  ),
                  // Stylus
                  Container(
                    width: 5,
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: const Color(0xFF999999),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
        // Create a bouncy, staggered animation effect based on the index and time
        final time = animController.value * math.pi * 10;
        final phaseOffset = index * (math.pi / 2);
        // Map sine wave from [-1, 1] to [0.4, 1.0] for height scale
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
