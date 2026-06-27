import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// A reusable widget that adds the desktop's subtle orange gradient glow.
/// The position of the glow can be customized per screen to give a dynamic feel.
class WavvyBackground extends StatelessWidget {
  final Widget child;
  final AlignmentGeometry glowAlignment;
  final Color? accentOverride;

  const WavvyBackground({
    super.key, 
    required this.child,
    this.glowAlignment = Alignment.topLeft, // Default position
    this.accentOverride,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        children: [
          // Full screen container with a radial gradient
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              gradient: RadialGradient(
                center: glowAlignment,
                radius: 1.8, // Larger radius for ambient spread
                colors: [
                  (accentOverride ?? AppColors.primaryContainer).withValues(alpha: 0.12),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.7],
              ),
            ),
          ),
          // Content
          child,
        ],
      ),
    );
  }
}
