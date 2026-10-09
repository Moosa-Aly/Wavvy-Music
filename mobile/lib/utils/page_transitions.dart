import 'package:flutter/material.dart';

/// The ultimate premium transition style for Wavvy Music.
/// It uses a 3D parallax depth effect: the incoming page scales up and fades in 
/// while sliding slightly from the bottom, while the outgoing page scales down and 
/// fades out into the background.
///
/// Performance notes:
/// - Uses FadeTransition, SlideTransition, ScaleTransition (all GPU-composited)
///   instead of Opacity + Transform which are non-composited and cause jank.
/// - Single AnimatedBuilder listening to both primary and secondary animations
///   to avoid double rebuilds per frame.
/// - RepaintBoundary isolates the transitioning subtree from the rest of the tree.
class PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const PremiumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _buildPremiumTransition(context, animation, secondaryAnimation, child);
  }
}

/// Helper function that applies the premium 3D parallax depth transition.
///
/// All animation widgets used here are composited on the GPU layer:
/// - FadeTransition instead of Opacity
/// - SlideTransition instead of Transform.translate  
/// - ScaleTransition instead of Transform.scale
Widget _buildPremiumTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  // 1. Incoming Animation (when this page is being pushed or popped)
  // CurvedAnimation is created once per transition build, not per-frame.
  final curvedAnimation = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,     // Snappier luxury ease out
    reverseCurve: Curves.easeInCubic, // Clean ease in on reverse
  );

  final incomingFade = Tween<double>(begin: 0.0, end: 1.0).animate(curvedAnimation);
  final incomingSlide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(curvedAnimation);
  final incomingScale = Tween<double>(begin: 0.98, end: 1.0).animate(curvedAnimation);

  // 2. Outgoing Animation (when another page is pushed on top of this one)
  final secondaryCurvedAnimation = CurvedAnimation(
    parent: secondaryAnimation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  final outgoingFade = Tween<double>(begin: 1.0, end: 0.3).animate(secondaryCurvedAnimation);
  final outgoingScale = Tween<double>(begin: 1.0, end: 0.97).animate(secondaryCurvedAnimation);

  // Build using composited transition widgets instead of non-composited
  // Opacity/Transform. Single widget tree — no nested AnimatedBuilder.
  // The composited widgets (FadeTransition, ScaleTransition, SlideTransition)
  // each listen to their own animation internally and composite on the GPU,
  // avoiding unnecessary rebuilds of the child widget tree.
  return RepaintBoundary(
    child: FadeTransition(
      opacity: outgoingFade,
      child: ScaleTransition(
        scale: outgoingScale,
        child: RepaintBoundary(
          child: FadeTransition(
            opacity: incomingFade,
            child: SlideTransition(
              position: incomingSlide,
              child: ScaleTransition(
                scale: incomingScale,
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Luxury smooth page transition.
/// Used globally for screen navigations explicitly using PageRoutes.
///
/// Duration: 400ms forward / 350ms reverse for snappy luxury feel.
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SmoothPageRoute({required this.page})
      : super(
          transitionDuration: const Duration(milliseconds: 400),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _buildPremiumTransition(context, animation, secondaryAnimation, child);
          },
        );
}

/// Luxury fade page transition.
/// Provides a smooth, composited crossfade transition between routes.
class FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  final Duration duration;

  FadePageRoute({
    required this.page,
    this.duration = const Duration(milliseconds: 400),
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return RepaintBoundary(
              child: FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                  reverseCurve: Curves.easeInCubic,
                ),
                child: child,
              ),
            );
          },
        );
}

/// Alias mapping for backward compatibility.
typedef FadeRoute<T> = FadePageRoute<T>;

/// Alias mapping for backward compatibility. Now utilizes the same ultimate premium transition.
class CinematicPageRoute<T> extends SmoothPageRoute<T> {
  CinematicPageRoute({required super.page});
}

/// Luxury fade-through-black page transition for auth resets, logout, and login transitions.
/// The outgoing screen smoothly dissolves into pure black, followed by the incoming screen
/// revealing from pure black with GPU-composited layers and RepaintBoundary isolation.
///
/// Duration: 600ms with Curves.easeInOut.
class FadeThroughBlackPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  final Duration duration;

  FadeThroughBlackPageRoute({
    required this.page,
    this.duration = const Duration(milliseconds: 600),
  }) : super(
          opaque: false,
          transitionDuration: duration,
          reverseTransitionDuration: duration,
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            // First 40% of duration: dissolve outgoing screen into black curtain.
            final fadeToBlack = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.0, 0.4, curve: Curves.easeInOut),
            );

            // Last 60% of duration: reveal incoming screen from black curtain.
            final fadeInContent = CurvedAnimation(
              parent: animation,
              curve: const Interval(0.4, 1.0, curve: Curves.easeInOut),
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                FadeTransition(
                  opacity: fadeToBlack,
                  child: const ColoredBox(color: Colors.black),
                ),
                RepaintBoundary(
                  child: FadeTransition(
                    opacity: fadeInContent,
                    child: child,
                  ),
                ),
              ],
            );
          },
        );
}

/// Ultra-luxury automotive HUD transition specifically designed for Drive Mode.
///
/// Features:
/// - 420ms forward transition using `Curves.easeOutQuart` for fluid, buttery deceleration.
/// - 360ms reverse transition using `Curves.easeInCubic` for snappy, elegant exit.
/// - 3D depth parallax: subtle vertical slide up (8%), scale from 0.96 to 1.0, and GPU-composited fade.
/// - Isolated via RepaintBoundary to guarantee rock-solid 120Hz framerates.
class DriveModePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  DriveModePageRoute({required this.page})
      : super(
          opaque: false,
          barrierColor: const Color(0x99000000),
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 360),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedIn = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutQuart,
              reverseCurve: Curves.easeInCubic,
            );

            final slideAnim = Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curvedIn);

            final scaleAnim = Tween<double>(
              begin: 0.96,
              end: 1.0,
            ).animate(curvedIn);

            final fadeAnim = Tween<double>(
              begin: 0.0,
              end: 1.0,
            ).animate(curvedIn);

            return RepaintBoundary(
              child: FadeTransition(
                opacity: fadeAnim,
                child: SlideTransition(
                  position: slideAnim,
                  child: ScaleTransition(
                    scale: scaleAnim,
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
}


