import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/main_header.dart';
import '../services/music_service.dart';
import '../models/song_model.dart';
import '../models/playlist_model.dart';
import 'create_playlist_screen.dart';
import 'playlist_detail_screen.dart';

class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final musicService = Provider.of<MusicService>(context);
    final playlists = musicService.playlists;
    final likedSongs = musicService.likedSongs;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.bottomRight,
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main Header
              const MainHeader(),

              // Header: PLAYLISTS + Add button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PLAYLISTS',
                      style: AppTypography.labelLg.copyWith(
                        color: AppColors.primaryContainer,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        final result = await Navigator.push<Map<String, dynamic>>(
                          context,
                          SmoothPageRoute(page: const CreatePlaylistScreen()),
                        );
                        if (result != null) {
                          final name = result['name'] as String? ?? 'Untitled';
                          final description = result['description'] as String? ?? '';
                          final coverPath = result['coverPath'] as String?;
                          final songIds = result['songIds'] as List<String>? ?? [];

                          if (context.mounted) {
                            try {
                              await Provider.of<MusicService>(context, listen: false).createPlaylist(
                                name,
                                description,
                                coverPath,
                                songIds,
                              );
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')))
                                );
                              }
                            }
                          }
                        }
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryContainer.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: AppColors.primaryContainer,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Playlist list
              Expanded(
                child: ListView.builder(
                  physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
                  cacheExtent: 500,
                  padding: EdgeInsets.only(left: 16, right: 16, bottom: 120 + MediaQuery.of(context).viewPadding.bottom),
                  itemCount: playlists.length + 1, // Liked Songs + Custom Playlists
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      // Liked Songs
                      return _buildLikedSongsTile(context, likedSongs);
                    } else {
                      // Custom Playlist
                      final playlist = playlists[index - 1];
                      return _buildPlaylistTile(context, playlist, musicService);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLikedSongsTile(BuildContext context, List<SongModel> likedSongs) {
    final int trackCount = likedSongs.length;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          SmoothPageRoute(
            page: PlaylistDetailScreen(
              playlistId: 'liked',
              playlistName: 'Liked Songs',
              isLikedPlaylist: true,
              tracks: likedSongs,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.transparent,
        ),
        child: Row(
          children: [
            // Icon / Cover art
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite,
                color: AppColors.primaryContainer,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            // Name & track count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Liked Songs',
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$trackCount ${trackCount == 1 ? 'track' : 'tracks'}',
                    style: AppTypography.labelLg.copyWith(
                      color: AppColors.tertiary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.onSurfaceVariant,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistTile(BuildContext context, PlaylistModel playlist, MusicService musicService) {
    final int trackCount = playlist.songIds.length;

    return GestureDetector(
      onTap: () {
        // Resolve tracks list
        final songsMap = {for (var s in musicService.allSongs) s.id: s};
        final playlistTracks = playlist.songIds
            .map((id) => songsMap[id])
            .whereType<SongModel>()
            .toList();

        Navigator.push(
          context,
          SmoothPageRoute(
            page: PlaylistDetailScreen(
              playlistId: playlist.id,
              playlistName: playlist.name,
              coverPath: playlist.coverPath,
              isLikedPlaylist: false,
              tracks: playlistTracks,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.transparent,
        ),
        child: Row(
          children: [
            // Cover Art Image or Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: playlist.coverPath != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(playlist.coverPath!),
                        fit: BoxFit.cover,
                        width: 44,
                        height: 44,
                      ),
                    )
                  : const Icon(
                      Icons.music_note_rounded,
                      color: AppColors.primary,
                      size: 22,
                    ),
            ),
            const SizedBox(width: 16),
            // Name & track count
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    style: AppTypography.bodyLg.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$trackCount ${trackCount == 1 ? 'track' : 'tracks'}',
                    style: AppTypography.labelLg.copyWith(
                      color: AppColors.tertiary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.onSurfaceVariant,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
