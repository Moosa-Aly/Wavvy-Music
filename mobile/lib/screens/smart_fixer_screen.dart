import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/wavvy_background.dart';
import '../services/music_service.dart';
import '../services/smart_fixer_service.dart';
import '../models/song_model.dart';

class SmartFixerScreen extends StatefulWidget {
  final List<SongModel>? selectedSongs;

  const SmartFixerScreen({super.key, this.selectedSongs});

  @override
  State<SmartFixerScreen> createState() => _SmartFixerScreenState();
}

class _SmartFixerScreenState extends State<SmartFixerScreen> with TickerProviderStateMixin {
  late AnimationController _scanController;
  bool _hasStarted = false;
  bool _isComplete = false;
  final SmartFixerService _fixer = SmartFixerService();

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _fixer.addListener(_onFixerUpdate);
  }

  @override
  void dispose() {
    _fixer.removeListener(_onFixerUpdate);
    _fixer.dispose();
    _scanController.dispose();
    super.dispose();
  }

  void _onFixerUpdate() {
    if (mounted) setState(() {});
  }

  Future<void> _runFixer() async {
    final musicService = Provider.of<MusicService>(context, listen: false);

    final songs = widget.selectedSongs ?? musicService.localSongs.toList();
    final targets = songs.where((s) {
      return s.artist == 'Unknown Artist' || s.artist == '<unknown>' || s.title.contains(RegExp(r'^\d+[\s._]'));
    }).toList();

    if (targets.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No messy tracks found — library is already clean!')),
        );
        Navigator.pop(context);
      }
      return;
    }

    setState(() => _hasStarted = true);
    _scanController.stop();
    await _fixer.fixBatch(songs: targets, musicService: musicService);
    if (mounted) setState(() => _isComplete = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('Magic Clean', style: AppTypography.titleLg.copyWith(fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: WavvyBackground(
        child: SafeArea(
          child: _hasStarted
              ? _buildProgressView()
              : _buildStartView(),
        ),
      ),
    );
  }

  Widget _buildStartView() {
    final musicService = Provider.of<MusicService>(context, listen: false);
    final messyCount = musicService.localSongs.where((s) {
      return s.artist == 'Unknown Artist' || s.artist == '<unknown>' || s.title.contains(RegExp(r'^\d+[\s._]'));
    }).length;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RotationTransition(
              turns: _scanController,
              child: Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(colors: [AppColors.primary, AppColors.primaryContainer, AppColors.primary]),
                ),
                child: const Center(child: Icon(Icons.auto_fix_high_rounded, color: Colors.white, size: 48)),
              ),
            ),
            const SizedBox(height: 32),
            Text('Smart ID3 Tag Fixer', style: AppTypography.displayLg.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(
              'Fix missing metadata and cover art with one tap.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withOpacity(0.15)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '$messyCount messy tracks found',
                    style: AppTypography.bodyMd.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _runFixer,
                icon: const Icon(Icons.auto_fix_high),
                label: Text('Magic Clean${messyCount > 0 ? ' $messyCount Tracks' : ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressView() {
    final p = _fixer.currentProgress;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),

          // Progress ring
          SizedBox(
            width: 120, height: 120,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 120, height: 120,
                  child: CircularProgressIndicator(
                    value: p.step == FixerStep.done ? 1.0 : p.progress.clamp(0.05, 0.95),
                    strokeWidth: 6,
                    color: p.step == FixerStep.failed ? Colors.redAccent : AppColors.primary,
                    backgroundColor: AppColors.surfaceContainerHigh,
                  ),
                ),
                Icon(
                  p.step == FixerStep.done ? Icons.check_circle : p.step == FixerStep.failed ? Icons.error : Icons.auto_fix_high,
                  color: p.step == FixerStep.done ? Colors.greenAccent : p.step == FixerStep.failed ? Colors.redAccent : AppColors.primary,
                  size: 40,
                ),
              ],
            ),
          ),

          if (_isComplete) const SizedBox(height: 16),

          if (_isComplete)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _statChip('${_fixer.fixedCount} fixed', Colors.greenAccent),
                const SizedBox(width: 12),
                _statChip('${_fixer.failedCount} failed', Colors.redAccent),
              ],
            ),

          const SizedBox(height: 20),
          Text(p.statusText, textAlign: TextAlign.center, style: AppTypography.titleMd.copyWith(color: AppColors.onSurface)),

          if (p.error != null) ...[
            const SizedBox(height: 8),
            Text(p.error!, textAlign: TextAlign.center, style: AppTypography.bodyMd.copyWith(color: Colors.redAccent)),
          ],

          const SizedBox(height: 32),

          if (_isComplete) ...[
            if (_fixer.batchResults.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: _fixer.batchResults.length,
                  itemBuilder: (context, index) {
                    final r = _fixer.batchResults[index];
                    final success = r.step == FixerStep.done;
                    final coverBytes = r.result?['coverBytes'] as Uint8List?;
                    final oldTitle = r.result?['originalTitle'] ?? r.song?.title ?? '';
                    final newTitle = r.result?['title'] ?? oldTitle;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: success ? Colors.greenAccent.withOpacity(0.3) : Colors.redAccent.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          if (coverBytes != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(coverBytes, width: 40, height: 40, fit: BoxFit.cover),
                            )
                          else
                            Icon(success ? Icons.check_circle : Icons.cancel, color: success ? Colors.greenAccent : Colors.redAccent, size: 28),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  success ? newTitle : oldTitle,
                                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (success && oldTitle != newTitle)
                                  Text(
                                    oldTitle,
                                    style: AppTypography.labelMd.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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

            const SizedBox(height: 16),
            if (_fixer.failedCount > 0)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    final failedSongs = _fixer.batchResults
                        .where((r) => r.step == FixerStep.failed && r.song != null)
                        .map((r) => r.song!)
                        .toList();
                    setState(() {
                      _isComplete = false;
                      _fixer.clear();
                    });
                    _fixer.fixBatch(
                      songs: failedSongs,
                      musicService: Provider.of<MusicService>(context, listen: false),
                    ).then((_) {
                      if (mounted) setState(() => _isComplete = true);
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Retry Failed', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            if (_fixer.failedCount > 0) const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],

          if (!_isComplete) ...[
            const Spacer(),
            TextButton(
              onPressed: () {
                _fixer.cancel();
                Navigator.pop(context);
              },
              child: Text('Cancel', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(label, style: AppTypography.labelMd.copyWith(color: color, fontWeight: FontWeight.w600)),
    );
  }
}
