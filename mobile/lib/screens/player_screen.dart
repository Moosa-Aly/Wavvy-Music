import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/vinyl_disc_card.dart';
import '../widgets/smart_playlist_card.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/desktop_vinyl_disc.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../services/audio_player_service.dart';
import '../services/music_service.dart';
import '../widgets/main_header.dart';
import '../utils/app_haptics.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: SafeArea(
          child: Consumer2<AudioPlayerService, MusicService>(
            builder: (context, player, musicService, child) {
              final settings = context.watch<SettingsService>();
              final currentTrack = player.currentTrack;
              final recentTracks = player.recentTracks;

              // Dynamic header text
              final String heroTitle = currentTrack != null
                  ? 'Vibing to ${currentTrack.title}'
                  : 'Nothing playing yet';
              final String heroSubtitle = currentTrack != null
                  ? 'Enjoying ${currentTrack.artist} right now.'
                  : 'Pick a track to start your session.';

              return SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: 0,
                  bottom: 120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main Header
                    const MainHeader(),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dynamic Hero Text
                          Text(
                            heroTitle,
                            style: AppTypography.displayLg.copyWith(
                              color: Colors.white,
                              fontSize: 36,
                              height: 1.1,
                              letterSpacing: -1.0,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            heroSubtitle,
                            style: AppTypography.bodyLg.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 48),

                          // Recently Played Section (dynamic)
                          if (settings.recentlyPlayed && recentTracks.isNotEmpty) ...[
                            Text(
                              'RECENTLY PLAYED',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.onSurfaceVariant,
                                letterSpacing: 2.0,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Horizontal list of recent tracks
                            SizedBox(
                              height: 230,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                itemCount: recentTracks.length.clamp(0, 10),
                                separatorBuilder: (_, __) => const SizedBox(width: 16),
                                itemBuilder: (context, index) {
                                  final track = recentTracks[index];
                                  final bool isActive = currentTrack?.id == track.id;
                                  final bool isPlayingThis = isActive && player.isPlaying;

                                  return GestureDetector(
                                    onTap: () {
                                      AppHaptics.mediumImpact(context);
                                      if (isPlayingThis) {
                                        player.togglePlayPause();
                                      } else {
                                        player.playTrack(track, recentTracks, index);
                                      }
                                    },
                                    child: VinylDiscCard(
                                      title: track.title,
                                      subtitle: track.artist,
                                      labelText: track.title,
                                      isActive: isActive,
                                      isPlaying: isPlayingThis,
                                    ),
                                  );
                                },
                              ),
                            ),
                            
                            const SizedBox(height: 48),
                          ],

                          // Featured Discovery Section (functional smart playlists)
                          Text(
                            'FEATURED DISCOVERY',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onSurfaceVariant,
                              letterSpacing: 2.0,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            height: 220,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              children: [
                                SmartPlaylistCard(
                                  title: 'Sunset Serenade',
                                  description: 'Unwind as the heat dissipates. Dynamically curated Jazz and Acoustic tracks.',
                                  imageUrl: 'assets/images/playlist_sunset.jpg',
                                  onTap: () {
                                    AppHaptics.mediumImpact(context);
                                    _playSmartPlaylist(
                                      context,
                                      musicService,
                                      player,
                                      ['jazz', 'acoustic', 'chill', 'classical'],
                                      'Sunset Serenade',
                                    );
                                  },
                                ),
                                const SizedBox(width: 16),
                                SmartPlaylistCard(
                                  title: 'Linen & Lo-Fi',
                                  description: 'Ambient and Electronic.',
                                  imageUrl: 'assets/images/playlist_lofi.jpg',
                                  isSmall: true,
                                  isGrayscale: true,
                                  onTap: () {
                                    AppHaptics.mediumImpact(context);
                                    _playSmartPlaylist(
                                      context,
                                      musicService,
                                      player,
                                      ['lofi', 'lo-fi', 'electronic', 'ambient'],
                                      'Linen & Lo-Fi',
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _playSmartPlaylist(
    BuildContext context,
    MusicService musicService,
    AudioPlayerService player,
    List<String> genreKeywords,
    String playlistName,
  ) {
    // Filter local songs by genre keywords
    final matchedSongs = musicService.localSongs.where((song) {
      final genre = (song.genre ?? '').toLowerCase();
      return genreKeywords.any((keyword) => genre.contains(keyword));
    }).toList();

    if (matchedSongs.isNotEmpty) {
      // Shuffle for variety
      matchedSongs.shuffle();
      player.playTrack(matchedSongs[0], matchedSongs, 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Playing $playlistName · ${matchedSongs.length} tracks'),
          backgroundColor: AppColors.surfaceContainerHigh,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      // Show popup when no matching tracks found
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.auto_awesome, color: AppColors.primaryContainer, size: 40),
                ),
                const SizedBox(height: 20),
                Text(
                  playlistName,
                  style: AppTypography.titleLg.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'No matching tracks found in your library. Add some ${genreKeywords.take(2).join(" or ")} music to enjoy this smart playlist!',
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant, height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}
