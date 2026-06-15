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

class PlaylistDetailScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final int trackCount = tracks.length;
    final int estMinutes = (trackCount * 3.5).ceil();
    final musicService = Provider.of<MusicService>(context, listen: false);
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    
    final screenWidth = MediaQuery.of(context).size.width;
    final discSize = math.min(screenWidth * 0.32, 140.0);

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
                slivers: [
                  // Hero section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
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
                          const SizedBox(width: 16),
                          // Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'PLAYLIST',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.primaryContainer,
                                    letterSpacing: 2.0,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  playlistName,
                                  style: AppTypography.displayLg.copyWith(
                                    color: AppColors.onSurface,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 32,
                                    letterSpacing: -1.0,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$trackCount ${trackCount == 1 ? 'track' : 'tracks'} · $estMinutes min est.',
                                  style: AppTypography.bodyLg.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 16),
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
                                        onPressed: tracks.isEmpty ? null : () {
                                          audioService.playTrack(tracks[0], tracks, 0);
                                        },
                                        icon: const Icon(Icons.play_arrow_rounded, color: AppColors.onPrimaryContainer),
                                        label: Text(
                                          'Play All',
                                          style: AppTypography.labelLg.copyWith(
                                            color: AppColors.onPrimaryContainer,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                            letterSpacing: 0,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          disabledBackgroundColor: AppColors.surfaceContainerHigh,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!isLikedPlaylist) ...[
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
                                            await musicService.deletePlaylist(playlistId);
                                            if (context.mounted) {
                                              Navigator.pop(context);
                                            }
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(999),
                                        child: Container(
                                          width: 40,
                                          height: 40,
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
                      indent: 24,
                      endIndent: 24,
                    ),
                  ),

                  // Track list
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                    sliver: tracks.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.queue_music_rounded,
                                    size: 48,
                                    color: AppColors.tertiary.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 16),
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
                                final track = tracks[index];
                                final isActive = Provider.of<AudioPlayerService>(context).currentTrack?.id == track.id;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 4),
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.primaryContainer.withValues(alpha: 0.08)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    onTap: () {
                                      audioService.playTrack(tracks[index], tracks, index);
                                    },
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                    leading: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SizedBox(
                                          width: 28,
                                          child: Text(
                                            '${index + 1}',
                                            style: AppTypography.labelLg.copyWith(
                                              color: AppColors.tertiary,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryContainer.withValues(alpha: 0.08),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            isActive ? Icons.bar_chart_rounded : Icons.music_note_rounded,
                                            color: AppColors.primaryContainer,
                                            size: isActive ? 24 : 20,
                                          ),
                                        ),
                                      ],
                                    ),
                                    title: Padding(
                                      padding: const EdgeInsets.only(bottom: 2.0),
                                      child: Text(
                                        track.title,
                                        style: AppTypography.bodyLg.copyWith(
                                          color: isActive ? AppColors.primary : AppColors.onSurface,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    subtitle: Text(
                                      track.artist,
                                      style: AppTypography.labelLg.copyWith(
                                        color: AppColors.tertiary,
                                        fontSize: 12,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: IconButton(
                                      icon: Icon(
                                        musicService.isSongLiked(track.id) ? Icons.favorite : Icons.favorite_border,
                                        color: musicService.isSongLiked(track.id) ? AppColors.primaryContainer : AppColors.onSurfaceVariant,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        musicService.toggleLikeSong(track.id);
                                      },
                                    ),
                                  ),
                                );
                              },
                              childCount: tracks.length,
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

  Widget _buildVinylDisc() {
    if (isLikedPlaylist) {
      // Custom vinyl with heart icon in the label (like desktop Liked Songs)
      return _LikedSongsVinylDisc();
    }
    return DesktopVinylDisc(
      imageUrl: coverPath,
      isPlaying: false,
    );
  }
}

/// Custom vinyl disc for Liked Songs with a heart icon in the center label
class _LikedSongsVinylDisc extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const double shellSize = 220.0;
    const double recordSize = 212.0;
    const double labelSize = 120.0;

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
