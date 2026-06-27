import 'dart:io';
import 'package:flutter/services.dart';

class SystemUiHelper {
  static const _channel = MethodChannel('com.wavvy.music/systemui');

  /// Hides bottom navigation bar with sticky auto-hide behavior,
  /// keeps top status bar permanently visible.
  /// On Android: uses native WindowInsetsControllerCompat via platform channel.
  /// On iOS: uses Flutter's SystemChrome.
  static Future<void> setCustomImmersiveMode() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('setBottomNavHiddenSticky');
      } catch (e) {
        // Fallback to Flutter's manual mode if native call fails
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top],
        );
        // Fallback to Flutter's edgeToEdge mode if native call fails
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      }
    } else {
      // iOS and other platforms
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.manual,
        overlays: [SystemUiOverlay.top],
      );
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }
}
