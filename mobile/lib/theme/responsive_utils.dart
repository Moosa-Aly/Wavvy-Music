import 'package:flutter/material.dart';

enum ScreenSize { small, medium, large }

class ResponsiveUtils {
  // Breakpoints
  static const double _smallBreakpoint = 430.0;
  static const double _largeBreakpoint = 600.0;

  static ScreenSize getScreenSize(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < _smallBreakpoint) {
      return ScreenSize.small;
    } else if (width > _largeBreakpoint) {
      return ScreenSize.large;
    }
    return ScreenSize.medium;
  }

  static bool isSmallPhone(BuildContext context) => getScreenSize(context) == ScreenSize.small;
  static bool isTablet(BuildContext context) => getScreenSize(context) == ScreenSize.large;

  // Scales a value based on a base width of 400 (roughly normal phone width)
  static double scale(BuildContext context, double baseValue) {
    return baseValue * scaleFactor(context);
  }

  static double scaleFactor(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Don't scale up infinitely on tablets to avoid huge text
    return (width / 400.0).clamp(0.85, 1.2); 
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
