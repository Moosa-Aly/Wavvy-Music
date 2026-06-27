import 'dart:ui';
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
          top: true,
          bottom: false,
          child: Column(
            children: [
              // Fixed Main Header
              const MainHeader(),
              Expanded(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                    padding: const EdgeInsets.only(
                      top: 16,
                      bottom: 160,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Dynamic Hero Text
                        const _HeroSection(),
                        const SizedBox(height: 48),

                        // Recently Played Section
                        const _RecentlyPlayedSection(),
                        const SizedBox(height: 48),

                        // Featured Discovery Section
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            'FEATURED DISCOVERY',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onSurfaceVariant,
                              letterSpacing: 2.0,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const _FeaturedDiscoverySection(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection();

  @override
  Widget build(BuildContext context) {
    final currentTrack = context.select((AudioPlayerService p) => p.currentTrack);
    
    final String heroTitle = currentTrack != null
        ? 'Vibing to ${currentTrack.title}'
        : 'Nothing playing yet';
    final String heroSubtitle = currentTrack != null
        ? 'Enjoying ${currentTrack.artist} right now.'
        : 'Pick a track to start your session.';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SizedBox(
        height: 140,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
          ],
        ),
      ),
    );
  }
}

class _RecentlyPlayedSection extends StatelessWidget {
  const _RecentlyPlayedSection();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    if (!settings.recentlyPlayed) return const SizedBox.shrink();

    final recentTracks = context.select((AudioPlayerService p) => p.recentTracks);
    final currentTrackId = context.select((AudioPlayerService p) => p.currentTrack?.id);
    final isPlaying = context.select((AudioPlayerService p) => p.isPlaying);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'RECENTLY PLAYED',
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
              letterSpacing: 2.0,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(height: 24),

        if (recentTracks.isNotEmpty)
          SizedBox(
            height: 230,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
              child: ListView.separated(
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: recentTracks.length.clamp(0, 10),
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final track = recentTracks[index];
                  final bool isActive = currentTrackId == track.id;
                  final bool isPlayingThis = isActive && isPlaying;

                  return GestureDetector(
                    onTap: () {
                      AppHaptics.mediumImpact(context);
                      final player = context.read<AudioPlayerService>();
                      if (isActive) {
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
                      coverBytes: track.artworkBytes,
                    ),
                  );
                },
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SizedBox(
              width: double.infinity,
              height: 230,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.1),
                      Colors.white.withValues(alpha: 0.03),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 48,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No recently played songs',
                        style: AppTypography.titleMd.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FeaturedDiscoverySection extends StatelessWidget {
  const _FeaturedDiscoverySection();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: ListView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          children: [
            SmartPlaylistCard(
              title: 'Sunset Serenade',
              description: 'Unwind as the heat dissipates. Dynamically curated Jazz and Acoustic tracks.',
              imageUrl: 'assets/images/playlist_sunset.jpg',
              onTap: () {
                AppHaptics.mediumImpact(context);
                final player = context.read<AudioPlayerService>();
                final musicService = context.read<MusicService>();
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
                final player = context.read<AudioPlayerService>();
                final musicService = context.read<MusicService>();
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
    );
  }
}

void _playSmartPlaylist(
  BuildContext context,
  MusicService musicService,
  AudioPlayerService player,
  List<String> genreKeywords,
  String playlistName,
) {
  final matchedSongs = musicService.localSongs.where((song) {
    final genre = (song.genre ?? '').toLowerCase();
    return genreKeywords.any((keyword) => genre.contains(keyword));
  }).toList();

  if (matchedSongs.isNotEmpty) {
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
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Container(
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: const Color(0xFF131110).withValues(alpha: 0.98),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 24,
                  spreadRadius: -4,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.auto_awesome, color: AppColors.primaryContainer, size: 44),
                ),
                const SizedBox(height: 24),
                Text(
                  playlistName,
                  style: AppTypography.headlineLgMobile.copyWith(
                    color: Colors.white, 
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'No matching tracks found in your library. Add some ${genreKeywords.take(2).join(" or ")} music to enjoy this smart playlist!',
                  style: AppTypography.bodyLg.copyWith(color: Colors.white.withValues(alpha: 0.7), height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryContainer, AppColors.primary],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryContainer.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ]
                    ),
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                      ),
                      child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.2, fontSize: 16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
