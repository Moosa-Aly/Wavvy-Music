import 'package:flutter/material.dart';

/// Wavvy Music brand color palette extracted from Stitch designs.
/// Dark-first design with warm orange accent tones.
class AppColors {
  AppColors._();

  // ─── Primary ───────────────────────────────────────────
  static const Color primary = Color(0xFFFFB59C);
  static const Color primaryContainer = Color(0xFFFF5F1F);
  static const Color onPrimary = Color(0xFF5C1900);
  static const Color onPrimaryContainer = Color(0xFF561700);
  static const Color primaryFixed = Color(0xFFFFDBCF);
  static const Color primaryFixedDim = Color(0xFFFFB59C);
  static const Color inversePrimary = Color(0xFFAB3600);

  // ─── Secondary ─────────────────────────────────────────
  static const Color secondary = Color(0xFFC8C6C5);
  static const Color secondaryContainer = Color(0xFF474747);
  static const Color onSecondary = Color(0xFF303030);
  static const Color onSecondaryContainer = Color(0xFFB6B5B4);
  static const Color secondaryFixed = Color(0xFFE4E2E1);
  static const Color secondaryFixedDim = Color(0xFFC8C6C5);

  // ─── Tertiary ──────────────────────────────────────────
  static const Color tertiary = Color(0xFFFFB59D);
  static const Color tertiaryContainer = Color(0xFFC6846E);
  static const Color onTertiary = Color(0xFF512313);
  static const Color onTertiaryContainer = Color(0xFF4C2010);
  static const Color tertiaryFixed = Color(0xFFFFDBD0);
  static const Color tertiaryFixedDim = Color(0xFFFFB59D);

  // ─── Surface & Background ─────────────────────────────
  static const Color background = Color(0xFF0C0C0C);
  static const Color surface = Color(0xFF0C0C0C);
  static const Color surfaceDim = Color(0xFF0C0C0C);
  static const Color surfaceBright = Color(0xFF3A3939);
  static const Color surfaceCard = Color(0xFF1E1E1E);
  static const Color surfaceContainer = Color(0xFF121212);
  static const Color surfaceContainerLow = Color(0xFF181818);
  static const Color surfaceContainerHigh = Color(0xFF242424);
  static const Color surfaceContainerHighest = Color(0xFF2E2E2E);
  static const Color surfaceContainerLowest = Color(0xFF050505);
  static const Color surfaceVariant = Color(0xFF353534);
  static const Color surfaceTint = Color(0xFFFFB59C);

  // ─── On Surface ────────────────────────────────────────
  static const Color onSurface = Color(0xFFE5E2E1);
  static const Color onSurfaceVariant = Color(0xFFE3BFB3);
  static const Color onBackground = Color(0xFFE5E2E1);
  static const Color inverseSurface = Color(0xFFE5E2E1);
  static const Color inverseOnSurface = Color(0xFF313030);

  // ─── Error ─────────────────────────────────────────────
  static const Color error = Color(0xFFFFB4AB);
  static const Color errorContainer = Color(0xFF93000A);
  static const Color onError = Color(0xFF690005);
  static const Color onErrorContainer = Color(0xFFFFDAD6);

  // ─── Outline ───────────────────────────────────────────
  static const Color outline = Color(0xFFAA897F);
  static const Color outlineVariant = Color(0xFF5B4138);

  // ─── Accent Colors ─────────────────────────────────────
  static const Color successGreen = Color(0xFF4CAF50);
  static const Color driveBlue = Color(0xFF2196F3);
  static const Color driveYellow = Color(0xFFFFC107);

  // ─── Gradients ─────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryContainer, primary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [surfaceContainer, background],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient subtleDivider = LinearGradient(
    colors: [Colors.transparent, Color(0x1AFFFFFF), Colors.transparent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}
