import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/system_ui_helper.dart';

/// Custom AnimationController for bottom sheets that provides buttery spring physics
/// on drag release and dismiss.
class LuxuryBottomSheetAnimationController extends AnimationController {
  LuxuryBottomSheetAnimationController({
    required super.vsync,
    super.duration = const Duration(milliseconds: 400),
    super.reverseDuration = const Duration(milliseconds: 300),
    super.debugLabel = 'LuxuryBottomSheet',
  });

  /// Custom luxury spring physics: responsive mass, gentle stiffness, and critically damped
  /// so drag-dismiss snaps or settles smoothly without harsh snapping or oscillations.
  static const SpringDescription luxurySpring = SpringDescription(
    mass: 1.0,
    stiffness: 350.0,
    damping: 35.0,
  );

  @override
  TickerFuture fling({
    double velocity = 1.0,
    SpringDescription? springDescription,
    AnimationBehavior? animationBehavior,
  }) {
    return super.fling(
      velocity: velocity,
      springDescription: springDescription ?? luxurySpring,
      animationBehavior: animationBehavior,
    );
  }
}

class GlassBottomSheet extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? description;
  final List<Widget> actions;
  final double blurSigma;
  final Color? iconColor;

  const GlassBottomSheet({
    super.key,
    required this.title,
    required this.icon,
    this.description,
    required this.actions,
    this.blurSigma = 12.0,
    this.iconColor,
  });

  /// Helper to show a luxury glass bottom sheet with smooth spring physics, custom 
  /// enter/exit curves, composited blur, and safe area padding.
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    FocusScope.of(context).unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    final navigator = Navigator.of(context);
    final controller = LuxuryBottomSheetAnimationController(
      vsync: navigator,
      duration: const Duration(milliseconds: 400),
      reverseDuration: const Duration(milliseconds: 300),
    );

    return showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: enableDrag,
      showDragHandle: false,
      elevation: 0,
      transitionAnimationController: controller,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 400),
        reverseDuration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: builder,
    ).whenComplete(() {
      controller.dispose();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        SystemUiHelper.setCustomImmersiveMode();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color accentColor = iconColor ?? AppColors.primaryContainer;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF1E1E1E).withValues(alpha: 0.4),
                  const Color(0xFF131313).withValues(alpha: 0.4),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
                left: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1),
                right: BorderSide(color: Colors.white.withValues(alpha: 0.05), width: 1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewPadding.bottom + 16,
              top: 12,
              left: 24,
              right: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Grabber
                Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Icon with glowing container
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(color: accentColor.withValues(alpha: 0.2), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.2),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: accentColor, size: 36),
                ),
                const SizedBox(height: 24),
                
                // Title
                Text(
                  title,
                  style: AppTypography.headlineLgMobile.copyWith(
                    color: Colors.white, 
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    description!,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant.withValues(alpha: 0.8)),
                  ),
                ],
                const SizedBox(height: 36),
                
                // Actions
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlassButton extends StatefulWidget {
  final String title;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isDestructive;
  final bool isPrimary;
  final bool isSecondary;
  final bool isLoading;
  final Color? customColor;

  const GlassButton({
    super.key,
    required this.title,
    required this.icon,
    required this.onPressed,
    this.isDestructive = false,
    this.isPrimary = false,
    this.isSecondary = false,
    this.isLoading = false,
    this.customColor,
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> with SingleTickerProviderStateMixin {
  late final AnimationController _scaleController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOutBack,
      ),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.isLoading) return;
    _scaleController.forward();
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.isLoading) return;
    _scaleController.reverse();
    widget.onPressed();
  }

  void _onTapCancel() {
    if (widget.isLoading) return;
    _scaleController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final Color textColor;
    final Color iconColor;
    final Color backgroundColor;
    final Border border;
    final List<BoxShadow> boxShadow;

    if (widget.isDestructive) {
      textColor = Colors.redAccent;
      iconColor = Colors.redAccent;
      backgroundColor = Colors.redAccent.withValues(alpha: 0.15);
      border = Border.all(color: Colors.redAccent.withValues(alpha: 0.3));
      boxShadow = [
        BoxShadow(
          color: Colors.redAccent.withValues(alpha: 0.25),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];
    } else if (widget.isPrimary) {
      textColor = Colors.white;
      iconColor = Colors.white;
      backgroundColor = AppColors.primaryContainer;
      border = Border.all(color: Colors.white.withValues(alpha: 0.2));
      boxShadow = [
        BoxShadow(
          color: AppColors.primaryContainer.withValues(alpha: 0.35),
          blurRadius: 20,
          offset: const Offset(0, 4),
        ),
      ];
    } else if (widget.isSecondary) {
      textColor = Colors.white.withValues(alpha: 0.7);
      iconColor = Colors.white.withValues(alpha: 0.7);
      backgroundColor = Colors.white.withValues(alpha: 0.06);
      border = Border.all(color: Colors.white.withValues(alpha: 0.12));
      boxShadow = [];
    } else if (widget.customColor != null) {
      final color = widget.customColor!;
      textColor = color;
      iconColor = color;
      backgroundColor = color.withValues(alpha: 0.1);
      border = Border.all(color: color.withValues(alpha: 0.3));
      boxShadow = [];
    } else {
      // Default: translucent primary container
      final color = AppColors.primaryContainer;
      textColor = color;
      iconColor = color;
      backgroundColor = color.withValues(alpha: 0.1);
      border = Border.all(color: color.withValues(alpha: 0.3));
      boxShadow = [];
    }

    return GestureDetector(
      onTapDown: widget.isLoading ? null : _onTapDown,
      onTapUp: widget.isLoading ? null : _onTapUp,
      onTapCancel: widget.isLoading ? null : _onTapCancel,
      behavior: HitTestBehavior.opaque,
      child: RepaintBoundary(
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(16),
              border: border,
              boxShadow: boxShadow,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(textColor),
                    ),
                  )
                else
                  Icon(widget.icon, color: iconColor, size: 22),
                const SizedBox(width: 12),
                Text(
                  widget.title,
                  style: AppTypography.titleMd.copyWith(
                    color: textColor,
                    fontWeight: widget.isPrimary ? FontWeight.w800 : FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
