import 'package:flutter/material.dart';

enum ScreenSize { small, medium, large }

class ResponsiveUtils {
  // Breakpoints
  static const double _smallBreakpoint = 430.0;
  static const double _largeBreakpoint = 600.0;

  static ScreenSize getScreenSize(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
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
    final width = MediaQuery.of(context).size.width;
    // Don't scale up infinitely on tablets to avoid huge text
    final scaleFactor = (width / 400.0).clamp(0.85, 1.2); 
    return baseValue * scaleFactor;
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
