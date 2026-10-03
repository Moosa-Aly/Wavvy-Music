import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/music_service.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../theme/responsive_utils.dart';
import '../widgets/wavvy_background.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final musicService = Provider.of<MusicService>(context);
    final allSongs = musicService.allSongs;
    
    final lowerQuery = _query.trim().toLowerCase();
    
    final filteredSongs = lowerQuery.isEmpty 
        ? <SongModel>[] 
        : allSongs.where((song) {
            final title = song.title.toLowerCase();
            final artist = song.artist.toLowerCase();
            final genre = (song.genre ?? '').toLowerCase();
            return title.contains(lowerQuery) || artist.contains(lowerQuery) || genre.contains(lowerQuery);
          }).toList();

    if (lowerQuery.isNotEmpty) {
      filteredSongs.sort((a, b) {
        final aTitle = a.title.toLowerCase();
        final bTitle = b.title.toLowerCase();
        final aArtist = a.artist.toLowerCase();
        final bArtist = b.artist.toLowerCase();

        // 1. Exact match on title
        if (aTitle == lowerQuery && bTitle != lowerQuery) return -1;
        if (bTitle == lowerQuery && aTitle != lowerQuery) return 1;

        // 2. Title Starts With
        final aStarts = aTitle.startsWith(lowerQuery);
        final bStarts = bTitle.startsWith(lowerQuery);
        if (aStarts && !bStarts) return -1;
        if (bStarts && !aStarts) return 1;

        // 3. Artist Starts With
        final aArtistStarts = aArtist.startsWith(lowerQuery);
        final bArtistStarts = bArtist.startsWith(lowerQuery);
        if (aArtistStarts && !bArtistStarts) return -1;
        if (bArtistStarts && !aArtistStarts) return 1;

        // 4. Alphabetical fallback
        return aTitle.compareTo(bTitle);
      });
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: SafeArea(
        child: Column(
          children: [
            // Header with Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurfaceVariant),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF2C221F), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF5F1F).withValues(alpha: 0.03),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 20),
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [Color(0xFFFFB59C), Color(0xFFFF5F1F)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ).createShader(bounds),
                            child: const Icon(Icons.search_rounded, size: 22, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              onChanged: (val) {
                                setState(() {
                                  _query = val;
                                });
                              },
                              style: AppTypography.bodyLg.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w400,
                              ),
                              cursorColor: AppColors.primaryContainer,
                              decoration: InputDecoration(
                                hintText: 'Artists, songs, or podcasts...',
                                hintStyle: AppTypography.bodyLg.copyWith(
                                  color: const Color(0xFF888482),
                                  fontWeight: FontWeight.w300,
                                  letterSpacing: 0.3,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                                isDense: true,
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close, color: Color(0xFF888482), size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                });
                              },
                            ),
                          const SizedBox(width: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Results
            Expanded(
              child: _query.isEmpty
                  ? Padding(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: Center(
                        child: Text(
                          'Type to search your library...',
                          style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    )
                  : filteredSongs.isEmpty
                      ? Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                          ),
                          child: Center(
                            child: Text(
                              'No results found for "$_query"',
                              style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
                          cacheExtent: 800,
                          padding: EdgeInsets.only(
                            left: 24, right: 24, top: 8,
                            bottom: 8 + MediaQuery.of(context).viewPadding.bottom + MediaQuery.of(context).viewInsets.bottom,
                          ),
                          itemCount: filteredSongs.length,
                          itemBuilder: (context, index) {
                            final song = filteredSongs[index];
                            return _buildTrackItem(song, filteredSongs, index, context);
                          },
                         ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  // Simplified Track Item
  Widget _buildTrackItem(SongModel song, List<SongModel> contextSongs, int index, BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final bool isPlaying = audioService.currentTrack?.id == song.id;

    return GestureDetector(
      onTap: () {
        if (song.isDownloaded || song.source == SongSource.local) {
          audioService.playTrack(song, contextSongs, index);
        } else {
          Provider.of<MusicService>(context, listen: false).downloadDriveSong(song);
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPlaying ? AppColors.primaryContainer.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.03),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: ResponsiveUtils.scale(context, 52.0),
              height: ResponsiveUtils.scale(context, 52.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.primaryContainer,
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryContainer],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    style: AppTypography.titleMd.copyWith(color: Colors.white, fontWeight: FontWeight.bold, fontSize: ResponsiveUtils.scale(context, 16.0)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: ResponsiveUtils.scale(context, 6.0)),
                  Text(
                    song.artist,
                    style: AppTypography.bodySm.copyWith(color: AppColors.primaryContainer, fontWeight: FontWeight.w600, fontSize: ResponsiveUtils.scale(context, 13.0), letterSpacing: 0.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
