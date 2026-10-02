import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
import 'artist_details_screen.dart';
import 'search_screen.dart';
import 'scanning_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  @override
  bool get wantKeepAlive => true;

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    // Defer entry animation slightly to allow heavy initial layout to breathe
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _animationController.forward();
      }
    });

    // Precache static genre images sequentially to avoid staggering the UI thread
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final images = [
        'assets/genres/pop.jpg',
        'assets/genres/jazz.jpg',
        'assets/genres/acoustic.jpg',
        'assets/genres/electronic.jpg',
        'assets/genres/rock.jpg',
        'assets/genres/hiphop.jpg',
      ];
      for (var img in images) {
        if (!mounted) return;
        await precacheImage(AssetImage(img), context);
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Animate elements to slide up and fade in for a luxury feel
  Widget _buildAnimatedItem({required int index, required Widget child}) {
    // Each index delays the start by 100ms (0.07 fraction roughly for 1400ms duration)
    final double start = (index * 0.08).clamp(0.0, 1.0);
    final double end = (start + 0.5).clamp(0.0, 1.0);
    
    final animation = CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15), // Subtle slide up
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    // Fine-grained reactivity using Selectors instead of a full Consumer
    final isInitialized = context.select<MusicService, bool>((s) => s.isInitialized);
    final genres = context.select<MusicService, List<MapEntry<String, int>>>((s) => s.topGenres);
    final topArtists = context.select<MusicService, List<Map<String, dynamic>>>((s) => s.topOfflineArtists);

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
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // 1. Dynamic Greeting Header
                      SliverPadding(
                        padding: const EdgeInsets.only(top: 20, bottom: 24, left: 24, right: 24),
                        sliver: SliverToBoxAdapter(
                          child: _buildAnimatedItem(
                            index: 0,
                            child: _buildDynamicHeader(context),
                          ),
                        ),
                      ),

                      // If not initialized, show nothing to avoid flash
                      if (!isInitialized)
                        const SliverToBoxAdapter(child: SizedBox(height: 200))
                      else ...[
                        // 2. Browse by Genre
                        SliverToBoxAdapter(
                          child: _buildAnimatedItem(
                            index: 1,
                            child: Padding(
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
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        if (genres.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            sliver: SliverToBoxAdapter(
                              child: _buildAnimatedItem(
                                index: 2,
                                child: _buildScanPrompt(
                                  'No genres found yet',
                                  'Scan your library to discover genres.',
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            sliver: _buildGenreGridSliver(context, genres, startIndex: 2),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),

                        // 3. Top Offline Artists
                        if (topArtists.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                            sliver: SliverToBoxAdapter(
                              child: _buildAnimatedItem(
                                index: 8,
                                child: _buildScanPrompt(
                                  'No artists found yet',
                                  'Scan your library to see your top artists.',
                                ),
                              ),
                            ),
                          )
                        else ...[
                          SliverToBoxAdapter(
                            child: _buildAnimatedItem(
                              index: 8, // Fixed index after genres
                              child: Padding(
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
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 10)),
                          SliverToBoxAdapter(
                            child: _buildAnimatedItem(
                              index: 9,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: _buildArtistChips(context, topArtists),
                              ),
                            ),
                          ),
                        ],
                      ],
                      
                      const SliverToBoxAdapter(child: SizedBox(height: 160)), // Base padding for mini-player
                      SliverToBoxAdapter(child: SizedBox(height: MediaQuery.of(context).viewPadding.bottom)), // Padding for system nav
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicHeader(BuildContext context) {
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

  /// Helpful prompt shown on the home screen when genre or artist caches
  /// are empty. Points the user at the library scan flow instead of leaving
  /// them staring at empty sections after a completed scan.
  Widget _buildScanPrompt(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF131110),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF2C221F),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.library_music_outlined,
            size: 32,
            color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTypography.titleLg.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 20),
          _buildScanButton(),
        ],
      ),
    );
  }

  Widget _buildScanButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        onPressed: () {
          AppHaptics.lightImpact(context);
          Navigator.push(
            context,
            SmoothPageRoute(
              page: const ScanningScreen(isRescan: true, scanType: 'local'),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Scan Library'),
      ),
    );
  }

  Widget _buildGenreGridSliver(BuildContext context, List<MapEntry<String, int>> localGenres, {required int startIndex}) {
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

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.5, // much wider and shorter
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final genreInfo = fixedGenres[index];
          final genreName = genreInfo['name'] as String;
          final count = genreCounts[genreName.toLowerCase()] ?? 0;

          return _buildAnimatedItem(
            index: startIndex + index,
            child: GenreCard(
              genreName: genreName,
              trackCount: count > 0 ? count : null,
              gradientColors: genreInfo['colors'] as List<Color>,
              thumbnailAsset: genreInfo['image'] as String,
              onTap: () {
                AppHaptics.lightImpact(context);
                Navigator.push(
                  context,
                  SmoothPageRoute(
                    page: GenreDetailsScreen(
                      genreName: genreName,
                      trackCount: count,
                      thumbnailAsset: genreInfo['image'] as String,
                    ),
                  ),
                );
              },
            ),
          );
        },
        childCount: 6,
      ),
    );
  }

  Widget _buildArtistChips(BuildContext context, List<Map<String, dynamic>> artists) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: artists.map((artist) {
        return ArtistChip(
          artistName: artist['name'] as String,
          trackCount: artist['trackCount'] as int,
          onTap: () {
            AppHaptics.lightImpact(context);
            Navigator.push(
              context,
              SmoothPageRoute(
                page: ArtistDetailsScreen(
                  artistName: artist['name'] as String,
                  trackCount: artist['trackCount'] as int,
                ),
              ),
            );
          },
        );
      }).toList(),
    );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
