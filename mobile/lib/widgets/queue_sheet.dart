import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../models/song_model.dart';
import '../utils/app_haptics.dart';

class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<AudioPlayerService, (List<SongModel>, int)>(
      selector: (context, audio) => (audio.playQueue, audio.queueIndex),
      builder: (context, data, child) {
        final queue = data.$1;
        final currentIndex = data.$2;
        
        List<SongModel> upcoming = [];
        if (currentIndex >= 0 && currentIndex < queue.length - 1) {
          upcoming = queue.sublist(currentIndex + 1);
        }

        return RepaintBoundary(
          child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF131110).withValues(alpha: 0.65), // Dark luxurious translucent
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
                ),
              ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Next in Queue',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: upcoming.isEmpty
                    ? Center(
                        child: Text(
                          'No upcoming tracks',
                          style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewPadding.bottom + 16),
                        physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
                        cacheExtent: 500,
                        itemCount: upcoming.length,
                        itemBuilder: (context, index) {
                          final song = upcoming[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: song.artworkBytes != null
                                    ? Image.memory(song.artworkBytes!, fit: BoxFit.cover)
                                    : const Icon(Icons.music_note, color: AppColors.primaryContainer),
                              ),
                            ),
                            title: Text(
                              song.title,
                              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              song.artist,
                              style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              AppHaptics.lightImpact(context);
                              final jumpIndex = currentIndex + 1 + index;
                              Provider.of<AudioPlayerService>(context, listen: false).playTrack(song, queue, jumpIndex);
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
            ),
          ),
        ),
      );
      },
    );
  }
}
