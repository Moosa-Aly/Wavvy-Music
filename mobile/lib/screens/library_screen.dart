import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/page_transitions.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/main_header.dart';
import '../widgets/luxury_loader.dart';
import 'scanning_screen.dart';
import '../services/music_service.dart';
import '../models/song_model.dart';
import '../services/auth_service.dart';
import '../services/audio_player_service.dart';
import '../theme/responsive_utils.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/confirm_dialog.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      // Rebuild when the tab index changes so the reload button updates
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MusicService>(
      builder: (context, musicService, child) {
        final localSongs = musicService.localSongs;
        final driveSongs = musicService.driveSongs;
        final bool isOnDriveTab = _tabController.index == 1;

        return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: AppColors.background,
        floatingActionButton: Padding(
          padding: EdgeInsets.only(bottom: 120 + MediaQuery.of(context).viewPadding.bottom),
          child: FloatingActionButton.extended(
            heroTag: 'scan_library_fab',
            onPressed: () {
              Navigator.push(
                context,
                SmoothPageRoute(page: ScanningScreen(isRescan: true, scanType: isOnDriveTab ? 'drive' : 'local')),
              );
            },
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: Colors.white,
            elevation: 4,
            icon: Icon(isOnDriveTab ? Icons.sync : Icons.sync_rounded),
            label: Text(
              isOnDriveTab ? 'Sync Drive' : 'Scan Library',
              style: AppTypography.labelLg.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        body: Stack(
      children: [
        WavvyBackground(
          glowAlignment: Alignment.bottomLeft,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main Header
              const MainHeader(),
              
              // Header Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Library',
                          style: AppTypography.displayLg.copyWith(
                            color: Colors.white,
                            fontSize: ResponsiveUtils.scale(context, 40.0),
                            letterSpacing: -1.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: isOnDriveTab ? 'Sync Google Drive' : 'Scan Local Library',
                          onPressed: () {
                            Navigator.push(
                              context,
                              SmoothPageRoute(page: ScanningScreen(isRescan: true, scanType: isOnDriveTab ? 'drive' : 'local')),
                            );
                          },
                          icon: Icon(Icons.refresh_rounded, size: ResponsiveUtils.scale(context, 20.0)),
                          color: AppColors.primaryContainer,
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Upload to Drive',
                          onPressed: () async {
                            final ms = Provider.of<MusicService>(context, listen: false);
                            if (ms.isUploadingToDrive) return; // prevent double tap
                            try {
                              await ms.uploadLocalSongsToDrive();
                            } catch (e) {
                              if (context.mounted) {
                                showGlowingToast(context, '$e', isSuccess: false);
                              }
                            }
                          },
                          icon: Icon(Icons.cloud_upload, size: ResponsiveUtils.scale(context, 20.0)),
                          color: AppColors.primaryContainer,
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Sync Drive',
                          onPressed: () {
                            Navigator.push(
                              context,
                              SmoothPageRoute(page: const ScanningScreen(isRescan: true, scanType: 'drive')),
                            );
                          },
                          icon: Icon(Icons.sync, size: ResponsiveUtils.scale(context, 20.0)),
                          color: AppColors.primaryContainer,
                        ),
                      ],
                    )
                  ],
                ),
              ),

              // Tab Bar
              TabBar(
                controller: _tabController,
                isScrollable: true,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorColor: AppColors.primaryContainer,
                indicatorWeight: 2,
                labelColor: AppColors.primaryContainer,
                unselectedLabelColor: AppColors.onSurfaceVariant,
                labelStyle: AppTypography.labelLg.copyWith(fontWeight: FontWeight.bold, fontSize: ResponsiveUtils.scale(context, 14.0)),
                unselectedLabelStyle: AppTypography.labelLg.copyWith(fontSize: ResponsiveUtils.scale(context, 14.0)),
                tabs: [
                  Tab(text: 'Local Tracks (${localSongs.length})'),
                  Tab(text: 'Google Drive (${driveSongs.length})'),
                ],
              ),
              const SizedBox(height: 16),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTrackList(localSongs, context, isLocal: true),
                    _buildDriveTab(driveSongs, context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

    // ── Upload Progress Overlay ──
    if (musicService.isUploadingToDrive)
      Positioned(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 90,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh.withOpacity(0.45),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: musicService.uploadStatusText == 'Completed'
                      ? Colors.greenAccent.withOpacity(0.3)
                      : AppColors.primaryContainer.withOpacity(0.2),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                        child: musicService.uploadStatusText == 'Completed'
                            ? Icon(Icons.check_circle_rounded, key: const ValueKey('done'), color: Colors.greenAccent, size: 22)
                            : SizedBox(
                                key: const ValueKey('loading'),
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primaryContainer,
                                  value: null,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          musicService.uploadStatusText == 'Completed'
                              ? 'Upload Completed'
                              : musicService.uploadStatusText,
                          style: AppTypography.labelLg.copyWith(
                            color: musicService.uploadStatusText == 'Completed'
                                ? Colors.greenAccent
                                : Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        '${(musicService.uploadProgress * 100).toInt()}%',
                        style: AppTypography.labelLg.copyWith(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: musicService.uploadProgress,
                      minHeight: 4,
                      backgroundColor: Colors.white.withOpacity(0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        musicService.uploadStatusText == 'Completed'
                            ? Colors.greenAccent
                            : AppColors.primaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
  ],
),
  );
      },
    );
  }

  Widget _buildDriveTab(List<SongModel> songs, BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    
    if (authService.firebaseUser == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.surfaceVariant),
            const SizedBox(height: 16),
            Text(
              'Google Drive not connected',
              style: AppTypography.titleMd,
            ),
            const SizedBox(height: 8),
            Text(
              'Login to Google Drive to sync your music',
              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                await authService.loginWithGoogle();
              },
              icon: const Icon(Icons.login),
              label: const Text('Login to Sync'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryContainer,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }
    
    return _buildTrackList(songs, context, isLocal: false);
  }

  Widget _buildTrackList(List<SongModel> songs, BuildContext context, {bool isLocal = true}) {
    final musicService = Provider.of<MusicService>(context);

    if (songs.isEmpty) {
      if (musicService.isScanning) {
        return const ShimmerListBuilder(
          itemCount: 8,
          child: ShimmerSongCard(),
        );
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLocal ? Icons.music_off_rounded : Icons.cloud_off_rounded,
                size: 64,
                color: AppColors.surfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'No tracks found.',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isLocal
                    ? 'Scan your device storage to add audio files to your library.'
                    : 'Sync audio files from your Google Drive storage.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    SmoothPageRoute(
                      page: ScanningScreen(
                        isRescan: true,
                        scanType: isLocal ? 'local' : 'drive',
                      ),
                    ),
                  );
                },
                icon: Icon(isLocal ? Icons.refresh_rounded : Icons.sync, size: 20),
                label: Text(
                  isLocal ? 'Scan Your Device' : 'Sync Google Drive',
                  style: AppTypography.labelLg.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
      cacheExtent: 500,
      padding: EdgeInsets.only(left: 16, right: 16, bottom: 160 + MediaQuery.of(context).viewPadding.bottom),
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final song = songs[index];
        return _buildTrackItem(song, songs, index, context);
      },
    );
  }

  Widget _buildTrackItem(SongModel song, List<SongModel> contextSongs, int index, BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final bool isPlaying = audioService.currentTrack?.id == song.id;

    return GestureDetector(
      onTap: () {
        audioService.playTrack(song, contextSongs, index);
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
          boxShadow: isPlaying ? [
            BoxShadow(
              color: AppColors.primaryContainer.withValues(alpha: 0.1),
              blurRadius: 16,
              spreadRadius: 2,
            )
          ] : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Album Art / Music Icon Square
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: ResponsiveUtils.scale(context, 52.0),
              height: ResponsiveUtils.scale(context, 52.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppColors.primaryContainer,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    AppColors.primaryContainer,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryContainer.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: song.artworkBytes != null
                  ? Image.memory(song.artworkBytes!, fit: BoxFit.cover)
                  : const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 26,
                    ),
            ),
          ),
          const SizedBox(width: 16),
          // Text Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  song.title,
                  style: AppTypography.titleMd.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: ResponsiveUtils.scale(context, 16.0),
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: ResponsiveUtils.scale(context, 6.0)),
                Text(
                  song.artist,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.primaryContainer,
                    fontWeight: FontWeight.w600,
                    fontSize: ResponsiveUtils.scale(context, 13.0),
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Actions
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (song.source == SongSource.googleDrive && !song.isDownloaded)
                Provider.of<MusicService>(context).downloadingSongIds.contains(song.id)
                    ? const LuxuryLoader(size: 36)
                    : GestureDetector(
                        onTap: () async {
                          try {
                            await Provider.of<MusicService>(context, listen: false).downloadDriveSong(song);
                            if (context.mounted) {
                              showGlowingToast(context, 'Downloaded ${song.title}');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              showGlowingToast(context, 'Failed to download: ${e.toString()}', isSuccess: false);
                            }
                          }
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryContainer.withValues(alpha: 0.2),
                          ),
                          child: const Icon(
                            Icons.download_rounded,
                            color: AppColors.primaryContainer,
                            size: 20,
                          ),
                        ),
                      )
              else ...[
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: ResponsiveUtils.scale(context, 10.0),
                    vertical: ResponsiveUtils.scale(context, 4.0),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.primaryContainer.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    song.formattedDuration != '--:--' ? song.formattedDuration : song.formattedSize,
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.primaryContainer.withValues(alpha: 0.8),
                      fontSize: ResponsiveUtils.scale(context, 10.0),
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => _EditMetadataDialog(song: song),
                    );
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.05),
                    ),
                    child: const Icon(
                      Icons.more_horiz,
                      color: AppColors.onSurfaceVariant,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ],
          )
        ],
      ),
      ),
    );
  }
}

class _EditMetadataDialog extends StatefulWidget {
  final SongModel song;
  const _EditMetadataDialog({required this.song});

  @override
  State<_EditMetadataDialog> createState() => _EditMetadataDialogState();
}

class _EditMetadataDialogState extends State<_EditMetadataDialog> {
  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late TextEditingController _genreController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.song.title);
    _artistController = TextEditingController(text: widget.song.artist == 'Unknown Artist' ? '' : widget.song.artist);
    _genreController = TextEditingController(text: widget.song.genre == 'Unknown' ? '' : widget.song.genre ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _genreController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0, bottom: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Edit details', style: AppTypography.titleMd.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text(
                                widget.song.artist.isNotEmpty ? widget.song.artist : 'Unknown Artist',
                                style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppColors.onSurfaceVariant),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildTextField('Title', _titleController),
                    const SizedBox(height: 16),
                    _buildTextField('Artist', _artistController),
                    const SizedBox(height: 16),
                    _buildTextField('Genre', _genreController, placeholder: 'e.g. Jazz'),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 24.0, top: 16.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: Colors.white.withOpacity(0.1)),
                          ),
                        ),
                        child: Text('Cancel', style: AppTypography.labelLg.copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          Provider.of<MusicService>(context, listen: false).updateSongMetadata(
                            widget.song.id,
                            title: _titleController.text.trim().isEmpty ? 'Unknown Title' : _titleController.text.trim(),
                            artist: _artistController.text.trim().isEmpty ? 'Unknown Artist' : _artistController.text.trim(),
                            genre: _genreController.text.trim().isEmpty ? 'Unknown' : _genreController.text.trim(),
                          );
                          Navigator.pop(context);
                        },
                        child: Text('Save', style: AppTypography.labelLg.copyWith(fontWeight: FontWeight.bold, color: Colors.black)),
                      ),
                    ),
                  ],
                ),
                if (widget.song.source == SongSource.local || widget.song.isDownloaded) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () async {
                        final bool isDownload = widget.song.isDownloaded && widget.song.driveFileId != null;
                        final confirmed = await ConfirmDialog.show(
                          context,
                          title: isDownload ? 'Delete Download?' : 'Remove from Library?',
                          message: isDownload
                              ? 'This will delete the downloaded audio file "${widget.song.title}" from your device.'
                              : 'This will remove "${widget.song.title}" from your Wavvy library. Your original audio file will not be deleted.',
                          confirmText: isDownload ? 'Delete' : 'Remove',
                          confirmColor: AppColors.error,
                        );

                        if (confirmed == true && context.mounted) {
                          await Provider.of<MusicService>(context, listen: false).deleteLocalSong(widget.song.id);
                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                        }
                      },
                      icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 20),
                      label: Text(
                        (widget.song.isDownloaded && widget.song.driveFileId != null) ? 'Delete Download' : 'Remove from Library',
                        style: AppTypography.labelLg.copyWith(color: AppColors.error),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppColors.error.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {String? placeholder}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant.withValues(alpha: 0.5)),
            filled: true,
            fillColor: AppColors.surfaceContainerHighest,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }
}

void showGlowingToast(BuildContext context, String message, {bool isSuccess = true}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: AppColors.surfaceContainerHigh,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.only(bottom: 100, left: 16, right: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
      ),
      content: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ],
            ),
            child: Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: AppTypography.labelLg.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}
