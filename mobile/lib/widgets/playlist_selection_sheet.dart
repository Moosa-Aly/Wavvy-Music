import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/music_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';
import '../utils/app_haptics.dart';

class PlaylistSelectionSheet extends StatelessWidget {
  final SongModel song;

  const PlaylistSelectionSheet({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    return Selector<MusicService, List<PlaylistModel>>(
      selector: (context, music) => music.playlists,
      builder: (context, playlists, child) {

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
                'Add to Playlist',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: playlists.isEmpty
                    ? Center(
                        child: Text(
                          'No playlists found',
                          style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewPadding.bottom + 16),
                        physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
                        cacheExtent: 500,
                        itemCount: playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = playlists[index];
                          final isAlreadyIn = playlist.songIds.contains(song.id);

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.playlist_play, color: AppColors.primaryContainer),
                            ),
                            title: Text(
                              playlist.name,
                              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${playlist.songIds.length} tracks',
                              style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
                            ),
                            trailing: isAlreadyIn
                                ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryContainer)
                                : const Icon(Icons.add_circle_outline_rounded, color: AppColors.onSurfaceVariant),
                            onTap: () {
                              AppHaptics.lightImpact(context);
                              if (!isAlreadyIn) {
                                final updatedIds = List<String>.from(playlist.songIds)..add(song.id);
                                final updated = playlist.copyWith(songIds: updatedIds);
                                Provider.of<MusicService>(context, listen: false).updatePlaylist(updated);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Added to ${playlist.name}')),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Already in ${playlist.name}')),
                                );
                              }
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
