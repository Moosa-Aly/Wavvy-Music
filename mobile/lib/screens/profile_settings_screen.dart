import '../utils/logger.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/settings_service.dart';
import '../services/music_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/responsive_utils.dart';
import '../utils/page_transitions.dart';
import '../widgets/glass_bottom_sheet.dart';
import 'wavvy_settings_screen.dart';
import 'dart:io';
import 'dart:ui';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../main.dart';
import '../widgets/wavvy_background.dart';
import 'package:flutter/services.dart';
import '../utils/system_ui_helper.dart';
import '../constants/status_options.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late TextEditingController _usernameController;
  late TextEditingController _displayNameController;
  late TextEditingController _bioController;
  String? _selectedStatus;
  bool _listeningActivity = true;

  int _driveUsage = 0;
  int _driveLimit = 0;
  bool _isFetchingDrive = false;

  bool _isSaving = false;
  String _saveButtonText = 'Save Changes';
  
  ImageProvider? _profileImageProvider;
  bool _isImagePickerLoading = false;
  bool _isDriveConnecting = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _displayNameController = TextEditingController();
    _bioController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.microtask(() {
        if (mounted) _initData();
      });
    });
  }

  void _initData() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final userProfile = authService.userProfileModel;
    if (userProfile != null) {
      _usernameController.text = userProfile.username;
      _displayNameController.text = userProfile.displayName;
      _bioController.text = userProfile.bio;
      _selectedStatus = userProfile.status;
      _listeningActivity = userProfile.listeningActivity;
      
      if (userProfile.photoURL != null) {
        if (userProfile.photoURL!.startsWith('file://')) {
          _profileImageProvider = FileImage(File(userProfile.photoURL!.replaceFirst('file://', '')));
        } else {
          _profileImageProvider = CachedNetworkImageProvider(userProfile.photoURL!.replaceAll('=s96-c', '=s400-c'));
        }
        setState(() {});
      }
    }

    // Debounce listener for continuous updates (except username)
    _displayNameController.addListener(_debouncedUpdate);
    _bioController.addListener(_debouncedUpdate);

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

  void _debouncedUpdate() {
    final authService = Provider.of<AuthService>(context, listen: false);
    final profileService = Provider.of<ProfileService>(context, listen: false);
    final currentProfile = authService.userProfileModel;
    if (currentProfile == null) return;
    
    // Check validation without saving immediately if invalid, let the save button handle errors
    int dnLen = _displayNameController.text.replaceAll(' ', '').length;
    int bioLen = _bioController.text.replaceAll(' ', '').length;
    if (dnLen == 0 || dnLen > 20 || bioLen > 50) return;
    
    if (currentProfile.displayName == _displayNameController.text &&
        currentProfile.bio == _bioController.text &&
        currentProfile.status == _selectedStatus &&
        currentProfile.listeningActivity == _listeningActivity) return;

    final updated = currentProfile.copyWith(
      displayName: _displayNameController.text,
      bio: _bioController.text,
      status: _selectedStatus,
      listeningActivity: _listeningActivity,
    );
    authService.updateLocalProfile(updated);
    profileService.updateProfile(updated, immediate: false);
  }

  Future<void> _changePhoto() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final currentProfile = authService.userProfileModel;

    if (authService.firebaseUser == null || authService.hasSkippedAuth || currentProfile == null) {
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        transitionAnimationController: AnimationController(
          vsync: Navigator.of(context),
          duration: const Duration(milliseconds: 400),
        ),
        builder: (ctx) => GlassBottomSheet(title: 'Connect Account',
          icon: Icons.account_circle,
          description: 'You need to sign in with your Google account to change your profile photo.',
          actions: [
            GlassButton(title: 'Connect Gmail',
              icon: Icons.link,
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await authService.loginWithGoogle();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to connect. Please try again.'),
                        behavior: SnackBarBehavior.floating,
                        margin: EdgeInsets.only(bottom: 100, left: 16, right: 16),
                      ),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 12),
            GlassButton(title: 'Cancel',
              icon: Icons.close,
              onPressed: () => Navigator.pop(ctx),
              isDestructive: false,
            ),
          ],
        ),
      ).then((_) {
        SystemUiHelper.setCustomImmersiveMode();
      });
      return;
    }

    if (!currentProfile.canChangePhoto) {
      final daysLeft = currentProfile.photoCooldownRemaining.inDays;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You can change your photo again in $daysLeft days.'),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.only(bottom: 100, left: 16, right: 16),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    
    // Show glassmorphic picker
    FocusScope.of(context).unfocus();
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      transitionAnimationController: AnimationController(
        vsync: Navigator.of(context),
        duration: const Duration(milliseconds: 400),
      ),
      builder: (ctx) => GlassBottomSheet(title: 'Change Profile Photo',
        icon: Icons.camera_alt,
        actions: [
          GlassButton(title: 'Camera',
            icon: Icons.camera,
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          const SizedBox(height: 12),
          GlassButton(title: 'Gallery',
            icon: Icons.photo_library,
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    );

    SystemUiHelper.setCustomImmersiveMode();
    if (source == null) return;

    setState(() => _isImagePickerLoading = true);
    
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source, imageQuality: 80);
      
      if (pickedFile != null) {
        if (!mounted) return;
        
        FocusScope.of(context).unfocus();
        bool? confirm = await showModalBottomSheet<bool>(
          context: context,
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
          transitionAnimationController: AnimationController(
            vsync: Navigator.of(context),
            duration: const Duration(milliseconds: 400),
          ),
          builder: (ctx) => GlassBottomSheet(title: 'Confirm Photo',
            icon: Icons.check_circle_outline,
            description: 'Set this as your profile picture? You won\'t be able to change it again for 7 days.',
            actions: [
              GlassButton(title: 'Confirm',
                icon: Icons.check,
                onPressed: () => Navigator.pop(ctx, true),
              ),
              const SizedBox(height: 12),
              GlassButton(title: 'Cancel',
                icon: Icons.close,
                onPressed: () => Navigator.pop(ctx, false),
                isDestructive: false,
              ),
            ],
          ),
        );
        SystemUiHelper.setCustomImmersiveMode();

        if (confirm != true) {
          setState(() => _isImagePickerLoading = false);
          return;
        }

        final appDocs = await getApplicationDocumentsDirectory();
        final avatarsDir = Directory('${appDocs.path}/avatars');
        if (!await avatarsDir.exists()) {
          await avatarsDir.create(recursive: true);
        }
        
        final profileService = Provider.of<ProfileService>(context, listen: false);
        
        final ext = pickedFile.path.split('.').last;
        final localPath = '${avatarsDir.path}/${currentProfile.uid}_avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
        
        final savedImage = await File(pickedFile.path).copy(localPath);
        
        setState(() {
          _profileImageProvider = FileImage(savedImage);
        });
        
        String finalUrl = 'file://$localPath';
        try {
          final fileName = '${currentProfile.uid}_avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';
          await Supabase.instance.client.storage
              .from('avatars')
              .upload(fileName, savedImage, fileOptions: const FileOptions(cacheControl: '3600', upsert: true));
          
          finalUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(fileName);
        } catch (e) {
          appLogger.e('Failed to upload avatar to Supabase: $e');
        }
        
        final updated = currentProfile.copyWith(
          photoURL: finalUrl,
          photoLastChangedAt: DateTime.now(),
        );
        authService.updateLocalProfile(updated);
        profileService.updateProfile(updated, immediate: true);
      }
    } catch (e) {
      appLogger.e('Error changing photo: $e');
    } finally {
      if (mounted) {
        setState(() => _isImagePickerLoading = false);
      }
      SystemUiHelper.setCustomImmersiveMode();
    }
  }

  @override
  void dispose() {
    _displayNameController.removeListener(_debouncedUpdate);
    _bioController.removeListener(_debouncedUpdate);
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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF131313).withValues(alpha: 0.95),
                  border: Border(
                    top: BorderSide(
                      color: AppColors.primaryContainer.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                ),
                padding: const EdgeInsets.only(
                  bottom: 16,
                  top: 16,
                  left: 20,
                  right: 20,
                ),
                child: _buildSaveButton(),
              ),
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
      flexibleSpace: ClipRect(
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
    final userProfile = authService.userProfileModel;
    final photoURL = userProfile?.photoURL;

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
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _isImagePickerLoading ? null : _changePhoto,
                child: _isImagePickerLoading 
                  ? const SizedBox(
                      height: 16, width: 16, 
                      child: CircularProgressIndicator(color: AppColors.primaryContainer, strokeWidth: 2)
                    )
                  : Text(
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
          _buildInputGroup(
            context, 
            'USERNAME', 
            _usernameController, 
            hint: userProfile != null && !userProfile.canChangeUsername 
              ? 'Can be changed in ${userProfile.usernameCooldownRemaining.inDays} days' 
              : null,
            enabled: userProfile?.canChangeUsername ?? true
          ),
          const SizedBox(height: 24),
          _buildInputGroup(context, 'DISPLAY NAME', _displayNameController),
          const SizedBox(height: 24),
          _buildStatusSelector(context),
          const SizedBox(height: 24),
          _buildInputGroup(context, 'BIO', _bioController, maxLines: 3),
          const SizedBox(height: 24),
          // Listening Activity Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LISTENING ACTIVITY',
                    style: AppTypography.labelLg.copyWith(
                      color: AppColors.onSurfaceVariant,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Share what you\'re listening to with friends',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              Switch(
                value: _listeningActivity,
                onChanged: (val) {
                  setState(() {
                    _listeningActivity = val;
                    _debouncedUpdate();
                  });
                },
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSelector(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final profile = authService.userProfileModel;
    final canChange = profile?.canChangeStatus ?? true;
    final cooldown = profile?.statusCooldownRemaining;

    String subtitle = _selectedStatus ?? 'Select a status...';
    if (!canChange && cooldown != null) {
      final hours = cooldown.inHours;
      final minutes = cooldown.inMinutes % 60;
      subtitle = 'Can be changed in ${hours}h ${minutes}m';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'STATUS',
          style: AppTypography.labelLg.copyWith(
            color: AppColors.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: canChange ? () => _showStatusSelector(context) : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: canChange ? AppColors.surfaceVariant.withOpacity(0.5) : AppColors.surfaceVariant.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: canChange ? AppColors.primary.withOpacity(0.2) : Colors.transparent),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    subtitle,
                    style: AppTypography.bodyLg.copyWith(
                      color: canChange ? AppColors.onSurface : AppColors.onSurfaceVariant.withOpacity(0.5),
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  color: canChange ? AppColors.primary : AppColors.onSurfaceVariant.withOpacity(0.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showStatusSelector(BuildContext context) {
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      transitionAnimationController: AnimationController(
        vsync: Navigator.of(context),
        duration: const Duration(milliseconds: 400),
      ),
      builder: (ctx) {
        return GlassBottomSheet(
          title: 'Select Status',
          icon: Icons.emoji_emotions,
          description: 'Choose a status to share with your friends.',
          actions: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4,
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(vertical: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: StatusOptions.options.length,
              itemBuilder: (context, index) {
                final option = StatusOptions.options[index];
                final isSelected = _selectedStatus == option;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedStatus = option;
                    });
                    _debouncedUpdate();
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withOpacity(0.2) : AppColors.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.transparent,
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      option,
                      style: AppTypography.labelMd.copyWith(
                        color: isSelected ? AppColors.primary : AppColors.onSurface,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          if (_selectedStatus != null)
              GlassButton(
                title: 'Clear Status',
                icon: Icons.clear,
                isDestructive: true,
                onPressed: () {
                  setState(() {
                    _selectedStatus = null;
                  });
                  _debouncedUpdate();
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 12),
            GlassButton(
              title: 'Cancel',
              icon: Icons.close,
              isDestructive: false,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        );
      },
    ).then((_) {
      SystemUiHelper.setCustomImmersiveMode();
    });
  }

  Widget _buildInputGroup(BuildContext context, String label, TextEditingController controller, {String? hint, int maxLines = 1, bool enabled = true}) {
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
            color: enabled ? AppColors.surfaceContainerLow : AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextFormField(
            controller: controller,
            maxLines: maxLines,
            enabled: enabled,
            style: AppTypography.bodyLg.copyWith(color: enabled ? Colors.white : Colors.white38),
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
    final userProfile = authService.userProfileModel;
    final email = userProfile?.email ?? 'Not connected';
    final isGuest = authService.firebaseUser == null || authService.hasSkippedAuth || !authService.isGoogleConnected;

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
                                isGuest && authService.firebaseUser != null ? 'Connect your Gmail account' : 'Sign in to sync your music',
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
                        onPressed: _isDriveConnecting ? null : () async {
                          setState(() => _isDriveConnecting = true);
                          try {
                            await authService.loginWithGoogle();
                            if (mounted) {
                              SystemUiHelper.setCustomImmersiveMode();
                              await musicService.scanGoogleDrive();
                              _initData();
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to connect to Google Drive'),
                                  behavior: SnackBarBehavior.floating,
                                  margin: EdgeInsets.only(bottom: 100, left: 16, right: 16),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _isDriveConnecting = false);
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryContainer,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        icon: _isDriveConnecting 
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                            : const Icon(Icons.link),
                        label: Text(
                          _isDriveConnecting ? 'CONNECTING...' : 'CONNECT TO GOOGLE DRIVE',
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
                              try {
                                await musicService.scanGoogleDrive();
                                await _fetchDriveData();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Sync completed'),
                                      backgroundColor: AppColors.primaryContainer,
                                      behavior: SnackBarBehavior.floating,
                                      margin: EdgeInsets.only(bottom: 100, left: 16, right: 16),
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
                              FocusScope.of(context).unfocus();
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                elevation: 0,
                                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
                                transitionAnimationController: AnimationController(
                                  vsync: Navigator.of(context),
                                  duration: const Duration(milliseconds: 400),
                                ),
                                builder: (ctx) => GlassBottomSheet(title: 'Disconnect Storage?',
                                  icon: Icons.cloud_off,
                                  description: 'Are you sure you want to disconnect? This will stop syncing your music from Google Drive.',
                                  actions: [
                                    GlassButton(title: 'Cancel',
                                      icon: Icons.close,
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        SystemUiHelper.setCustomImmersiveMode();
                                      },
                                      isDestructive: false,
                                    ),
                                    const SizedBox(height: 12),
                                    GlassButton(title: 'Disconnect',
                                      icon: Icons.power_settings_new,
                                      onPressed: () async {
                                        Navigator.pop(ctx);
                                        SystemUiHelper.setCustomImmersiveMode();
                                        await authService.disconnectDrive();
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Google Drive disconnected'),
                                              behavior: SnackBarBehavior.floating,
                                              margin: EdgeInsets.only(bottom: 100, left: 16, right: 16),
                                            ),
                                          );
                                          setState(() {
                                            _driveUsage = 0;
                                            _driveLimit = 0;
                                          });
                                        }
                                      },
                                      isDestructive: true,
                                    ),
                                  ],
                                ),
                              ).then((_) {
                                SystemUiHelper.setCustomImmersiveMode();
                              });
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
                      Provider.of<AuthService>(context).userProfileModel?.email ?? 'No email is connected',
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

  void _showLogoutSheet(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);
    FocusScope.of(context).unfocus();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      transitionAnimationController: AnimationController(
        vsync: Navigator.of(context),
        duration: const Duration(milliseconds: 400),
      ),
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
      SystemUiHelper.setCustomImmersiveMode();
    });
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
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isSaving ? null : () async {
          setState(() {
            _isSaving = true;
            _saveButtonText = 'Saving...';
          });
          try {
            final authService = Provider.of<AuthService>(context, listen: false);
            final profileService = Provider.of<ProfileService>(context, listen: false);
            final currentProfile = authService.userProfileModel;
            if (currentProfile == null) throw Exception("User not loaded");

            final dnRaw = _displayNameController.text;
            final bioRaw = _bioController.text;
            final usernameRaw = _usernameController.text.trim().toLowerCase();

            int dnLen = dnRaw.replaceAll(' ', '').length;
            int bioLen = bioRaw.replaceAll(' ', '').length;

            if (dnLen == 0) throw Exception('Display name cannot be empty.');
            if (dnLen > 20) throw Exception('Display name is too long (max 20 chars excluding spaces).');
            if (bioLen > 50) throw Exception('Bio is too long (max 50 chars excluding spaces).');

            if (usernameRaw.isNotEmpty && usernameRaw != currentProfile.username) {
              if (usernameRaw.length < 3) throw Exception('Username must be at least 3 chars.');
              if (usernameRaw.length > 20) throw Exception('Username is too long (max 20 chars).');
              if (!RegExp(r'^[a-z0-9_]+$').hasMatch(usernameRaw)) throw Exception('Username can only contain lowercase, numbers, and underscores.');
              
              if (!currentProfile.canChangeUsername) {
                throw Exception('Username can only be changed once every 7 days.');
              }
              
              final taken = await profileService.isUsernameTaken(usernameRaw);
              if (taken) throw Exception('Username is already taken.');
            }

            final isUsernameChanged = usernameRaw != currentProfile.username;
            final isStatusChanged = _selectedStatus != currentProfile.status;

            final updatedProfile = currentProfile.copyWith(
              username: usernameRaw,
              displayName: dnRaw.trim(),
              bio: bioRaw.trim(),
              status: _selectedStatus,
              listeningActivity: _listeningActivity,
              usernameLastChangedAt: isUsernameChanged ? DateTime.now() : currentProfile.usernameLastChangedAt,
              statusLastChangedAt: isStatusChanged ? DateTime.now() : currentProfile.statusLastChangedAt,
            );

            await profileService.updateProfile(updatedProfile, immediate: true);
            authService.updateLocalProfile(updatedProfile);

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
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceAll('Exception: ', '')),
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.only(bottom: 100, left: 16, right: 16),
                )
              );
            }
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryContainer,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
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
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
