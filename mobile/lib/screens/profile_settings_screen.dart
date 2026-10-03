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

  ImageProvider? _profileImageProvider;

  @override
  void initState() {
    super.initState();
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

  void _initData() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userProfile = authService.userProfileModel;
    if (userProfile != null && userProfile.photoURL != null) {
      if (userProfile.photoURL!.startsWith('file://')) {
        _profileImageProvider = FileImage(File(userProfile.photoURL!.replaceFirst('file://', '')));
      } else {
        _profileImageProvider = CachedNetworkImageProvider(userProfile.photoURL!.replaceAll('=s96-c', '=s400-c'));
      }
      setState(() {});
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
    final firebaseUser = context.select<AuthService, User?>((s) => s.firebaseUser);
    final hasSkippedAuth = context.select<AuthService, bool>((s) => s.hasSkippedAuth);
    final isGoogleConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);
    final isGuest = firebaseUser == null || hasSkippedAuth || !isGoogleConnected;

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
                      _buildHeader(),
                      const SizedBox(height: 32),
                      _buildUserInfo(context),
                      const SizedBox(height: 32),
                      _buildCloudStorage(context),
                      const SizedBox(height: 32),
                      if (!isGuest) ...[
                        _buildCloudSync(context),
                        const SizedBox(height: 32),
                      ],
                      _buildActiveSessions(context),
                      const SizedBox(height: 48),
                      _buildLogoBranding(),
                    ]),
                  ),
                ),
              ],
            ),

            if (_isDriveConnecting)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.6),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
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
          onPressed: () {
            Navigator.push(
              context,
              SmoothPageRoute(page: const WavvySettingsScreen()),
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

  Widget _buildHeader() {
    final firebaseUser = context.select<AuthService, User?>((s) => s.firebaseUser);
    final hasSkippedAuth = context.select<AuthService, bool>((s) => s.hasSkippedAuth);
    final isGoogleConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);
    final isGuest = firebaseUser == null || hasSkippedAuth || !isGoogleConnected;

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

  Widget _buildUserInfo(BuildContext context) {
    final userProfile = context.select<AuthService, UserProfile?>((s) => s.userProfileModel);
    final firebaseUser = context.select<AuthService, User?>((s) => s.firebaseUser);
    final hasSkippedAuth = context.select<AuthService, bool>((s) => s.hasSkippedAuth);
    final isGoogleConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);
    final isGuest = firebaseUser == null || hasSkippedAuth || !isGoogleConnected;

    final displayName = isGuest
        ? 'Guest'
        : (userProfile?.displayName ?? firebaseUser?.displayName ?? 'Google Account');
    final email = isGuest
        ? 'Gmail not connected'
        : (userProfile?.email ?? firebaseUser?.email ?? 'Not connected');

    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    return Container(
      padding: EdgeInsets.all(paddingValue),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: ResponsiveUtils.scale(context, 128.0),
            height: ResponsiveUtils.scale(context, 128.0),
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
              image: _profileImageProvider != null
                  ? DecorationImage(
                      image: _profileImageProvider!,
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _profileImageProvider == null
                ? Icon(
                    Icons.person,
                    size: ResponsiveUtils.scale(context, 64.0),
                    color: AppColors.onSurfaceVariant,
                  )
                : null,
          ),
          const SizedBox(height: 20),
          Text(
            displayName,
            style: AppTypography.titleLg.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: ResponsiveUtils.scale(context, 22.0),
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
              Icon(isGuest ? Icons.person_off : Icons.mail_outline, size: ResponsiveUtils.scale(context, 14.0), color: AppColors.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  email,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: ResponsiveUtils.scale(context, 14.0),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: ResponsiveUtils.scale(context, 12.0),
              vertical: ResponsiveUtils.scale(context, 6.0),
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
                  size: ResponsiveUtils.scale(context, 12.0),
                  color: isGuest ? AppColors.onSurfaceVariant : AppColors.primaryContainer,
                ),
                const SizedBox(width: 6),
                Text(
                  isGuest ? 'GUEST MODE' : 'SYNCED FROM GOOGLE ACCOUNT',
                  style: AppTypography.labelSm.copyWith(
                    color: isGuest ? AppColors.onSurfaceVariant : AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: ResponsiveUtils.scale(context, 10.0),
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

  Widget _buildCloudStorage(BuildContext context) {
    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    final userProfile = context.select<AuthService, UserProfile?>((s) => s.userProfileModel);
    final isScanning = context.select<MusicService, bool>((s) => s.isScanning);
    final firebaseUser = context.select<AuthService, User?>((s) => s.firebaseUser);
    final hasSkippedAuth = context.select<AuthService, bool>((s) => s.hasSkippedAuth);
    final isGoogleConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);
    final email = userProfile?.email ?? 'Not connected';
    final isGuest = firebaseUser == null || hasSkippedAuth || !isGoogleConnected;

    // Convert bytes to GB
    final usageGb = _driveLimit > 0 ? (_driveUsage / (1024 * 1024 * 1024)).toStringAsFixed(2) : '0.00';
    final limitGb = _driveLimit > 0 ? (_driveLimit / (1024 * 1024 * 1024)).toStringAsFixed(2) : '15.00';
    final progress = _driveLimit > 0 ? (_driveUsage / _driveLimit).clamp(0.0, 1.0) : 0.0;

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
                        Container(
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
                            Icon(Icons.pie_chart_rounded, size: ResponsiveUtils.scale(context, 16.0), color: AppColors.primaryContainer),
                            SizedBox(width: ResponsiveUtils.scale(context, 8.0)),
                            Text(
                              'Storage',
                              style: AppTypography.labelLg.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: ResponsiveUtils.scale(context, 13.0),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: ResponsiveUtils.scale(context, 10.0),
                            vertical: ResponsiveUtils.scale(context, 4.0),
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
                              fontSize: ResponsiveUtils.scale(context, 11.0),
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: ResponsiveUtils.scale(context, 12.0)),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: ResponsiveUtils.scale(context, 8.0),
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

  Widget _buildCloudSync(BuildContext context) {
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
          padding: EdgeInsets.all(ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0),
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

  Widget _buildActiveSessions(BuildContext context) {
    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    final bool isSmall = ResponsiveUtils.isSmallPhone(context);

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
                    _buildActiveSessionInfo(context),
                    const SizedBox(height: 16),
                    _buildActiveSessionLogOutButton(context),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: _buildActiveSessionInfo(context)),
                    const SizedBox(width: 12),
                    _buildActiveSessionLogOutButton(context),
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

  Widget _buildActiveSessionInfo(BuildContext context) {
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
                            fontSize: ResponsiveUtils.scale(context, 16.0),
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
                              fontSize: ResponsiveUtils.scale(context, 10.0),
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
                        fontSize: ResponsiveUtils.scale(context, 14.0),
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

  Widget _buildActiveSessionLogOutButton(BuildContext context) {
    return OutlinedButton(
      onPressed: () => _showLogoutSheet(context),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
        padding: EdgeInsets.symmetric(
            horizontal: ResponsiveUtils.scale(context, 24.0), 
            vertical: ResponsiveUtils.scale(context, 12.0)
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Text(
        'LOG OUT',
        style: AppTypography.labelSm.copyWith(
          color: AppColors.primaryContainer,
          fontWeight: FontWeight.bold,
          fontSize: ResponsiveUtils.scale(context, 12.0),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  void _showConnectGoogleSheet(BuildContext context) {
    FocusScope.of(context).unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => GlassBottomSheet(
        title: 'Connect Google Account',
        icon: Icons.cloud_outlined,
        description: 'Sign in with your Google account to sync your music library to the cloud.',
        actions: [
          GlassButton(
            title: 'Cancel',
            icon: Icons.close,
            onPressed: () => Navigator.pop(ctx),
            isDestructive: false,
          ),
          const SizedBox(height: 12),
          GlassButton(
            title: 'Connect with Google',
            icon: Icons.login_rounded,
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const AuthGate()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    ).then((_) {
      FocusScope.of(context).unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
      SystemUiHelper.setCustomImmersiveMode();
    });
  }

  void _showLogoutSheet(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    FocusScope.of(context).unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (ctx) => GlassBottomSheet(title: 'Log Out?',
        icon: Icons.logout_rounded,
        description: 'You will be signed out of your Wavvy account on this device.',
        actions: [
          GlassButton(title: 'Cancel',
            icon: Icons.close,
            onPressed: () => Navigator.pop(ctx),
            isDestructive: false,
          ),
          const SizedBox(height: 12),
          GlassButton(title: 'Log Out',
            icon: Icons.exit_to_app,
            onPressed: () async {
              Navigator.pop(ctx);
              await authService.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthGate()),
                  (route) => false,
                );
              }
            },
            isDestructive: true,
          ),
        ],
      ),
    ).then((_) {
      FocusScope.of(context).unfocus();
      SystemChannels.textInput.invokeMethod('TextInput.hide');
      SystemUiHelper.setCustomImmersiveMode();
    });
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
