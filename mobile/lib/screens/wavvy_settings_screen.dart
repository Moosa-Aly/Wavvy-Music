import 'dart:ui';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive_utils.dart';
import '../services/auth_service.dart';
import '../services/music_service.dart';
import '../services/settings_service.dart';
import '../services/audio_player_service.dart';
import '../main.dart';
import 'profile_settings_screen.dart';
import 'smart_fixer_screen.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/glass_bottom_sheet.dart';

class WavvySettingsScreen extends StatefulWidget {
  const WavvySettingsScreen({super.key});

  @override
  State<WavvySettingsScreen> createState() => _WavvySettingsScreenState();
}

class _WavvySettingsScreenState extends State<WavvySettingsScreen> {
  // Day 3 Batch 6: hidden crash-boundary trigger for on-device verification.
  // Armed ONLY in builds compiled with `--dart-define=WAVVY_CRASH_TRIGGER=true`
  // (store builds omit the define, making this a no-op). 7 taps on the
  // version row fire one uncaught async error (PlatformDispatcher boundary)
  // then open a route whose build throws (FlutterError/framework boundary) —
  // CrashHandler must log both to wavvy_crash.log while the app keeps running.
  // Every tap AFTER the 7th opens the on-screen crash-log viewer, so the
  // persisted log can be verified on a device without adb/run-as access.
  static const bool _crashTriggerArmed = bool.fromEnvironment('WAVVY_CRASH_TRIGGER');
  bool _crashTriggerFired = false;
  int _versionTapCount = 0;
  DateTime? _lastVersionTapAt;

  void _handleVersionTap() {
    if (!_crashTriggerArmed) return;
    if (_crashTriggerFired) {
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const _CrashLogViewerScreen()));
      return;
    }
    final now = DateTime.now();
    if (_lastVersionTapAt == null || now.difference(_lastVersionTapAt!) > const Duration(seconds: 5)) {
      _versionTapCount = 0;
    }
    _lastVersionTapAt = now;
    _versionTapCount++;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(duration: const Duration(milliseconds: 400), content: Text('Crash trigger $_versionTapCount/7')),
    );
    if (_versionTapCount < 7) return;
    _versionTapCount = 0;
    _crashTriggerFired = true;
    // 1) Uncaught async error → PlatformDispatcher.instance.onError boundary.
    Future<void>.error(Exception('WAVVY_CRASH_TRIGGER: forced uncaught async error'));
    // 2) Framework (build-phase) error → FlutterError.onError boundary.
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const _CrashTriggerBuildErrorScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final scaleFactor = ResponsiveUtils.scaleFactor(context);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
          cacheExtent: 500,
          slivers: [
            _buildAppBar(context),
            SliverPadding(
              padding: EdgeInsets.only(
                left: 20.0 * scaleFactor,
                right: 20.0 * scaleFactor,
                top: 24.0 * scaleFactor,
                bottom: 120.0,
              ),
              sliver: SliverList.builder(
                itemCount: 13, // header, playback, sync, local, privacy, together, app + 6 spacers
                itemBuilder: (context, index) {
                  switch (index) {
                    case 0:
                      return _buildHeader(context, scaleFactor);
                    case 1:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 2:
                      return _buildPlaybackEngine(context, scaleFactor);
                    case 3:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 4:
                      return _buildCloudSync(context, scaleFactor);
                    case 5:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 6:
                      return _buildLocalLibrary(context, scaleFactor);
                    case 7:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 8:
                      return _buildPrivacy(context, scaleFactor);
                    case 9:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 10:
                      return _buildTogether(context, scaleFactor);
                    case 11:
                      return SizedBox(height: 32.0 * scaleFactor);
                    case 12:
                      return _buildApp(context, scaleFactor);
                    default:
                      return const SizedBox.shrink();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      pinned: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Settings',
        style: AppTypography.headlineLgMobile.copyWith(
          color: AppColors.primaryContainer,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          fontSize: 24.0,
        ),
      ),
      flexibleSpace: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.85),
                border: Border(
                  bottom: BorderSide(
                    color: AppColors.primaryContainer.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double scaleFactor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WAVVY SETTINGS',
          style: AppTypography.labelSm.copyWith(
            color: AppColors.primaryContainer,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Settings',
          style: AppTypography.displayLg.copyWith(
            color: AppColors.onSurface,
            fontSize: 36.0 * scaleFactor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Customize your playback, library, sync, and app preferences.',
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: 16.0 * scaleFactor,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, IconData icon, String title, double scaleFactor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryContainer, size: 24.0 * scaleFactor),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTypography.titleMd.copyWith(
              color: AppColors.primaryContainer,
              fontWeight: FontWeight.bold,
              fontSize: 18.0 * scaleFactor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required List<Widget> children, required double scaleFactor}) {
    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    return RepaintBoundary(
      child: Container(
        padding: EdgeInsets.all(paddingValue),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16.0),
      child: Divider(color: Colors.white10, height: 1),
    );
  }

  Widget _buildToggleRow(BuildContext context, String label, bool value, ValueChanged<bool> onChanged, double scaleFactor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurface,
              fontSize: 14.0 * scaleFactor,
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primaryContainer,
          inactiveTrackColor: AppColors.surfaceVariant,
          inactiveThumbColor: Colors.white,
        ),
      ],
    );
  }

  Widget _buildSliderRow(
      BuildContext context, String label, double initialValue, double min, double max, String suffix, ValueChanged<double> onSaved, double scaleFactor) {
    double localValue = initialValue;
    return StatefulBuilder(
      builder: (context, setState) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurface,
                    fontSize: 14.0 * scaleFactor,
                  ),
                ),
                Text(
                  '${localValue.toInt()}$suffix',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: AppColors.primaryContainer,
                inactiveTrackColor: AppColors.surfaceVariant,
                thumbColor: AppColors.primaryContainer,
                trackHeight: 4.0,
                overlayShape: SliderComponentShape.noOverlay,
              ),
              child: Slider(
                value: localValue,
                min: min,
                max: max,
                onChanged: (val) {
                  setState(() {
                    localValue = val;
                  });
                },
                onChangeEnd: onSaved,
              ),
            ),
            if (min == 0 && max == 12) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('0s', style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
                  Text('12s', style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
                ],
              ),
            ]
          ],
        );
      }
    );
  }

  Widget _buildLuxuryDropdown(
    BuildContext context,
    String label,
    List<String> options,
    String selectedValue,
    ValueChanged<String> onChanged,
    double scaleFactor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurface,
            fontSize: 14.0 * scaleFactor,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return Theme(
              data: Theme.of(context).copyWith(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                popupMenuTheme: PopupMenuThemeData(
                  color: AppColors.surfaceCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  elevation: 8,
                ),
              ),
              child: PopupMenuButton<String>(
                initialValue: selectedValue,
                onSelected: onChanged,
                offset: const Offset(0, 56),
                tooltip: '',
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                  maxWidth: constraints.maxWidth,
                ),
                itemBuilder: (context) {
                  return options.map((option) {
                    final isSelected = option == selectedValue;
                    return PopupMenuItem<String>(
                      value: option,
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            option,
                            style: AppTypography.bodyMd.copyWith(
                              color: isSelected ? AppColors.primaryContainer : AppColors.onSurface,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check, color: AppColors.primaryContainer, size: 18),
                        ],
                      ),
                    );
                  }).toList();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        selectedValue.contains(' (')
                            ? selectedValue.substring(0, selectedValue.indexOf(' ('))
                            : selectedValue,
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Icon(Icons.expand_more, color: AppColors.onSurfaceVariant, size: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }


  void _showTermsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          top: 24, left: 24, right: 24,
          bottom: MediaQuery.of(context).viewPadding.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Terms and Conditions', style: AppTypography.titleMd.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 16),
            const Text('These are the terms and conditions for using Wavvy Music. By using the app you agree to these terms.', style: TextStyle(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close', style: TextStyle(color: AppColors.primaryContainer)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          top: 24, left: 24, right: 24,
          bottom: MediaQuery.of(context).viewPadding.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Privacy Policy', style: AppTypography.titleMd.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 16),
            const Text('We value your privacy. We do not sell your personal data.', style: TextStyle(color: AppColors.onSurfaceVariant)),
            const SizedBox(height: 24),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close', style: TextStyle(color: AppColors.primaryContainer)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaybackEngine(BuildContext context, double scaleFactor) {
    return Selector<SettingsService, ({String quality, double volume, double crossfadeTransition, bool crossfade, bool gaplessPlayback, bool volumeNormalization, bool monoAudio})>(
      selector: (_, s) => (
        quality: s.audioQuality,
        volume: s.defaultVolume,
        crossfadeTransition: s.crossfadeTransition,
        crossfade: s.crossfade,
        gaplessPlayback: s.gaplessPlayback,
        volumeNormalization: s.volumeNormalization,
        monoAudio: s.monoAudio,
      ),
      builder: (context, data, _) {
        final settings = context.read<SettingsService>();
        return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.equalizer, 'Playback Engine', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  _buildLuxuryDropdown(
                    context,
                    'Audio Quality',
                    ['Original source', 'High (320kbps)', 'Normal (160kbps)', 'Low (96kbps)'],
                    data.quality,
                    (val) => settings.setAudioQuality(val),
                    scaleFactor,
                  ),
                  _buildDivider(),
                  _buildSliderRow(context, 'Default Volume', data.volume, 0, 100, '%', (val) {
                    settings.setDefaultVolume(val);
                    Provider.of<AudioPlayerService>(context, listen: false).setVolume(val / 100.0);
                  }, scaleFactor),
                  _buildDivider(),
                  _buildSliderRow(context, 'Crossfade Transition', data.crossfadeTransition, 0, 12, 's', (val) {
                    settings.setCrossfadeTransition(val);
                  }, scaleFactor),
                  _buildDivider(),
                  _buildToggleRow(context, 'Crossfade', data.crossfade, (val) => settings.setCrossfade(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(context, 'Gapless Playback', data.gaplessPlayback, (val) => settings.setGaplessPlayback(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(
                      context, 'Volume Normalization', data.volumeNormalization, (val) => settings.setVolumeNormalization(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(context, 'Mono Audio', data.monoAudio, (val) => settings.setMonoAudio(val), scaleFactor),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCloudSync(BuildContext context, double scaleFactor) {
    final email = context.select<AuthService, String>((a) => a.userProfileModel?.email ?? a.firebaseUser?.email ?? 'Not connected');
    final autoUpload = context.select<SettingsService, bool>((s) => s.autoUpload);
    final syncFrequency = context.select<SettingsService, String>((s) => s.syncFrequency);
    final settings = context.read<SettingsService>();
    final music = context.read<MusicService>();

    return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.cloud, 'Cloud Sync', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                      border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.cloud_sync, color: AppColors.background),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Google Drive',
                                  style: AppTypography.titleMd.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.bold)),
                              Text(email,
                                  style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),

                      ],
                    ),
                  ),
                  _buildDivider(),
                  _buildToggleRow(context, 'Auto-upload new tracks', settings.autoUpload, (val) => settings.setAutoUpload(val), scaleFactor),
                  const SizedBox(height: 16),
                  _buildLuxuryDropdown(
                    context,
                    'Sync Frequency',
                    ['Manual only', 'Daily (12 PM UTC)', 'Weekly (12 PM UTC)'],
                    settings.syncFrequency,
                    (val) => settings.setSyncFrequency(val),
                    scaleFactor,
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Syncing with Google Drive...')),
                        );
                        await music.scanGoogleDrive();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Found ${music.driveSongs.length} tracks in Drive')),
                          );
                        }
                        },
                        icon: const Icon(Icons.sync),
                        label: const Text('Sync Now'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurface,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
  }

  Widget _buildLocalLibrary(BuildContext context, double scaleFactor) {
    final music = context.read<MusicService>();
    final localCount = context.select<MusicService, int>((m) => m.localSongs.length);
    final totalBytes = context.select<MusicService, int>((m) => m.localLibrarySizeBytes);
    final String storageName = 'Device Storage';

    final double totalLibraryMB = totalBytes / (1024 * 1024);

    final String usedStorage = totalLibraryMB >= 1
        ? '${totalLibraryMB.toStringAsFixed(1)} MB'
        : '${(totalBytes / 1024).toStringAsFixed(0)} KB';
    final String freeStorage = localCount > 0 ? '$localCount tracks' : 'Empty';

    final double maxMb = totalLibraryMB > 0 ? totalLibraryMB * 2 : 100;
    double widthFactor = (totalLibraryMB / maxMb).clamp(0.0, 1.0);

    return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.folder, 'Local Library', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Device', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
                            Text('$localCount tracks', style: AppTypography.titleMd.copyWith(color: AppColors.onSurface)),
                          ],
                        ),
                        Text('Active', style: AppTypography.bodyMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(storageName, style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface)),
                      Text(usedStorage, style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 8,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: widthFactor,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(freeStorage, style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 8,
                    runSpacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Scanning local files...')),
                          );
                          await music.scanLocalFiles();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Found ${music.localSongs.length} local tracks')),
                            );
                          }
                        },
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Re-scan Library'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onSurface,
                          backgroundColor: AppColors.surfaceVariant,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SmartFixerScreen()),
                          );
                        },
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 18, color: AppColors.primary),
                        label: const Text('Magic Clean'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceVariant,
                          side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Clearing cache...')),
                          );
                          await music.clearCache();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Temporary files cleared successfully')),
                            );
                          }
                        },
                        icon: const Icon(Icons.delete, size: 18),
                        label: const Text('Clear Cache'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
  }

  Widget _buildPrivacy(BuildContext context, double scaleFactor) {
    return Selector<SettingsService, bool>(
      selector: (_, s) => s.recentlyPlayed,
      builder: (context, recentlyPlayed, _) {
        final settings = context.read<SettingsService>();
        return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.shield, 'Privacy', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  _buildToggleRow(context, 'Show Recently Played', recentlyPlayed, (val) => settings.setRecentlyPlayed(val), scaleFactor),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTogether(BuildContext context, double scaleFactor) {
    return Selector<SettingsService, ({String privacy, bool showPlaying, bool allowQueue})>(
      selector: (_, s) => (
        privacy: s.togetherPrivacy,
        showPlaying: s.showPlayingOnProfile,
        allowQueue: s.allowQueueControl,
      ),
      builder: (context, data, _) {
        final settings = context.read<SettingsService>();
        return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.group, 'Together', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  Theme(
                    data: Theme.of(context).copyWith(
                      unselectedWidgetColor: AppColors.onSurfaceVariant,
                    ),
                    child: Column(
                      children: [
                        RadioListTile<String>(
                          title: Text('Friends only', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface)),
                          value: 'Friends only',
                          groupValue: data.privacy,
                          activeColor: AppColors.primaryContainer,
                          contentPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onChanged: (val) {
                            if (val != null) settings.setTogetherPrivacy(val);
                          },
                        ),
                        RadioListTile<String>(
                          title: Text('Anyone with code', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface)),
                          value: 'Anyone with code',
                          groupValue: data.privacy,
                          activeColor: AppColors.primaryContainer,
                          contentPadding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          onChanged: (val) {
                            if (val != null) settings.setTogetherPrivacy(val);
                          },
                        ),
                      ],
                    ),
                  ),
                  _buildDivider(),
                  _buildToggleRow(context, 'Show currently playing on profile', data.showPlaying, (val) => settings.setShowPlayingOnProfile(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(context, 'Allow room queue control', data.allowQueue, (val) => settings.setAllowQueueControl(val), scaleFactor),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildApp(BuildContext context, double scaleFactor) {
    return Selector<SettingsService, ({bool reduceMotion, bool haptics, bool notifications})>(
      selector: (_, s) => (
        reduceMotion: s.reduceMotion,
        haptics: s.hapticsEnabled,
        notifications: s.appNotifications,
      ),
      builder: (context, data, _) {
        final settings = context.read<SettingsService>();
        return RepaintBoundary(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(context, Icons.app_settings_alt, 'App', scaleFactor),
              _buildCard(
                context,
                scaleFactor: scaleFactor,
                children: [
                  _buildToggleRow(context, 'Reduce Motion', data.reduceMotion, (val) => settings.setReduceMotion(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(context, 'Haptic Feedback', data.haptics, (val) => settings.setHapticsEnabled(val), scaleFactor),
                  const SizedBox(height: 12),
                  _buildToggleRow(context, 'App Notifications', data.notifications, (val) => settings.setAppNotifications(val), scaleFactor),
                  _buildDivider(),
                  Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      GestureDetector(
                        onTap: _handleVersionTap,
                        child: Text('Version 0.0.0', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()),
                          );
                        },
                        child: Text('Profile Settings', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                      GestureDetector(
                        onTap: () => _showTermsSheet(context),
                        child: Text('Terms and Conditions', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                      GestureDetector(
                        onTap: () => _showPrivacySheet(context),
                        child: Text('Privacy Policy', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Thrown during [build] by the Batch 6 crash trigger so the framework
/// (FlutterError.onError) boundary is exercised, not just the async one.
/// Only reachable in WAVVY_CRASH_TRIGGER builds.
class _CrashTriggerBuildErrorScreen extends StatelessWidget {
  const _CrashTriggerBuildErrorScreen();

  @override
  Widget build(BuildContext context) {
    throw Exception('WAVVY_CRASH_TRIGGER: forced widget-build (framework) error');
  }
}

/// On-screen tail of `wavvy_crash.log` so persistence can be verified on a
/// device without adb (release builds are not debuggable, so `run-as` is
/// unavailable). Only reachable in WAVVY_CRASH_TRIGGER builds after the
/// crash trigger has fired.
class _CrashLogViewerScreen extends StatefulWidget {
  const _CrashLogViewerScreen();

  @override
  State<_CrashLogViewerScreen> createState() => _CrashLogViewerScreenState();
}

class _CrashLogViewerScreenState extends State<_CrashLogViewerScreen> {
  String? _tail;
  int? _sizeBytes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}wavvy_crash.log');
      if (!await file.exists()) {
        setState(() => _error = 'wavvy_crash.log does not exist yet (no crash recorded)');
        return;
      }
      final size = await file.length();
      final lines = await file.readAsLines();
      setState(() {
        _sizeBytes = size;
        _tail = lines.length > 50 ? '... (${lines.length - 50} older lines)\n${lines.sublist(lines.length - 50).join('\n')}' : lines.join('\n');
      });
    } catch (e) {
      setState(() => _error = 'Failed to read crash log: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Crash Log Viewer')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'APP STILL RUNNING — both error boundaries held.',
              style: AppTypography.bodyMd.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _error != null
                  ? Text(_error!, style: AppTypography.bodyMd)
                  : _tail == null
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          child: Text(
                            'wavvy_crash.log (${_sizeBytes ?? 0} bytes, last 50 lines):\n\n$_tail',
                            style: AppTypography.bodySm.copyWith(fontFamily: 'monospace'),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
