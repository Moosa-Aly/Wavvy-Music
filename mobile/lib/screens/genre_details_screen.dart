import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../services/music_service.dart';
import '../services/audio_player_service.dart';
import '../utils/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/desktop_vinyl_disc.dart';
import '../widgets/wavvy_background.dart';

class GenreDetailsScreen extends StatefulWidget {
  final String genreName;
  final int? trackCount;
  final String? thumbnailAsset;

  const GenreDetailsScreen({
    super.key,
    required this.genreName,
    this.trackCount,
    this.thumbnailAsset,
  });

  @override
  State<GenreDetailsScreen> createState() => _GenreDetailsScreenState();
}

class _GenreDetailsScreenState extends State<GenreDetailsScreen> {
  late List<SongModel> _songs;

  @override
  void initState() {
    super.initState();
    final musicService = Provider.of<MusicService>(context, listen: false);
    _songs = musicService.getSongsByGenre(widget.genreName);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final discSize = math.min(screenWidth * 0.32, 140.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.only(left: 8.0, right: 16.0, top: 16.0),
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

            Expanded(
              child: CustomScrollView(
                slivers: [
                  // Hero Section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: discSize,
                            height: discSize,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: DesktopVinylDisc(
                                imageUrl: widget.thumbnailAsset,
                                isPlaying: false,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'GENRE',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.primaryContainer,
                                    letterSpacing: 2.0,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.genreName,
                                  style: AppTypography.displayLg.copyWith(
                                    color: AppColors.onSurface,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 32,
                                    letterSpacing: -1.0,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (widget.trackCount != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '${widget.trackCount} tracks',
                                    style: AppTypography.bodyLg.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 16),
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
                                    onPressed: _songs.isEmpty ? null : () {
                                      AppHaptics.lightImpact(context);
                                      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
                                      audioService.playTrack(_songs.first, _songs, 0);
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
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(999),
                                      ),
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

                  // Track List
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                    sliver: _songs.isEmpty
                        ? SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48.0),
                              child: Center(
                                child: Text(
                                  'No tracks found in this genre',
                                  style: AppTypography.bodyLg.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final song = _songs[index];
                                final isActive = index == 0;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 4),
                                  decoration: BoxDecoration(
                                    color: isActive ? AppColors.primaryContainer.withValues(alpha: 0.08) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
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
                                        song.title,
                                        style: AppTypography.bodyLg.copyWith(
                                          color: isActive ? AppColors.primary : AppColors.onSurface,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    subtitle: Text(
                                      song.artist,
                                      style: AppTypography.labelLg.copyWith(
                                        color: AppColors.tertiary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onTap: () {
                                      AppHaptics.lightImpact(context);
                                      final audioService = Provider.of<AudioPlayerService>(context, listen: false);
                                      audioService.playTrack(song, _songs, index);
                                    },
                                  ),
                                );
                              },
                              childCount: _songs.length,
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
}
