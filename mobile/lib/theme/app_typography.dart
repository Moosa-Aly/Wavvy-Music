import 'package:flutter/material.dart';

/// Wavvy Music typography system based on Inter font.
class AppTypography {
  AppTypography._();

  // ─── Display ───────────────────────────────────────────
  static const TextStyle displayLg = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 48,
    height: 56 / 48,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.96, // -0.02em
  );

  // ─── Headline ──────────────────────────────────────────
  static const TextStyle headlineLg = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 36,
    height: 44 / 36,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.72, // -0.02em
  );

  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 28,
    height: 36 / 28,
    fontWeight: FontWeight.w700,
  );

  // ─── Title ─────────────────────────────────────────────
  static const TextStyle titleLg = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.16, // 0.01em
  );

  static const TextStyle titleSm = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  // ─── Body ──────────────────────────────────────────────
  static const TextStyle bodyLg = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 16,
    height: 26 / 16,
    fontWeight: FontWeight.w300,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: 'Hanken Grotesk',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
  );

  // ─── Label ─────────────────────────────────────────────
  static const TextStyle labelLg = TextStyle(
    fontFamily: 'Space Mono',
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  );

  static const TextStyle labelMd = TextStyle(
    fontFamily: 'Space Mono',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: 'Space Mono',
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 2.4, // 0.15em widest tracking
  );
}
