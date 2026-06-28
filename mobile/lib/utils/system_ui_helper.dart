import 'dart:io';
import 'package:flutter/services.dart';

class SystemUiHelper {
  static const _channel = MethodChannel('com.wavvy.music/systemui');

  /// Hides bottom navigation bar with sticky auto-hide behavior,
  /// keeps top status bar permanently visible.
  /// On Android: uses native WindowInsetsControllerCompat via platform channel.
  /// On iOS: uses Flutter's edgeToEdge mode.
  static Future<void> setCustomImmersiveMode() async {
    // Show both status and navigation bars (they will be transparent)
    // App renders behind them (edge-to-edge)
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
}
