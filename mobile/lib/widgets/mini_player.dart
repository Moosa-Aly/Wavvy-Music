import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../services/music_service.dart';
import '../services/chameleon_theme_service.dart';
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
    final chameleon = Provider.of<ChameleonThemeService>(context);

    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          children: [
          // Solid dark background (replaces heavy BackdropFilter)
          ClipRRect(
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF131110).withValues(alpha: 0.98),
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
                          gradient: LinearGradient(
                            colors: [chameleon.accentColorLight, chameleon.accentColor],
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
                        child: chameleon.currentArtwork != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  chameleon.currentArtwork!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Icon(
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
                        color: isLiked ? chameleon.accentColor : AppColors.onSurfaceVariant,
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
          
          // Thin progress bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Selector<AudioPlayerService, double>(
              selector: (context, audio) => audio.duration.inMilliseconds > 0
                  ? audio.position.inMilliseconds / audio.duration.inMilliseconds
                  : 0.0,
              builder: (context, progress, child) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          chameleon.accentColorLight,
                          chameleon.accentColor,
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
    ));
  }
}
