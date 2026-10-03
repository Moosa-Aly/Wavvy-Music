import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/page_transitions.dart';
import 'scanning_screen.dart';
import 'dart:math' as math;
/// Premium Setup - Elegant Onboarding screen.
/// First screen shown to new users asking for storage permission.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}
class _OnboardingScreenState extends State<OnboardingScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/logo.png'), context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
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
            
            LayoutBuilder(
              builder: (context, constraints) {
                final mqHeight = MediaQuery.sizeOf(context).height;
                final viewPadding = MediaQuery.viewPaddingOf(context);
                double scaleHeight = math.min(1.0, mqHeight / 800);
                double scaleWidth = math.min(1.0, constraints.maxWidth / 390);
                double scale = math.min(scaleHeight, scaleWidth);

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
                          child: Column(
                            children: [
                              SizedBox(height: 24 + viewPadding.top),
                              // ─── Logo ─────────────────────────────
                              _buildLogo(),
                              
                              const Spacer(flex: 1),

                              // ─── Vinyl Disc ──────────────────────
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  double dynamicSize = math.min(244.0, constraints.maxWidth * 0.6);
                                  double discScale = dynamicSize / 244.0;
                                  return SizedBox(
                                    height: dynamicSize,
                                    child: Center(
                                      child: Transform.scale(
                                        scale: discScale,
                                        child: const VinylDisc(),
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const Spacer(flex: 1),

                              // ─── Main Content ────────────────────────────
                              _buildCopySection(),

                              const SizedBox(height: 40),

                              // ─── Action Buttons ──────────────────
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: _buildActions(context),
                              ),

                              const Spacer(flex: 2),
                              SizedBox(height: viewPadding.bottom),
                            ],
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

  // Old orb removed

  Widget _buildCopySection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(
            'Set up your library',
            style: AppTypography.displayLg.copyWith(
              color: AppColors.onSurface,
              fontSize: 36,
              height: 1.1,
              letterSpacing: -1.0,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Grant storage permissions to scan your device for local music files and start your journey with Wavvy.',
            style: AppTypography.bodyLg.copyWith(
              color: AppColors.secondaryFixedDim.withValues(alpha: 0.8),
              fontSize: 16,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    final isConnected = context.select<AuthService, bool>((s) => s.isGoogleConnected);

    return Column(
      children: [
        // Primary: Scan Device
        _PrimaryButton(
          icon: Icons.search_rounded,
          label: 'Scan Device',
          onTap: () {
            Navigator.pushReplacement(
              context,
              CinematicPageRoute(page: const ScanningScreen(scanType: 'local')),
            );
          },
        ),

        if (isConnected) ...[
          const SizedBox(height: 24),

          // Divider with "or"
          _buildDividerRow(),

          const SizedBox(height: 24),

          // Secondary: Sync from Google Drive
          _SecondaryButton(
            label: 'Sync from Google Drive',
            onTap: () {
              Navigator.pushReplacement(
                context,
                CinematicPageRoute(page: const ScanningScreen(scanType: 'drive')),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildDividerRow() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(gradient: AppColors.subtleDivider),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'OR',
            style: AppTypography.labelSm.copyWith(
              color: Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(gradient: AppColors.subtleDivider),
          ),
        ),
      ],
    );
  }
}

// ─── Reusable Buttons ────────────────────────────────────────

class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
            Icon(
              icon,
              size: 18,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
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
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SecondaryButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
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
              Icons.cloud_outlined,
              size: 18,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Text(
              label,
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
    );
  }
}

// ─── Vinyl Disc Widget ───────────────────────────────────────
class VinylDisc extends StatefulWidget {
  const VinylDisc({super.key});

  @override
  State<VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<VinylDisc>
    with SingleTickerProviderStateMixin {
  late AnimationController _spinController;
  bool _isEngaged = true;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    if (_isEngaged) _spinController.repeat();
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _isEngaged = !_isEngaged;
      if (_isEngaged) {
        _spinController.repeat();
      } else {
        _spinController.stop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: _togglePlay,
        child: Container(
          width: 244,
        height: 244,
        decoration: BoxDecoration(
          color: const Color(0xFF100D0C),
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.2, -0.2),
            radius: 0.8,
            colors: [
              Color.fromRGBO(255, 95, 31, 0.25),
              Color.fromRGBO(255, 181, 156, 0.08),
              Color(0xFF0F0B09),
            ],
          ),
          border: Border.all(
            color: const Color.fromRGBO(255, 181, 156, 0.1),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(255, 95, 31, 0.15),
              blurRadius: 60,
              spreadRadius: -10,
              offset: Offset(0, 20),
            ),
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.8),
              blurRadius: 30,
              offset: Offset(0, 15),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Rotating Vinyl — GPU-composited RotationTransition avoiding per-frame layout/build passes
            RotationTransition(
              turns: _spinController,
              child: Container(
                width: 226,
                height: 226,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      Color(0xFF0A0A0A),
                      Color(0xFF242220),
                      Color(0xFF0A0A0A),
                      Color(0xFF332F2C),
                      Color(0xFF0A0A0A),
                      Color(0xFF1A1817),
                      Color(0xFF0A0A0A),
                      Color(0xFF242220),
                      Color(0xFF0A0A0A),
                    ],
                    stops: [0.0, 0.15, 0.25, 0.5, 0.65, 0.75, 0.85, 0.95, 1.0],
                  ),
                  border: Border.all(
                    color: const Color.fromRGBO(255, 181, 156, 0.15),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black87,
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Grooves (Concentric circles)
                    for (double s = 1.0; s <= 4.0; s++)
                      Container(
                        width: 226 - (s * 24),
                        height: 226 - (s * 24),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.03),
                            width: 0.8,
                          ),
                        ),
                      ),
                    
                    // Highlight reflection
                    Container(
                      width: 226,
                      height: 226,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          center: const Alignment(-0.4, -0.4),
                          radius: 0.7,
                          colors: [
                            Colors.white.withValues(alpha: 0.1),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),

                    // Inner groove border
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color.fromRGBO(255, 181, 156, 0.08),
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),

                    // Center Label
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryContainer,
                        gradient: const RadialGradient(
                          center: Alignment(-0.3, -0.3),
                          radius: 0.8,
                          colors: [
                            Color.fromRGBO(255, 230, 215, 1),
                            Color(0xFFFF5F1F),
                          ],
                        ),
                        border: Border.all(
                          color: const Color(0xFF331500),
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(5, 5, 5, 0.8),
                            spreadRadius: 4,
                          ),
                          BoxShadow(
                            color: Color.fromRGBO(255, 181, 156, 0.1),
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 48,
                          height: 48,
                          color: const Color.fromRGBO(86, 23, 0, 0.9),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Tonearm
            Positioned(
              right: 4,
              top: 10,
              child: AnimatedRotation(
                turns: _isEngaged ? (5 / 360) : (-10 / 360),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                alignment: const FractionalOffset(0.85, 0.15),
                child: SizedBox(
                  width: 120,
                  height: 140,
                  child: Stack(
                    children: [
                      // Arm stick drop shadow (faux)
                      Positioned(
                        right: 14,
                        top: 26,
                        child: Transform.rotate(
                          angle: 126 * math.pi / 180,
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 104,
                            height: 8,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 8,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Arm stick
                      Positioned(
                        right: 14,
                        top: 24,
                        child: Transform.rotate(
                          angle: 126 * math.pi / 180,
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 104,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0xFFE0E0E0),
                                  Color(0xFFAAA9A9),
                                  Color(0xFF555555),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Pivot Base
                      Positioned(
                        right: 2,
                        top: 4,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              center: Alignment(-0.3, -0.3),
                              colors: [
                                Color(0xFF444444),
                                Color(0xFF111111),
                              ],
                            ),
                            border: Border.all(
                              color: const Color.fromRGBO(255, 181, 156, 0.2),
                              width: 1,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 6,
                                offset: Offset(0, 4),
                              ),
                              BoxShadow(
                                color: Colors.black45,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Head Shadow
                      Positioned(
                        left: 20,
                        bottom: 8,
                        child: Transform.rotate(
                          angle: -22 * math.pi / 180,
                          child: Container(
                            width: 28,
                            height: 18,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 8,
                                  offset: Offset(-2, 8),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Head
                      Positioned(
                        left: 20,
                        bottom: 12,
                        child: Transform.rotate(
                          angle: -22 * math.pi / 180,
                          child: Container(
                            width: 28,
                            height: 18,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                                bottomLeft: Radius.circular(8),
                                bottomRight: Radius.circular(8),
                              ),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF3A3A3A), Color(0xFF111111)],
                              ),
                              border: Border.all(
                                color: const Color.fromRGBO(255, 181, 156, 0.3),
                                width: 0.5,
                              ),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(left: 6),
                                width: 2,
                                height: 10,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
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
    ));
  }
}
