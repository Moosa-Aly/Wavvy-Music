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
    return _buildPremiumTransition(context, animation, secondaryAnimation, child);
  }
}

/// Helper function that applies the premium 3D parallax depth transition.
Widget _buildPremiumTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  // 1. Incoming Animation (when this page is being pushed or popped)
  final curve = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutQuart, // Softer elegant ease out
    reverseCurve: Curves.easeInQuart, // Smooth ease out on reverse as well
  );

  final incomingFade = Tween<double>(begin: 0.0, end: 1.0).animate(curve);
  final incomingSlide = Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(curve);
  final incomingScale = Tween<double>(begin: 0.98, end: 1.0).animate(curve);

  Widget animatedChild = AnimatedBuilder(
    animation: curve,
    builder: (context, child) => Opacity(
      opacity: incomingFade.value,
      child: Transform(
        transform: Matrix4.identity()
          ..translate(0.0, incomingSlide.value.dy * MediaQuery.sizeOf(context).height)
          ..scale(incomingScale.value),
        alignment: Alignment.center,
        child: child,
      ),
    ),
    child: child,
  );

  // 2. Outgoing Animation (when another page is pushed on top of this one)
  final secondaryCurve = CurvedAnimation(
    parent: secondaryAnimation,
    curve: Curves.easeOutQuart,
    reverseCurve: Curves.easeInQuart,
  );
  
  final outgoingFade = Tween<double>(begin: 1.0, end: 0.3).animate(secondaryCurve);
  final outgoingScale = Tween<double>(begin: 1.0, end: 0.97).animate(secondaryCurve);
  
  return AnimatedBuilder(
    animation: secondaryCurve,
    builder: (context, child) => Opacity(
      opacity: outgoingFade.value,
      child: Transform.scale(
        scale: outgoingScale.value,
        child: child,
      ),
    ),
    child: animatedChild,
  );
}

/// Luxury smooth page transition.
/// Used globally for screen navigations explicitly using PageRoutes.
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SmoothPageRoute({required this.page})
      : super(
          transitionDuration: const Duration(milliseconds: 500),
          reverseTransitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return _buildPremiumTransition(context, animation, secondaryAnimation, child);
          },
        );
}

/// Alias mapping for backward compatibility. Now utilizes the same ultimate premium transition.
class CinematicPageRoute<T> extends SmoothPageRoute<T> {
  CinematicPageRoute({required super.page});
}
