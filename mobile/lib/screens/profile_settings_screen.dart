import '../utils/logger.dart';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import '../services/auth_service.dart';
import '../services/music_service.dart';
import '../services/settings_service.dart';
import '../services/audio_player_service.dart';
import '../models/user_profile.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive_utils.dart';
import '../utils/page_transitions.dart';
import '../widgets/glass_bottom_sheet.dart';
import 'wavvy_settings_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../main.dart';
import '../widgets/wavvy_background.dart';
import '../utils/system_ui_helper.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  int _driveUsage = 0;
  int _driveLimit = 0;
  bool _isFetchingDrive = false;
  bool _isDriveConnecting = false;
  bool _isLoggingOut = false;

  // Batch 2 Fix 4: Use ValueNotifier to avoid rebuilding the entire widget
  // tree when the profile image loads. Only the avatar circle subscribes.
  final ValueNotifier<ImageProvider?> _profileImageNotifier = ValueNotifier<ImageProvider?>(null);

  @override
  void initState() {
    super.initState();
    // Batch 2 Fix 2: Precache the logo asset so it's ready when _buildLogoBranding paints
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(const AssetImage('assets/images/logo.png'), context);
    });
    // Defer all data loading until the route transition animation completes.
    // Calling setState() during the entry animation causes jitter because it
    // triggers layout recalculation mid-transition.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route?.animation != null) {
        // Wait for the push animation to fully complete before loading data
        void statusListener(AnimationStatus status) {
          if (status == AnimationStatus.completed) {
            route!.animation!.removeStatusListener(statusListener);
            if (mounted) _initData();
          }
        }
        if (route!.animation!.isCompleted) {
          // Already completed (e.g., no animation), load immediately
          _initData();
        } else {
          route.animation!.addStatusListener(statusListener);
        }
      } else {
        // Fallback: let the transition settle before loading
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _initData();
        });
      }
    });
  }

  @override
  void dispose() {
    _profileImageNotifier.dispose();
    super.dispose();
  }

  void _initData() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userProfile = authService.userProfileModel;
    if (userProfile != null && userProfile.photoURL != null) {
      if (userProfile.photoURL!.startsWith('file://')) {
        _profileImageNotifier.value = FileImage(File(userProfile.photoURL!.replaceFirst('file://', '')));
      } else {
        _profileImageNotifier.value = CachedNetworkImageProvider(userProfile.photoURL!.replaceAll('=s96-c', '=s400-c'));
      }
      // No setState() needed — the ValueListenableBuilder on the avatar handles it
    }

    _fetchDriveData();
  }

  Future<void> _fetchDriveData() async {
    final musicService = Provider.of<MusicService>(context, listen: false);
    setState(() => _isFetchingDrive = true);
    try {
      final quota = await musicService.fetchDriveStorage();
      setState(() {
        _driveUsage = int.tryParse(quota['usage'] ?? '0') ?? 0;
        _driveLimit = int.tryParse(quota['limit'] ?? '0') ?? 0;
      });
    } catch (e) {
      appLogger.e('Error fetching drive data: $e');
    } finally {
      setState(() => _isFetchingDrive = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Batch 2 Fix 1: Hoist all context.select() calls into the parent build()
    // method. Previously each section builder independently called 3–4 selectors,
    // causing redundant listener overhead and re-evaluation.
    final firebaseUser = context.select<AuthService, User?>((s) => s.firebaseUser);
    final hasSkippedAuth = context.select<AuthService, bool>((s) => s.hasSkippedAuth);
    final isGoogleConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);
    final userProfile = context.select<AuthService, UserProfile?>((s) => s.userProfileModel);
    final isGuest = firebaseUser == null || hasSkippedAuth || !isGoogleConnected;

    // Batch 2 Fix 3: Cache scale factor once per build instead of calling
    // ResponsiveUtils.scale() 20+ times (each call does MediaQuery.sizeOf lookup).
    final double scaleFactor = ResponsiveUtils.scaleFactor(context);
    final bool isSmall = ResponsiveUtils.isSmallPhone(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Stack(
            children: [
            CustomScrollView(
              physics: const BouncingScrollPhysics(decelerationRate: ScrollDecelerationRate.fast),
              cacheExtent: 500,
              slivers: [
                _buildAppBar(context),
                SliverPadding(
                  padding: EdgeInsets.only(left: 20.0, right: 20.0, top: 32.0, bottom: 48.0 + MediaQuery.of(context).viewPadding.bottom),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildHeader(isGuest: isGuest),
                      const SizedBox(height: 32),
                      _buildUserInfo(
                        context,
                        userProfile: userProfile,
                        firebaseUser: firebaseUser,
                        isGuest: isGuest,
                        scaleFactor: scaleFactor,
                        isSmall: isSmall,
                      ),
                      const SizedBox(height: 32),
                      // Batch 2 Fix 5: Wrap below-fold sections in RepaintBoundary
                      // to isolate them from scroll-driven repaints.
                      RepaintBoundary(
                        child: _buildCloudStorage(
                          context,
                          userProfile: userProfile,
                          firebaseUser: firebaseUser,
                          isGuest: isGuest,
                          isSmall: isSmall,
                          scaleFactor: scaleFactor,
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (!isGuest) ...[
                        RepaintBoundary(
                          child: _buildCloudSync(context, scaleFactor: scaleFactor, isSmall: isSmall),
                        ),
                        const SizedBox(height: 32),
                      ],
                      RepaintBoundary(
                        child: _buildActiveSessions(context, scaleFactor: scaleFactor, isSmall: isSmall),
                      ),
                      const SizedBox(height: 48),
                      _buildLogoBranding(),
                    ]),
                  ),
                ),
              ],
            ),

            // Batch 2 Fix 9: Simplified connecting overlay — uses a plain
            // semi-transparent color fill instead of a full-screen BackdropFilter
            // that re-blurs the entire widget tree every frame.
            if (_isDriveConnecting)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.7),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(color: AppColors.primaryContainer),
                        const SizedBox(height: 16),
                        Text(
                          'Loading Profile...',
                          style: AppTypography.titleMd.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Batch 4 Fix 3: Fade-to-black overlay during logout to prevent any
            // flash of the logged-out profile screen in the background.
            if (_isLoggingOut)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.85),
                ),
              ),
          ],
        ),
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
        'Profile',
        style: AppTypography.headlineLgMobile.copyWith(
          color: AppColors.primaryContainer,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          fontSize: 24,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert, color: AppColors.onSurface),
          tooltip: 'Settings',
          onPressed: () {
            Navigator.push(
              context,
              SmoothPageRoute(page: const WavvySettingsScreen(openedFromProfile: true)),
            );
          },
        ),
      ],
      flexibleSpace: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.9),
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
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

  // Batch 2 Fix 1: Accept pre-computed values from parent build() instead of
  // independently calling 3 context.select() calls that duplicate parent selectors.
  Widget _buildHeader({required bool isGuest}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PROFILE SETTINGS',
          style: AppTypography.labelSm.copyWith(
            color: AppColors.primaryContainer,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isGuest
              ? 'You\'re browsing as a guest. Sign in with Google to sync.'
              : 'Your profile is synced from your Google account.',
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  // Batch 2 Fix 1: Accept pre-computed values from parent build().
  // Batch 2 Fix 3: Use pre-cached scaleFactor instead of calling ResponsiveUtils.scale() repeatedly.
  // Batch 2 Fix 4: Avatar uses ValueListenableBuilder for targeted rebuilds.
  // Batch 2 Fix 8: Shadow container wrapped in RepaintBoundary.
  Widget _buildUserInfo(
    BuildContext context, {
    required UserProfile? userProfile,
    required User? firebaseUser,
    required bool isGuest,
    required double scaleFactor,
    required bool isSmall,
  }) {
    final displayName = isGuest
        ? 'Guest'
        : (userProfile?.displayName ?? firebaseUser?.displayName ?? 'Google Account');
    final email = isGuest
        ? 'Gmail not connected'
        : (userProfile?.email ?? firebaseUser?.email ?? 'Not connected');

    final double paddingValue = isSmall ? 16.0 : 24.0;
    // Pre-compute scaled values once using the cached scaleFactor
    final double avatarSize = 128.0 * scaleFactor;
    final double iconSize = 64.0 * scaleFactor;
    final double nameSize = 22.0 * scaleFactor;
    final double emailIconSize = 14.0 * scaleFactor;
    final double emailFontSize = 14.0 * scaleFactor;
    final double badgePadH = 12.0 * scaleFactor;
    final double badgePadV = 6.0 * scaleFactor;
    final double badgeIconSize = 12.0 * scaleFactor;
    final double badgeFontSize = 10.0 * scaleFactor;

    return Container(
      padding: EdgeInsets.all(paddingValue),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          // Batch 2 Fix 4: Only the avatar rebuilds when the image loads
          // via ValueListenableBuilder, not the entire widget tree.
          // Batch 2 Fix 8: RepaintBoundary isolates the shadow from scroll repaints.
          RepaintBoundary(
            child: ValueListenableBuilder<ImageProvider?>(
              valueListenable: _profileImageNotifier,
              builder: (context, imageProvider, _) {
                return Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceContainerHighest,
                    border: Border.all(
                      color: AppColors.outlineVariant.withValues(alpha: 0.3),
                      width: 1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black45,
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                    image: imageProvider != null
                        ? DecorationImage(
                            image: imageProvider,
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: imageProvider == null
                      ? Icon(
                          Icons.person,
                          size: iconSize,
                          color: AppColors.onSurfaceVariant,
                        )
                      : null,
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            displayName,
            style: AppTypography.titleLg.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: nameSize,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isGuest ? Icons.person_off : Icons.mail_outline, size: emailIconSize, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  email,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: emailFontSize,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: badgePadH,
              vertical: badgePadV,
            ),
            decoration: BoxDecoration(
              color: isGuest
                  ? Colors.white.withValues(alpha: 0.05)
                  : AppColors.primaryContainer.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isGuest
                    ? Colors.white.withValues(alpha: 0.1)
                    : AppColors.primaryContainer.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isGuest ? Icons.person_outline : Icons.verified_user,
                  size: badgeIconSize,
                  color: isGuest ? AppColors.onSurfaceVariant : AppColors.primaryContainer,
                ),
                const SizedBox(width: 6),
                Text(
                  isGuest ? 'GUEST MODE' : 'SYNCED FROM GOOGLE ACCOUNT',
                  style: AppTypography.labelSm.copyWith(
                    color: isGuest ? AppColors.onSurfaceVariant : AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: badgeFontSize,
                    letterSpacing: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Batch 2 Fix 1: Accept pre-computed values from parent build().
  // Batch 2 Fix 3: Use pre-cached scaleFactor.
  // Batch 2 Fix 8: Wrap shadow containers in RepaintBoundary.
  Widget _buildCloudStorage(
    BuildContext context, {
    required UserProfile? userProfile,
    required User? firebaseUser,
    required bool isGuest,
    required bool isSmall,
    required double scaleFactor,
  }) {
    final double paddingValue = isSmall ? 16.0 : 24.0;
    // isScanning is legitimately needed here as a separate selector since
    // it comes from MusicService, not AuthService — keep this one.
    final isScanning = context.select<MusicService, bool>((s) => s.isScanning);
    final email = userProfile?.email ?? 'Not connected';

    // Convert bytes to GB
    final usageGb = _driveLimit > 0 ? (_driveUsage / (1024 * 1024 * 1024)).toStringAsFixed(2) : '0.00';
    final limitGb = _driveLimit > 0 ? (_driveLimit / (1024 * 1024 * 1024)).toStringAsFixed(2) : '15.00';
    final progress = _driveLimit > 0 ? (_driveUsage / _driveLimit).clamp(0.0, 1.0) : 0.0;

    // Pre-compute scaled values
    final double iconSize16 = 16.0 * scaleFactor;
    final double gapSize8 = 8.0 * scaleFactor;
    final double fontSize13 = 13.0 * scaleFactor;
    final double padH10 = 10.0 * scaleFactor;
    final double padV4 = 4.0 * scaleFactor;
    final double fontSize11 = 11.0 * scaleFactor;
    final double gapHeight12 = 12.0 * scaleFactor;
    final double barHeight8 = 8.0 * scaleFactor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Cloud Storage', 'Manage your Google Drive connection and sync status.'),
        const SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(paddingValue),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: isGuest
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A1A),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                          ),
                          child: const Icon(Icons.cloud_off, color: Colors.white54, size: 28),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Not connected',
                                style: AppTypography.titleMd.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                isGuest && firebaseUser != null ? 'Connect your Gmail account' : 'Sign in to sync your music',
                                style: AppTypography.bodyMd.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showConnectGoogleSheet(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        icon: const Icon(Icons.link),
                        label: Text(
                          'CONNECT TO GOOGLE DRIVE',
                          style: AppTypography.labelSm.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Batch 2 Fix 8: Isolate boxShadow from scroll repaints
                        RepaintBoundary(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                  blurStyle: BlurStyle.inner,
                                )
                              ],
                            ),
                            child: const Icon(Icons.cloud, color: Colors.white, size: 28), // Simplified icon
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                email,
                                style: AppTypography.titleMd.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                'Connected via Google Drive',
                                style: AppTypography.bodyMd.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Divider(color: Colors.white10, height: 1),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.pie_chart_rounded, size: iconSize16, color: AppColors.primaryContainer),
                            SizedBox(width: gapSize8),
                            Text(
                              'Storage',
                              style: AppTypography.labelLg.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: fontSize13,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: padH10,
                            vertical: padV4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.primaryContainer.withValues(alpha: 0.2)),
                          ),
                          child: Text(
                            '$usageGb / $limitGb GB',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: fontSize11,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: gapHeight12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: barHeight8,
                        backgroundColor: const Color(0xFF1A1A1A),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryContainer),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.schedule, size: 18, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Text(
                          isScanning ? 'Syncing...' : 'Last synced: Just now',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  // Batch 2 Fix 3: Accept pre-cached isSmall/scaleFactor.
  // SettingsService and MusicService selectors are kept here since they are
  // distinct providers that aren't hoisted to build().
  Widget _buildCloudSync(BuildContext context, {required double scaleFactor, required bool isSmall}) {
    final autoUpload = context.select<SettingsService, bool>((s) => s.autoUpload);
    final syncFrequency = context.select<SettingsService, String>((s) => s.syncFrequency);
    final isScanning = context.select<MusicService, bool>((s) => s.isScanning);
    final settings = context.read<SettingsService>();
    final music = context.read<MusicService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Cloud Sync', 'Control how your library syncs with Google Drive.'),
        const SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(isSmall ? 16.0 : 24.0),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Auto-upload new tracks',
                      style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                    ),
                  ),
                  Switch(
                    value: autoUpload,
                    onChanged: (val) => settings.setAutoUpload(val),
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primaryContainer,
                    inactiveTrackColor: AppColors.surfaceVariant,
                    inactiveThumbColor: Colors.white,
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0),
                child: Divider(color: Colors.white10, height: 1),
              ),
              _buildSyncFrequencyDropdown(context, syncFrequency, (val) => settings.setSyncFrequency(val)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: (_isFetchingDrive || isScanning)
                      ? null
                      : () async {
                          try {
                            await music.scanGoogleDrive();
                            await _fetchDriveData();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Found ${music.driveSongs.length} tracks in Drive'),
                                  backgroundColor: AppColors.primaryContainer,
                                  behavior: SnackBarBehavior.floating,
                                  margin: const EdgeInsets.only(bottom: 100, left: 16, right: 16),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Sync failed. Please check your connection.'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                  icon: (_isFetchingDrive || isScanning)
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryContainer),
                        )
                      : const Icon(Icons.sync, size: 18),
                  label: Text(
                    isScanning ? 'SYNCING...' : 'SYNC NOW',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.primaryContainer,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.1),
                    side: BorderSide(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    foregroundColor: AppColors.primaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSyncFrequencyDropdown(BuildContext context, String selectedValue, ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sync Frequency', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface)),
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
                  return ['Manual only', 'Daily (12 PM UTC)', 'Weekly (12 PM UTC)'].map((option) {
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
                          if (isSelected) const Icon(Icons.check, color: AppColors.primaryContainer, size: 18),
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
                        selectedValue.contains(' (') ? selectedValue.substring(0, selectedValue.indexOf(' (')) : selectedValue,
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

  Widget _buildSectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleLg.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.bodyMd.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // Batch 2 Fix 3: Accept pre-cached isSmall/scaleFactor.
  Widget _buildActiveSessions(BuildContext context, {required double scaleFactor, required bool isSmall}) {
    final double paddingValue = isSmall ? 16.0 : 24.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Active Sessions', 'Devices currently logged into your Wavvy account.'),
        const SizedBox(height: 16),
        Container(
          padding: EdgeInsets.all(paddingValue),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: isSmall 
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildActiveSessionInfo(context, scaleFactor: scaleFactor),
                    const SizedBox(height: 16),
                    _buildActiveSessionLogOutButton(context, scaleFactor: scaleFactor),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: _buildActiveSessionInfo(context, scaleFactor: scaleFactor)),
                    const SizedBox(width: 12),
                    _buildActiveSessionLogOutButton(context, scaleFactor: scaleFactor),
                  ],
                ),
        ),
      ],
    );
  }

  String _getDeviceName() {
    if (kIsWeb) return 'Web Browser';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android Device';
      case TargetPlatform.iOS:
        return 'iPhone';
      case TargetPlatform.macOS:
        return 'Mac';
      case TargetPlatform.windows:
        return 'Windows PC';
      case TargetPlatform.linux:
        return 'Linux Machine';
      default:
        return 'Unknown Device';
    }
  }

  IconData _getDeviceIcon() {
    if (kIsWeb) return Icons.language;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return Icons.phone_android;
      case TargetPlatform.iOS:
        return Icons.phone_iphone;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return Icons.computer;
      default:
        return Icons.devices;
    }
  }

  // Batch 2 Fix 3: Accept pre-cached scaleFactor.
  Widget _buildActiveSessionInfo(BuildContext context, {required double scaleFactor}) {
    return Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: Icon(_getDeviceIcon(), color: Colors.white),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          _getDeviceName(),
                          style: AppTypography.titleMd.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16.0 * scaleFactor,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            'CURRENT',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.primaryContainer,
                              fontSize: 10.0 * scaleFactor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.select<AuthService, String?>((s) => s.userProfileModel?.email) ?? 'No email is connected',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 14.0 * scaleFactor,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          );
  }

  // Batch 2 Fix 3: Accept pre-cached scaleFactor.
  Widget _buildActiveSessionLogOutButton(BuildContext context, {required double scaleFactor}) {
    return OutlinedButton(
      onPressed: () => _showLogoutSheet(context),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
        padding: EdgeInsets.symmetric(
            horizontal: 24.0 * scaleFactor, 
            vertical: 12.0 * scaleFactor
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Text(
        'LOG OUT',
        style: AppTypography.labelSm.copyWith(
          color: AppColors.primaryContainer,
          fontWeight: FontWeight.bold,
          fontSize: 12.0 * scaleFactor,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  /// Batch 4 Fix 5: Reusable helper that de-duplicates glass bottom sheet boilerplate,
  /// integrating spring physics, GPU-composited blur, and system UI restoration.
  Future<T?> _showGlassSheet<T>({
    required WidgetBuilder builder,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return GlassBottomSheet.show<T>(
      context: context,
      builder: builder,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
    );
  }

  void _showConnectGoogleSheet(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    bool isConnecting = false;

    _showGlassSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return PopScope(
            canPop: !isConnecting,
            child: GlassBottomSheet(
              title: 'Connect Google Account',
              icon: Icons.cloud_outlined,
              description: 'Sign in with your Google account to sync your music library to the cloud.',
              actions: [
                GlassButton(
                  title: isConnecting ? 'Connecting...' : 'Connect with Google',
                  icon: Icons.login_rounded,
                  isPrimary: true,
                  isLoading: isConnecting,
                  onPressed: () async {
                    if (isConnecting) return;
                    setSheetState(() => isConnecting = true);
                    Navigator.pop(sheetContext);
                    await authService.resetSkippedAuth();
                    if (context.mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        FadeThroughBlackPageRoute(page: const AuthGate()),
                        (route) => false,
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                Opacity(
                  opacity: isConnecting ? 0.4 : 1.0,
                  child: GlassButton(
                    title: 'Cancel',
                    icon: Icons.close,
                    isSecondary: true,
                    onPressed: () {
                      if (isConnecting) return;
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showLogoutSheet(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    bool isLoggingOut = false;

    _showGlassSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return PopScope(
            canPop: !isLoggingOut,
            child: GlassBottomSheet(
              title: isLoggingOut ? 'Logging Out...' : 'Log Out?',
              icon: isLoggingOut ? Icons.hourglass_top_rounded : Icons.logout_rounded,
              iconColor: Colors.redAccent,
              description: isLoggingOut
                  ? 'Clearing session and securing your music library...'
                  : 'You will be signed out of your Wavvy account on this device.',
              actions: [
                GlassButton(
                  title: isLoggingOut ? 'Logging Out...' : 'Log Out',
                  icon: Icons.exit_to_app,
                  isDestructive: true,
                  isLoading: isLoggingOut,
                  onPressed: () async {
                    if (isLoggingOut) return;
                    setSheetState(() => isLoggingOut = true);
                    if (mounted) {
                      setState(() => _isLoggingOut = true);
                    }

                    try {
                      await authService.logout();
                      if (context.mounted) {
                        try {
                          Provider.of<AudioPlayerService>(context, listen: false).pause();
                        } catch (_) {}
                        Navigator.of(context).pushAndRemoveUntil(
                          FadeThroughBlackPageRoute(
                            page: const AuthGate(),
                            duration: const Duration(milliseconds: 600),
                          ),
                          (route) => false,
                        );
                      }
                    } catch (e, stack) {
                      appLogger.e('Error during logout', error: e, stackTrace: stack);
                      if (mounted) {
                        setState(() => _isLoggingOut = false);
                      }
                      if (sheetContext.mounted) {
                        setSheetState(() => isLoggingOut = false);
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to log out: $e'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 12),
                Opacity(
                  opacity: isLoggingOut ? 0.4 : 1.0,
                  child: GlassButton(
                    title: 'Cancel',
                    icon: Icons.close,
                    isSecondary: true,
                    onPressed: () {
                      if (isLoggingOut) return;
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogoBranding() {
    return Opacity(
      opacity: 0.5,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 24,
            height: 24,
            color: AppColors.primaryContainer,
          ),
          const SizedBox(width: 8),
          Text(
            'Wavvy',
            style: AppTypography.headlineLgMobile.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}
