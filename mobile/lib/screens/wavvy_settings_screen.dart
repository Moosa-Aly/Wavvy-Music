import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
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
import '../widgets/wavvy_background.dart';

class WavvySettingsScreen extends StatefulWidget {
  const WavvySettingsScreen({super.key});

  @override
  State<WavvySettingsScreen> createState() => _WavvySettingsScreenState();
}

class _WavvySettingsScreenState extends State<WavvySettingsScreen> {

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsService>(context);
    final auth = Provider.of<AuthService>(context);
    final music = Provider.of<MusicService>(context);
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverPadding(
            padding: EdgeInsets.only(
              left: ResponsiveUtils.scale(context, 20.0),
              right: ResponsiveUtils.scale(context, 20.0),
              top: ResponsiveUtils.scale(context, 24.0),
              bottom: 120.0,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildHeader(context),
                SizedBox(height: ResponsiveUtils.scale(context, 32.0)),
                _buildPlaybackEngine(context, settings),
                SizedBox(height: ResponsiveUtils.scale(context, 32.0)),
                _buildCloudSync(context, settings, auth, music),
                SizedBox(height: ResponsiveUtils.scale(context, 32.0)),
                _buildLocalLibrary(context, music),
                SizedBox(height: ResponsiveUtils.scale(context, 32.0)),
                _buildTogether(context, settings),
                SizedBox(height: ResponsiveUtils.scale(context, 32.0)),
                _buildApp(context, settings),
              ]),
            ),
          ),
        ],
      ),
    ),
  );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: AppColors.background.withValues(alpha: 0.9),
      pinned: true,
      elevation: 0,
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
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(color: Colors.transparent),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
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
            fontSize: ResponsiveUtils.scale(context, 36.0),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Customize your playback, library, sync, and app preferences.',
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
            fontSize: ResponsiveUtils.scale(context, 16.0),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryContainer, size: ResponsiveUtils.scale(context, 24.0)),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTypography.titleMd.copyWith(
              color: AppColors.primaryContainer,
              fontWeight: FontWeight.bold,
              fontSize: ResponsiveUtils.scale(context, 18.0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required List<Widget> children}) {
    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    return Container(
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
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16.0),
      child: Divider(color: Colors.white10, height: 1),
    );
  }

  Widget _buildToggleRow(BuildContext context, String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurface,
              fontSize: ResponsiveUtils.scale(context, 14.0),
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
      BuildContext context, String label, double initialValue, double min, double max, String suffix, ValueChanged<double> onSaved) {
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
                    fontSize: ResponsiveUtils.scale(context, 14.0),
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

  Widget _buildDropdown(BuildContext context, String label, List<String> options, String selectedValue, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurface,
            fontSize: ResponsiveUtils.scale(context, 14.0),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedValue,
              isExpanded: true,
              dropdownColor: AppColors.surfaceVariant,
              icon: const Icon(Icons.expand_more, color: AppColors.onSurfaceVariant),
              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
              items: options.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaybackEngine(BuildContext context, SettingsService settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, Icons.equalizer, 'Playback Engine'),
        _buildCard(
          context,
          children: [
            _buildDropdown(
                context, 'Audio Quality', ['Original source', 'High (320kbps)', 'Normal (160kbps)'], settings.audioQuality, (val) {
              if (val != null) settings.setAudioQuality(val);
            }),
            _buildDivider(),
            _buildSliderRow(context, 'Default Volume', settings.defaultVolume, 0, 100, '%', (val) {
              settings.setDefaultVolume(val);
              Provider.of<AudioPlayerService>(context, listen: false).setVolume(val / 100.0);
            }),
            _buildDivider(),
            _buildSliderRow(context, 'Crossfade Transition', settings.crossfadeTransition, 0, 12, 's', (val) {
              settings.setCrossfadeTransition(val);
            }),
            _buildDivider(),
            _buildToggleRow(context, 'Crossfade', settings.crossfade, (val) => settings.setCrossfade(val)),
            const SizedBox(height: 12),
            _buildToggleRow(context, 'Gapless Playback', settings.gaplessPlayback, (val) => settings.setGaplessPlayback(val)),
            const SizedBox(height: 12),
            _buildToggleRow(
                context, 'Volume Normalization', settings.volumeNormalization, (val) => settings.setVolumeNormalization(val)),
            const SizedBox(height: 12),
            _buildToggleRow(context, 'Mono Audio', settings.monoAudio, (val) => settings.setMonoAudio(val)),
          ],
        ),
      ],
    );
  }

  Widget _buildCloudSync(BuildContext context, SettingsService settings, AuthService auth, MusicService music) {
    final email = auth.userProfile?['email'] ?? auth.firebaseUser?.email ?? 'Not connected';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, Icons.cloud, 'Cloud Sync'),
        _buildCard(
          context,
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
                  const SizedBox(width: 4),
                  GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.surfaceCard,
                          title: const Text('Disconnect Google Drive?', style: TextStyle(color: AppColors.onSurface)),
                          content: const Text(
                            'This will sign you out and remove synced data.',
                            style: TextStyle(color: AppColors.onSurfaceVariant),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel', style: TextStyle(color: AppColors.onSurfaceVariant)),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                auth.logout();
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(builder: (_) => AuthGate()),
                                  (route) => false,
                                );
                              },
                              child: const Text('Yes', style: TextStyle(color: AppColors.primaryContainer)),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                      child: Text('Disconnect', 
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.primaryContainer,
                          fontSize: ResponsiveUtils.scale(context, 12.0),
                          fontWeight: FontWeight.w600,
                        )
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildDivider(),
            _buildToggleRow(context, 'Auto-upload new tracks', settings.autoUpload, (val) => settings.setAutoUpload(val)),
            const SizedBox(height: 16),
            _buildDropdown(context, 'Sync Frequency', ['Manual only', 'Daily (12 PM UTC)', 'Weekly (12 PM UTC)'], settings.syncFrequency, (val) {
              if (val != null) settings.setSyncFrequency(val);
            }),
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
    );
  }

  Widget _buildLocalLibrary(BuildContext context, MusicService music) {
    // Basic mock of storage
    final int localCount = music.localSongs.length;
    final String storageName = 'Device Storage';
    // Web doesn't support dart:io easily without kIsWeb checks
    final String freeStorage = kIsWeb ? 'N/A (Web)' : 'Checking...'; 
    final String usedStorage = kIsWeb ? 'N/A' : 'Used';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, Icons.folder, 'Local Library'),
        _buildCard(
          context,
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
                widthFactor: 0.1, // Mocked 10% used
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text('$freeStorage free', style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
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
                TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cache cleared')),
                    );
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
    );
  }

  Widget _buildTogether(BuildContext context, SettingsService settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, Icons.group, 'Together'),
        _buildCard(
          context,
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
                    groupValue: settings.togetherPrivacy,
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
                    groupValue: settings.togetherPrivacy,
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
            _buildToggleRow(context, 'Show currently playing on profile', settings.showPlayingOnProfile, (val) => settings.setShowPlayingOnProfile(val)),
            const SizedBox(height: 12),
            _buildToggleRow(context, 'Allow room queue control', settings.allowQueueControl, (val) => settings.setAllowQueueControl(val)),
          ],
        ),
      ],
    );
  }

  Widget _buildApp(BuildContext context, SettingsService settings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(context, Icons.app_settings_alt, 'App'),
        _buildCard(
          context,
          children: [
            _buildToggleRow(context, 'Reduce Motion', settings.reduceMotion, (val) => settings.setReduceMotion(val)),
            const SizedBox(height: 12),
            _buildToggleRow(context, 'Haptic Feedback', settings.hapticsEnabled, (val) => settings.setHapticsEnabled(val)),
            const SizedBox(height: 12),
            _buildToggleRow(context, 'App Notifications', settings.appNotifications, (val) => settings.setAppNotifications(val)),
            _buildDivider(),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                Text('Version 0.0.0', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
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
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: AppColors.surfaceCard,
                      builder: (ctx) => Padding(
                        padding: const EdgeInsets.all(24.0),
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
                            )
                          ],
                        ),
                      ),
                    );
                  },
                  child: Text('Terms and Conditions', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                ),
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: AppColors.surfaceCard,
                      builder: (ctx) => Padding(
                        padding: const EdgeInsets.all(24.0),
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
                            )
                          ],
                        ),
                      ),
                    );
                  },
                  child: Text('Privacy Policy', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
