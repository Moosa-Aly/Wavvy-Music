import '../utils/logger.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../services/music_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive_utils.dart';
import '../utils/page_transitions.dart';
import 'wavvy_settings_screen.dart';
import '../main.dart';
import '../widgets/wavvy_background.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late TextEditingController _usernameController;
  late TextEditingController _displayNameController;
  late TextEditingController _bioController;

  int _driveUsage = 0;
  int _driveLimit = 0;
  bool _isFetchingDrive = false;

  bool _isSaving = false;
  String _saveButtonText = 'Save Changes';

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _displayNameController = TextEditingController();
    _bioController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initData();
    });
  }

  void _initData() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userProfile = authService.userProfile ?? {};
    _usernameController.text = userProfile['handle']?.toString() ?? '';
    _displayNameController.text = userProfile['display_name']?.toString() ?? '';
    _bioController.text = userProfile['bio']?.toString() ?? '';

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
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: LayoutBuilder(
        builder: (context, constraints) {
          double scale = 1.0;
          if (constraints.maxHeight < 800) {
            scale = constraints.maxHeight / 800;
          }
          if (constraints.maxWidth < 390) {
            double widthScale = constraints.maxWidth / 390;
            if (widthScale < scale) scale = widthScale;
          }
          if (scale < 0.85) scale = 0.85;

          return Transform.scale(
            scale: scale,
            alignment: Alignment.topCenter,
            child: Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    _buildAppBar(context),
                    SliverPadding(
                      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 32.0, bottom: 120.0),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _buildHeader(),
                          const SizedBox(height: 32),
                          _buildUserInfo(context),
                          const SizedBox(height: 32),
                          _buildCloudStorage(context),
                          const SizedBox(height: 32),
                          _buildPrivacy(),
                          const SizedBox(height: 32),
                          _buildActiveSessions(context),
                          const SizedBox(height: 32),
                          _buildShareStats(),
                          const SizedBox(height: 48),
                          _buildLogoBranding(),
                        ]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
      ),
    ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _buildSaveButton(),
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
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(color: Colors.transparent),
        ),
      ),
    );
  }

  Widget _buildHeader() {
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
          'Manage your public presence and listening preferences.',
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfo(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final userProfile = authService.userProfile ?? {};
    final photoURL = userProfile['photo_url'];

    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    return Container(
      padding: EdgeInsets.all(paddingValue),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          // Avatar + Change Photo
          Column(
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
                  image: photoURL != null 
                      ? DecorationImage(
                          image: NetworkImage(photoURL.toString().replaceAll('=s96-c', '=s400-c')),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: photoURL == null
                    ? Icon(
                        Icons.person,
                        size: ResponsiveUtils.scale(context, 64.0),
                        color: AppColors.onSurfaceVariant,
                      )
                    : null,
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecting from gallery...')));
                },
                child: Text(
                  'CHANGE PHOTO',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primaryContainer,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Form fields
          _buildInputGroup(context, 'USERNAME', _usernameController),
          const SizedBox(height: 24),
          _buildInputGroup(context, 'DISPLAY NAME', _displayNameController),
          const SizedBox(height: 24),
          _buildInputGroup(context, 'BIO', _bioController, maxLines: 3),
        ],
      ),
    );
  }

  Widget _buildInputGroup(BuildContext context, String label, TextEditingController controller, {String? hint, int maxLines = 1}) {
    final double horizontalPadding = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 20.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSm.copyWith(
            color: AppColors.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextFormField(
            controller: controller,
            maxLines: maxLines,
            style: AppTypography.bodyLg.copyWith(color: Colors.white),
            decoration: InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 16),
              filled: false,
            ),
          ),
        ),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(
            hint,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              fontSize: 10,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCloudStorage(BuildContext context) {
    final double paddingValue = ResponsiveUtils.isSmallPhone(context) ? 16.0 : 24.0;
    final authService = Provider.of<AuthService>(context);
    final musicService = Provider.of<MusicService>(context);
    final userProfile = authService.userProfile ?? {};
    final email = userProfile['email'] ?? 'Not connected';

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
          child: Column(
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
                    musicService.isScanning ? 'Syncing...' : 'Last synced: Just now',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await musicService.scanGoogleDrive();
                        await _fetchDriveData();
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.1),
                        side: BorderSide(color: AppColors.primaryContainer.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: _isFetchingDrive || musicService.isScanning
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryContainer),
                          )
                        : Text(
                            'SYNC NOW',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: AppColors.surfaceCard,
                            title: Text('Disconnect Cloud Storage?', style: AppTypography.titleMd.copyWith(color: Colors.white)),
                            content: Text('Are you sure you want to disconnect? This will log you out of your current session.', style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text('CANCEL', style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
                              ),
                              TextButton(
                                onPressed: () {
                                  authService.logout();
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (_) => const AuthGate()),
                                    (route) => false,
                                  );
                                },
                                child: Text('DISCONNECT', style: AppTypography.labelSm.copyWith(color: AppColors.primaryContainer)),
                              ),
                            ],
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      child: Text(
                        'DISCONNECT',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.onSurface,
                          letterSpacing: 1.0,
                        ),
                      ),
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

  Widget _buildPrivacy() {
    final settings = context.watch<SettingsService>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Privacy', 'Control what others can see on your profile.'),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              _buildToggleRow(
                'Public Listening Activity',
                'Allow friends to see what you\'re currently listening to.',
                settings.publicListening,
                (val) => settings.setPublicListening(val),
              ),
              const Divider(color: Colors.white10, height: 1, indent: 24, endIndent: 24),
              _buildToggleRow(
                'Recently Played',
                'Show your recently played tracks on your public profile.',
                settings.recentlyPlayed,
                (val) => settings.setRecentlyPlayed(val),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleMd.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.primaryContainer,
            inactiveTrackColor: AppColors.surfaceContainerHighest,
            inactiveThumbColor: AppColors.onSurfaceVariant,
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
                child: const Icon(Icons.computer, color: Colors.white),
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
                          'Windows Workstation',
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
                      Provider.of<AuthService>(context).userProfile?['email'] ?? 'Unknown Email',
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
    final authService = Provider.of<AuthService>(context, listen: false);

    return OutlinedButton(
      onPressed: () async {
        await authService.logout();
        if (context.mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      },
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

  Widget _buildShareStats() {
    final settings = context.watch<SettingsService>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Share Anonymous Stats', 'Share aggregate listening statistics without revealing specific tracks.'),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share Anonymous Stats',
                        style: AppTypography.titleMd.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        settings.shareStats ? 'ENABLED' : 'DISABLED',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: settings.shareStats,
                  onChanged: (val) => settings.setShareStats(val),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primaryContainer,
                  inactiveTrackColor: AppColors.surfaceContainerHighest,
                  inactiveThumbColor: AppColors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ],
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

  Widget _buildSaveButton() {
    return SizedBox(
      height: ResponsiveUtils.scale(context, 54.0),
        child: ElevatedButton(
          onPressed: _isSaving ? null : () async {
            setState(() {
              _isSaving = true;
              _saveButtonText = 'Saving...';
            });
            try {
              await Provider.of<AuthService>(context, listen: false).updateProfile(
                handle: _usernameController.text,
                displayName: _displayNameController.text,
                bio: _bioController.text,
              );
              if (context.mounted) {
                setState(() {
                  _saveButtonText = 'Saved!';
                  _isSaving = false;
                });
                Future.delayed(const Duration(seconds: 2), () {
                  if (mounted) {
                    setState(() {
                      _saveButtonText = 'Save Changes';
                    });
                  }
                });
              }
            } catch (e) {
              if (mounted) {
                setState(() {
                  _isSaving = false;
                  _saveButtonText = 'Save Changes';
                });
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryContainer,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            elevation: 8,
            shadowColor: AppColors.primaryContainer.withValues(alpha: 0.5),
          ),
          child: Text(
            _saveButtonText,
            style: AppTypography.titleMd.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
      );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
