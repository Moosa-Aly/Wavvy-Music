import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../services/music_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/main_header.dart';
import '../widgets/genre_card.dart';
import '../widgets/artist_chip.dart';
import '../utils/app_haptics.dart';
import '../utils/page_transitions.dart';
import '../theme/responsive_utils.dart';
import 'genre_details_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Genre gradient color presets for visual variety
  static const List<List<Color>> _genreGradients = [
    [Color(0xFFE65100), Color(0xFFFF8A65)], // Deep Orange
    [Color(0xFF4A148C), Color(0xFFCE93D8)], // Purple
    [Color(0xFF1B5E20), Color(0xFF81C784)], // Green
    [Color(0xFFB71C1C), Color(0xFFEF9A9A)], // Red
    [Color(0xFF0D47A1), Color(0xFF90CAF9)], // Blue
    [Color(0xFF880E4F), Color(0xFFF48FB1)], // Pink
    [Color(0xFF004D40), Color(0xFF80CBC4)], // Teal
    [Color(0xFFF57F17), Color(0xFFFFF176)], // Amber
    [Color(0xFF311B92), Color(0xFFB39DDB)], // Deep Purple
    [Color(0xFF01579B), Color(0xFF4FC3F7)], // Light Blue
  ];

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
              // Fixed Top App Bar
              const MainHeader(),
              Expanded(
                child: Consumer2<AudioPlayerService, MusicService>(
                  builder: (context, player, musicService, child) {
                    // Gather genre data from local songs
                    final genreMap = <String, int>{};
                    for (final song in musicService.localSongs) {
                      final genre = song.genre ?? 'Unknown';
                      if (genre.isNotEmpty && genre != 'Unknown') {
                        genreMap[genre] = (genreMap[genre] ?? 0) + 1;
                      }
                    }
                    final genres = genreMap.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value));

                    // Get top offline artists
                    final topArtists = musicService.getTopOfflineArtists();

                    return ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(
                          top: 20,
                          bottom: 160, // Padding for mini-player
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Dynamic Greeting Header
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: _buildDynamicHeader(context, player),
                            ),
                            const SizedBox(height: 24),

                            // 2. Browse by Genre
                            if (genres.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  'BROWSE BY GENRE',
                                  style: AppTypography.labelLg.copyWith(
                                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                                    letterSpacing: 3.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: _buildGenreGrid(context, genres),
                              ),
                              const SizedBox(height: 10),
                            ],

                            // 3. Top Offline Artists
                            if (topArtists.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  'YOUR TOP ARTISTS',
                                  style: AppTypography.labelLg.copyWith(
                                    color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                                    letterSpacing: 3.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: _buildArtistChips(context, topArtists, musicService, player),
                              ),
                            ],

                            // Empty state when no local songs
                            if (genres.isEmpty && topArtists.isEmpty) ...[
                              const SizedBox(height: 48),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.library_music_outlined,
                                      size: 64,
                                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.3),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'Your library is empty',
                                      style: AppTypography.titleLg.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Scan your device or sync Google Drive\nto discover your music.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodyMd.copyWith(
                                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicHeader(BuildContext context, AudioPlayerService player) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "What's your rhythm today?",
          style: AppTypography.headlineLgMobile.copyWith(
            color: Colors.white,
            height: 1.1,
            fontSize: 36.0,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () {
            Navigator.push(context, SmoothPageRoute(page: const SearchScreen()));
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: ResponsiveUtils.scale(context, 52.0),
            decoration: BoxDecoration(
              color: const Color(0xFF131110), // Extremely dark, slightly warm back surface
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF2C221F), // Very subtle, warm luxury border
                width: 1.2,
              ),
              boxShadow: [
                // Outer ambient glow
                BoxShadow(
                  color: const Color(0xFFFF5F1F).withValues(alpha: 0.03),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                // Inner drop shadow for depth
                const BoxShadow(
                  color: Colors.black54,
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Icon on the left
                Positioned(
                  left: 20,
                  child: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFFFFB59C), Color(0xFFFF5F1F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.search_rounded,
                      size: 22,
                      color: Colors.white,
                    ),
                  ),
                ),
                // Centered Text
                SizedBox(
                  width: double.infinity,
                  height: double.infinity,
                  child: Center(
                    child: Text(
                      'Artists, songs, or podcasts...',
                      style: AppTypography.bodyLg.copyWith(
                        color: const Color(0xFF888482),
                        fontWeight: FontWeight.w300,
                        letterSpacing: 0.3,
                        fontSize: ResponsiveUtils.scale(context, 14.0),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenreGrid(BuildContext context, List<MapEntry<String, int>> localGenres) {
    final Map<String, int> genreCounts = {for (var e in localGenres) e.key.toLowerCase(): e.value};
    
    final List<Map<String, dynamic>> fixedGenres = [
      {
        'name': 'Pop',
        'colors': [const Color(0xFFC84B1E), const Color(0xFFE86B3E)],
        'image': 'assets/genres/pop.jpg',
      },
      {
        'name': 'Jazz',
        'colors': [const Color(0xFF454F3F), const Color(0xFF555F4F)],
        'image': 'assets/genres/jazz.jpg',
      },
      {
        'name': 'Acoustic',
        'colors': [const Color(0xFF4A4A4A), const Color(0xFF5A5A5A)],
        'image': 'assets/genres/acoustic.jpg',
      },
      {
        'name': 'Electronic',
        'colors': [const Color(0xFF5A3019), const Color(0xFF6A4029)],
        'image': 'assets/genres/electronic.jpg',
      },
      {
        'name': 'Rock',
        'colors': [const Color(0xFF4A2525), const Color(0xFF5A3535)],
        'image': 'assets/genres/rock.jpg',
      },
      {
        'name': 'Hip-Hop',
        'colors': [const Color(0xFF1F3540), const Color(0xFF2F4550)],
        'image': 'assets/genres/hiphop.jpg',
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.1, // more square-ish
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemBuilder: (context, index) {
        final genreInfo = fixedGenres[index];
        final genreName = genreInfo['name'] as String;
        final count = genreCounts[genreName.toLowerCase()] ?? 0;

        return GenreCard(
          genreName: genreName,
          trackCount: count > 0 ? count : null,
          gradientColors: genreInfo['colors'] as List<Color>,
          thumbnailAsset: genreInfo['image'] as String,
          onTap: () {
            AppHaptics.lightImpact(context);
            Navigator.push(
              context,
              PageRouteBuilder(
                transitionDuration: const Duration(milliseconds: 400),
                reverseTransitionDuration: const Duration(milliseconds: 300),
                pageBuilder: (context, animation, secondaryAnimation) =>
                    GenreDetailsScreen(
                  genreName: genreName,
                  trackCount: count,
                ),
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  final curved = CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                    reverseCurve: Curves.easeInCubic,
                  );
                  return FadeTransition(
                    opacity: curved,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.05),
                        end: Offset.zero,
                      ).animate(curved),
                      child: child,
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildArtistChips(BuildContext context, List<Map<String, dynamic>> artists, MusicService musicService, AudioPlayerService player) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: artists.map((artist) {
        return ArtistChip(
          artistName: artist['name'] as String,
          trackCount: artist['trackCount'] as int,
          onTap: () {
            AppHaptics.lightImpact(context);
            // Play all tracks by this artist
            final artistName = artist['name'] as String;
            final artistTracks = musicService.localSongs
                .where((s) => s.artist.toLowerCase() == artistName.toLowerCase())
                .toList();
            if (artistTracks.isNotEmpty) {
              player.playTrack(artistTracks[0], artistTracks, 0);
            }
          },
        );
      }).toList(),
    );
  }
}
