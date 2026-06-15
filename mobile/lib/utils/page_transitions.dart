import 'package:flutter/material.dart';

/// The ultimate premium transition style for Wavvy Music.
/// It uses a 3D parallax depth effect: the incoming page scales up and fades in 
/// while sliding slightly from the bottom, while the outgoing page scales down and 
/// fades out into the background.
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
    return _buildPremiumTransition(animation, secondaryAnimation, child);
  }
}

/// Helper function that applies the premium 3D parallax depth transition.
Widget _buildPremiumTransition(
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  // 1. Incoming Animation (when this page is being pushed or popped)
  final curve = CurvedAnimation(
    parent: animation,
    curve: const Cubic(0.2, 0.8, 0.0, 1.0), // Elegant ease out
    reverseCurve: const Cubic(0.4, 0.0, 0.8, 0.2), // Smooth ease in
  );

  final incomingFade = Tween<double>(begin: 0.0, end: 1.0).animate(
    CurvedAnimation(parent: curve, curve: const Interval(0.0, 1.0, curve: Curves.easeOut)),
  );
  final incomingSlide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(curve);
  final incomingScale = Tween<double>(begin: 0.98, end: 1.0).animate(curve);

  Widget animatedChild = FadeTransition(
    opacity: incomingFade,
    child: SlideTransition(
      position: incomingSlide,
      child: ScaleTransition(
        scale: incomingScale,
        child: child,
      ),
    ),
  );

  // 2. Outgoing Animation (when another page is pushed on top of this one)
  final secondaryCurve = CurvedAnimation(
    parent: secondaryAnimation,
    curve: const Cubic(0.2, 0.8, 0.0, 1.0),
    reverseCurve: const Cubic(0.4, 0.0, 0.8, 0.2),
  );
  
  final outgoingFade = Tween<double>(begin: 1.0, end: 0.0).animate(
    CurvedAnimation(parent: secondaryCurve, curve: const Interval(0.0, 0.8, curve: Curves.easeOut)),
  );
  final outgoingScale = Tween<double>(begin: 1.0, end: 0.97).animate(secondaryCurve);
  
  return FadeTransition(
    opacity: outgoingFade,
    child: ScaleTransition(
      scale: outgoingScale,
      child: animatedChild,
    ),
  );
}

/// Luxury smooth page transition.
/// Used globally for screen navigations explicitly using PageRoutes.
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SmoothPageRoute({required this.page})
      : super(
          transitionDuration: const Duration(milliseconds: 400),
          reverseTransitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _buildPremiumTransition(animation, secondaryAnimation, child);
          },
        );
}

/// Alias mapping for backward compatibility. Now utilizes the same ultimate premium transition.
class CinematicPageRoute<T> extends SmoothPageRoute<T> {
  CinematicPageRoute({required super.page});
}
