import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/auth_service.dart';
import 'dart:math' as math;

/// Premium Login - Luxury Redesign screen.
/// Google Drive connect screen with large hero typography.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isSkipping = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/logo.png'), context);
  }

  @override
  Widget build(BuildContext context) {
    final loginInProgress = context.select<AuthService, bool>((s) => s.loginInProgress);

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.surfaceContainerLowest,
      body: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLowest,
          // Subtle radial glows matching CSS design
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
              child: RepaintBoundary(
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
            ),

            // Main content
            LayoutBuilder(
              builder: (context, constraints) {
                // Use MediaQuery.sizeOf to avoid rebuilds from unrelated media query changes
                final mqHeight = MediaQuery.sizeOf(context).height;
                final viewPadding = MediaQuery.viewPaddingOf(context);
                double scale = math.min(1.0, constraints.maxWidth / 390);

                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: mqHeight,
                    ),
                    child: IntrinsicHeight(
                      child: RepaintBoundary(
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.center,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(height: 72 + viewPadding.top), // Notch safe

                                // ─── Logo ──────────────────────────────
                                _buildLogo(),

                                const Spacer(flex: 2),

                                // ─── Hero Text (vertically centered) ──
                                _buildHeroSection(),

                                const SizedBox(height: 140),

                                // ─── CTAs (right below hero) ──────────
                                _buildCTAs(context, inProgress: loginInProgress),

                                const Spacer(flex: 1),
                                SizedBox(height: viewPadding.bottom),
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
            
            // Luxury Loading Overlay
            if (loginInProgress)
              Positioned.fill(
                child: Container(
                  color: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(
                          color: AppColors.primaryContainer,
                          strokeWidth: 3,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Connecting to Google...',
                          style: AppTypography.titleMd.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Waiting for secure login...',
                          style: AppTypography.bodySm.copyWith(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: 56,
          height: 56,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 12),
        Text(
          'Wavvy',
          style: AppTypography.displayLg.copyWith(
            color: AppColors.primaryContainer,
            fontSize: 40,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center, // Centered
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(
            'Your music,\neverywhere.',
            textAlign: TextAlign.center, // Centered text
            style: AppTypography.displayLg.copyWith(
              color: AppColors.onSurface,
              fontSize: 52, // Slightly smaller
              height: 1.05,
              letterSpacing: -1.5,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Connect your Google account to automatically sync your local library to Google Drive. Listen across all your devices.',
          textAlign: TextAlign.center, // Centered text
          style: AppTypography.bodyLg.copyWith(
            color: AppColors.secondaryFixedDim.withValues(alpha: 0.8),
            fontSize: 17, // Slightly smaller
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildCTAs(BuildContext context, {required bool inProgress}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          // Primary CTA - Connect with Google Drive
          GestureDetector(
            onTap: inProgress
                ? null
                : () async {
                    try {
                      await context.read<AuthService>().loginWithGoogle();
                    } catch (e) {
                      if (context.mounted) {
                        _showPremiumError(context, e.toString());
                      }
                    }
                  },
            child: Opacity(
              opacity: inProgress ? 0.7 : 1.0,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                  boxShadow: [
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
                    if (inProgress) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ] else ...[
                      Icon(
                        Icons.cloud_outlined,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          inProgress ? 'Connecting...' : 'Connect with Google Drive',
                          style: AppTypography.bodyLg.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Secondary CTA - Skip for now
          GestureDetector(
            onTap: (inProgress || _isSkipping)
                ? null
                : () async {
                    setState(() => _isSkipping = true);
                    try {
                      await context.read<AuthService>().skipAuth();
                    } catch (e) {
                      if (mounted) setState(() => _isSkipping = false);
                    }
                  },
            child: Opacity(
              opacity: (inProgress || _isSkipping) ? 0.5 : 1.0,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.outlineVariant.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.music_note_outlined,
                      size: 18,
                      color: AppColors.secondaryFixedDim,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Skip for now',
                      style: AppTypography.bodyMd.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.secondaryFixedDim,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  void _showPremiumError(BuildContext context, String error) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.errorContainer.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 40,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.errorContainer, size: 48),
              const SizedBox(height: 16),
              Text('Connection Failed', style: AppTypography.titleLg.copyWith(color: Colors.white)),
              const SizedBox(height: 12),
              Text(
                'Missing SHA-1 Key, or login was cancelled. To fix this, you must add your PC\'s SHA-1 key to Firebase console. Or you can "Skip for now".\n\nError details: $error',
                style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text('Close', style: TextStyle(color: AppColors.errorContainer, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
