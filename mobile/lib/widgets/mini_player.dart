import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../services/music_service.dart';
import '../utils/app_haptics.dart';

class MiniPlayer extends StatelessWidget {
  final VoidCallback onTap;

  const MiniPlayer({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final track = audioService.currentTrack;
    final musicService = Provider.of<MusicService>(context);
    
    if (track == null) return const SizedBox.shrink();

    final bool isLiked = musicService.isSongLiked(track.id);

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          // Glassmorphic background
          ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withValues(alpha: 0.85),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      // Album Art Placeholder
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: const LinearGradient(
                            colors: [AppColors.primaryContainer, AppColors.tertiaryContainer],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: const Icon(
                          Icons.music_note,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // Song Info
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              style: AppTypography.titleSm.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              track.artist,
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      
                      // Actions
                      IconButton(
                        icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border),
                        color: isLiked ? AppColors.primaryContainer : AppColors.onSurfaceVariant,
                        onPressed: () {
                          AppHaptics.lightImpact(context);
                          musicService.toggleLikeSong(track.id);
                        },
                      ),
                      IconButton(
                        icon: Icon(audioService.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        color: AppColors.onSurface,
                        iconSize: 32,
                        onPressed: () {
                          AppHaptics.mediumImpact(context);
                          audioService.togglePlayPause();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          // Thin progress bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Consumer<AudioPlayerService>(
              builder: (context, audio, child) {
                final double progress = audio.duration.inMilliseconds > 0
                    ? audio.position.inMilliseconds / audio.duration.inMilliseconds
                    : 0.0;
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primaryContainer,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
