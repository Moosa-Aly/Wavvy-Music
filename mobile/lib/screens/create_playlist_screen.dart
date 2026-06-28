import 'dart:io' show File;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../services/music_service.dart';
import '../models/song_model.dart';

class CreatePlaylistScreen extends StatefulWidget {
  const CreatePlaylistScreen({super.key});

  @override
  State<CreatePlaylistScreen> createState() => _CreatePlaylistScreenState();
}

class _CreatePlaylistScreenState extends State<CreatePlaylistScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  String? _coverPath;
  List<SongModel> _availableSongs = [];
  final Set<String> _selectedSongIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final music = Provider.of<MusicService>(context, listen: false);
      setState(() {
        _availableSongs = music.localSongs;
      });
    });
  }

  int get _selectedCount => _selectedSongIds.length;

  double get _estimatedSizeMB {
    double total = 0;
    for (final song in _availableSongs) {
      if (_selectedSongIds.contains(song.id)) {
        total += (song.fileSize ?? 0) / (1024 * 1024);
      }
    }
    return total;
  }

  String get _estimatedDuration {
    int totalMs = 0;
    for (final song in _availableSongs) {
      if (_selectedSongIds.contains(song.id)) {
        totalMs += song.durationMs ?? 210000; // default 3.5 min
      }
    }
    final duration = Duration(milliseconds: totalMs);
    final h = duration.inHours;
    final m = duration.inMinutes % 60;
    final s = duration.inSeconds % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: const Alignment(0, -0.6), // Top center
        child: SafeArea(
          bottom: false,
          child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.only(left: 8, right: 16, top: 16),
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

            // Content
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.only(left: 24, right: 24, top: 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title
                    Text(
                      'New Playlist',
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 36,
                        letterSpacing: -1.0,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Curate your local files into a seamless listening experience.',
                      style: AppTypography.bodyLg.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Playlist Image Picker Placeholder
                    Center(
                      child: GestureDetector(
                        onTap: () async {
                          final ImagePicker picker = ImagePicker();
                          final source = await showModalBottomSheet<ImageSource>(
                            context: context,
                            backgroundColor: AppColors.surfaceCard,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            builder: (context) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.photo_library_outlined, color: AppColors.primaryContainer),
                                    title: const Text('Pick from Gallery', style: TextStyle(color: AppColors.onSurface)),
                                    onTap: () => Navigator.pop(context, ImageSource.gallery),
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primaryContainer),
                                    title: const Text('Take a Photo', style: TextStyle(color: AppColors.onSurface)),
                                    onTap: () => Navigator.pop(context, ImageSource.camera),
                                  ),
                                ],
                              ),
                            ),
                          );

                          if (source != null) {
                            final XFile? image = await picker.pickImage(source: source);
                            if (image != null) {
                              setState(() {
                                _coverPath = image.path;
                              });
                            }
                          }
                        },
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.surfaceContainerHighest,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: _coverPath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.file(
                                    File(_coverPath!),
                                    width: 140,
                                    height: 140,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 40,
                                      color: AppColors.primaryContainer,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Add Cover',
                                      style: AppTypography.labelSm.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 32),

                    // Playlist Name Field
                    Text(
                      'PLAYLIST NAME',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.primaryContainer,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.surfaceContainerHighest,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _nameController,
                        style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
                        cursorColor: AppColors.primaryContainer,
                        decoration: InputDecoration(
                          hintText: 'E.g., Midnight Mirage',
                          hintStyle: AppTypography.bodyLg.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Description Field
                    Text(
                      'DESCRIPTION',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.primaryContainer,
                        letterSpacing: 2.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.surfaceContainerHighest,
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _descController,
                        style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
                        cursorColor: AppColors.primaryContainer,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'A mood, a vibe, a feeling...',
                          hintStyle: AppTypography.bodyLg.copyWith(
                            color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Collection Stats
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.surfaceContainerHighest,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'COLLECTION STATS',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.primaryContainer,
                              letterSpacing: 2.0,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildStatRow('Tracks Selected', '$_selectedCount',
                              _selectedCount > 0 ? AppColors.primaryContainer : AppColors.onSurfaceVariant),
                          const SizedBox(height: 12),
                          _buildStatRow('Total Duration', _estimatedDuration, AppColors.onSurface),
                          const SizedBox(height: 12),
                          _buildStatRow('Estimated Size', '${_estimatedSizeMB.toStringAsFixed(1)} MB', AppColors.onSurface),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Local Files Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Local Files',
                          style: AppTypography.titleMd.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${_availableSongs.length} AVAILABLE',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.primaryContainer,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                        ],
                      ),
                    ),
                  ),
                  
                  // Track selection list
                  if (_availableSongs.isEmpty)
                    SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32.0),
                          child: Text(
                            'No local songs available.',
                            style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                        final song = _availableSongs[index];
                        final bool isSelected = _selectedSongIds.contains(song.id);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedSongIds.remove(song.id);
                              } else {
                                _selectedSongIds.add(song.id);
                              }
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 2),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: isSelected
                                  ? AppColors.primaryContainer.withValues(alpha: 0.08)
                                  : Colors.transparent,
                            ),
                            child: Row(
                              children: [
                                // Add/check circle
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? AppColors.primaryContainer
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.primaryContainer
                                          : AppColors.surfaceContainerHighest,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    isSelected ? Icons.check : Icons.add,
                                    color: isSelected
                                        ? AppColors.onPrimaryContainer
                                        : AppColors.onSurfaceVariant,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Track icon
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryContainer.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.music_note_rounded,
                                    color: AppColors.primaryContainer,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Track info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        style: AppTypography.bodyLg.copyWith(
                                          color: AppColors.onSurface,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        song.artist,
                                        style: AppTypography.labelLg.copyWith(
                                          color: AppColors.tertiary,
                                          fontSize: 12,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  song.formattedSize,
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                          },
                          childCount: _availableSongs.length,
                        ),
                      ),
                    ),

                  SliverPadding(
                    padding: EdgeInsets.only(left: 24, right: 24, bottom: 40 + MediaQuery.of(context).viewPadding.bottom, top: 28),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: [
                          // Save Playlist Button
                          SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final name = _nameController.text.trim();
                          if (name.isEmpty) return;
                          Navigator.pop(context, {
                            'name': name,
                            'description': _descController.text.trim(),
                            'coverPath': _coverPath,
                            'songIds': _selectedSongIds.toList(),
                          });
                        },
                        icon: const Icon(Icons.save_outlined, color: AppColors.onPrimaryContainer),
                        label: Text(
                          'SAVE PLAYLIST',
                          style: AppTypography.labelLg.copyWith(
                            color: AppColors.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Cancel Button
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.surfaceContainerLow,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'CANCEL',
                          style: AppTypography.labelLg.copyWith(
                            color: AppColors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                    ),

                        ],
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

  Widget _buildStatRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: AppTypography.bodyLg.copyWith(
            color: valueColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
