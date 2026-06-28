import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../models/user_profile.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/cached_avatar.dart';
import 'dart:math' as math;

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _handleController = TextEditingController();
  final FocusNode _handleFocus = FocusNode();
  bool _isSaving = false;
  bool _isCheckingAvailability = false;
  String? _errorText;
  String? _successText;
  Timer? _debounce;
  
  late AnimationController _animController;
  late Animation<double> _fadeLogo;
  late Animation<double> _fadeAvatar;
  late Animation<double> _fadeText;
  late Animation<double> _fadeInput;
  late Animation<double> _fadeButton;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _handleController.addListener(_onHandleChanged);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeLogo = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _fadeAvatar = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.2, 0.6, curve: Curves.easeOut),
    );
    _fadeText = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.4, 0.8, curve: Curves.easeOut),
    );
    _fadeInput = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
    );
    _fadeButton = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
    );
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
    ));

    _animController.forward();

    // Auto-suggest username
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      final email = authService.firebaseUser?.email;
      if (email != null && email.contains('@')) {
        final suggestion = email.split('@')[0].toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
        final randomSuffix = math.Random().nextInt(1000).toString();
        _handleController.text = '$suggestion$randomSuffix';
      }
    });
  }

  void _onHandleChanged() {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    
    setState(() {
      _errorText = null;
      _successText = null;
    });

    final text = _handleController.text.trim().toLowerCase();
    if (text.isEmpty) return;

    if (text.length < 3) {
      setState(() => _errorText = "Must be at least 3 characters");
      return;
    }
    
    if (text.length > 20) {
      setState(() => _errorText = "Maximum 20 characters");
      return;
    }
    
    final validCharacters = RegExp(r'^[a-z0-9_]+$');
    if (!validCharacters.hasMatch(text)) {
      setState(() => _errorText = "Only lowercase, numbers, and underscores");
      return;
    }

    setState(() => _isCheckingAvailability = true);
    
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final profileService = Provider.of<ProfileService>(context, listen: false);
      final isTaken = await profileService.isUsernameTaken(text);
      
      if (mounted) {
        setState(() {
          _isCheckingAvailability = false;
          if (isTaken) {
            _errorText = "Username is already taken";
          } else {
            _successText = "Username is available";
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _animController.dispose();
    _handleController.dispose();
    _handleFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final handle = _handleController.text.trim().toLowerCase();
    
    if (handle.isEmpty || _errorText != null || _isCheckingAvailability) {
      return;
    }

    setState(() => _isSaving = true);
    final authService = Provider.of<AuthService>(context, listen: false);
    final profileService = Provider.of<ProfileService>(context, listen: false);

    try {
      final fbUser = authService.firebaseUser;
      if (fbUser == null) throw Exception("User not logged in");

      final profile = UserProfile(
        uid: fbUser.uid,
        email: fbUser.email,
        username: handle,
        displayName: fbUser.displayName ?? 'Guest',
        photoURL: fbUser.photoURL,
        bio: '',
        createdAt: DateTime.now(),
        profileVersion: 1,
      );

      await profileService.createProfile(profile);
      authService.markProfileSetupComplete(profile);
      // Wait for authService to notify listeners and trigger AuthGate to re-evaluate routing
    } catch (e) {
      setState(() {
        _isSaving = false;
        _errorText = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final photoUrl = authService.firebaseUser?.photoURL;
    final displayName = authService.firebaseUser?.displayName ?? 'Wavvy Listener';

    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      body: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          gradient: RadialGradient(
            center: Alignment.topLeft,
            radius: 1.2,
            colors: [
              AppColors.primaryContainer.withValues(alpha: 0.12),
              Colors.transparent,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Secondary glow bottom-right
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.bottomRight,
                    radius: 1.2,
                    colors: [
                      AppColors.primaryContainer.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            
            LayoutBuilder(
              builder: (context, constraints) {
                final mqHeight = MediaQuery.of(context).size.height;
                double scaleHeight = math.min(1.0, mqHeight / 800);
                double scaleWidth = math.min(1.0, constraints.maxWidth / 390);
                double scale = math.min(scaleHeight, scaleWidth);

                return SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).viewPadding.bottom),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: mqHeight),
                    child: IntrinsicHeight(
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.center,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24.0),
                            child: SlideTransition(
                              position: _slideUp,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(height: 24 + MediaQuery.of(context).viewPadding.top),
                                  
                                  // ─── Logo ─────────────────────────────
                                  FadeTransition(
                                    opacity: _fadeLogo,
                                    child: _buildLogo(),
                                  ),
                                  
                                  const Spacer(flex: 1),
                                  
                                  // ─── Avatar ────────────────────────────
                                  FadeTransition(
                                    opacity: _fadeAvatar,
                                    child: _buildAvatar(photoUrl),
                                  ),
                                  
                                  const SizedBox(height: 32),

                                  // ─── Text ──────────────────────────────
                                  FadeTransition(
                                    opacity: _fadeText,
                                    child: _buildText(displayName),
                                  ),
                                  
                                  const SizedBox(height: 48),

                                  // ─── Input Field ────────────────────────
                                  FadeTransition(
                                    opacity: _fadeInput,
                                    child: _buildInput(),
                                  ),

                                  const SizedBox(height: 40),

                                  // ─── Button ─────────────────────────────
                                  FadeTransition(
                                    opacity: _fadeButton,
                                    child: _buildButton(),
                                  ),
                                  
                                  const Spacer(flex: 2),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 32,
          height: 32,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 8),
        Text(
          'Wavvy',
          style: AppTypography.displayLg.copyWith(
            color: AppColors.primaryContainer,
            fontSize: 28,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(String? photoUrl) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.15),
            blurRadius: 30,
            spreadRadius: 5,
          )
        ],
      ),
      child: CachedAvatar(
        radius: 60,
        photoUrl: photoUrl,
        backgroundColor: Colors.transparent,
      ),
    );
  }

  Widget _buildFallbackAvatar() {
    return Container(
      color: AppColors.surfaceContainerHigh,
      child: const Icon(
        Icons.person,
        size: 60,
        color: AppColors.onSurfaceVariant,
      ),
    );
  }

  Widget _buildText(String displayName) {
    return Column(
      children: [
        Text(
          "Welcome, ${displayName.split(' ').first}!",
          textAlign: TextAlign.center,
          style: AppTypography.displayLg.copyWith(
            color: AppColors.onSurface,
            fontSize: 36,
            height: 1.1,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Choose a unique username to start your musical journey.",
          textAlign: TextAlign.center,
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.secondaryFixedDim.withValues(alpha: 0.8),
            fontSize: 16,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildInput() {
    final textLength = _handleController.text.trim().length;
    final isError = _errorText != null;
    final isSuccess = _successText != null;

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isError 
                ? AppColors.error 
                : isSuccess 
                  ? AppColors.successGreen
                  : _handleFocus.hasFocus 
                      ? AppColors.primaryContainer.withValues(alpha: 0.5) 
                      : AppColors.outlineVariant.withValues(alpha: 0.15),
              width: 1.0,
            ),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  "@",
                  style: AppTypography.titleMd.copyWith(
                    color: isError 
                      ? AppColors.error 
                      : isSuccess
                        ? AppColors.successGreen
                        : AppColors.primaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _handleController,
                  focusNode: _handleFocus,
                  style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
                  cursorColor: AppColors.primaryContainer,
                  decoration: InputDecoration(
                    hintText: "your_username",
                    hintStyle: AppTypography.bodyLg.copyWith(
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.3),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  onSubmitted: (_) => _handleSave(),
                ),
              ),
              if (_isCheckingAvailability)
                const Padding(
                  padding: EdgeInsets.only(right: 16.0),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryContainer),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _errorText != null
                  ? Text(
                      _errorText!,
                      style: AppTypography.bodySm.copyWith(color: AppColors.error),
                    )
                  : _successText != null
                      ? Text(
                          _successText!,
                          style: AppTypography.bodySm.copyWith(color: AppColors.successGreen),
                        )
                      : const SizedBox(),
            ),
            Text(
              "$textLength/20",
              style: AppTypography.bodySm.copyWith(
                color: textLength > 20 
                    ? AppColors.error 
                    : AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildButton() {
    final bool disabled = _isSaving || _errorText != null || _isCheckingAvailability || _handleController.text.trim().isEmpty;

    return GestureDetector(
      onTap: disabled ? null : _handleSave,
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
            ),
            boxShadow: [
              if (!disabled)
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.4),
                  blurRadius: 32,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isSaving) ...[
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Text(
                "Continue",
                style: AppTypography.bodyLg.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
