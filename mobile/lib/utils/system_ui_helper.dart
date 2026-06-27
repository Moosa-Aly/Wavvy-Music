import 'dart:io';
import 'package:flutter/services.dart';

class SystemUiHelper {
  static const _channel = MethodChannel('com.wavvy.music/systemui');

  /// Hides bottom navigation bar with sticky auto-hide behavior,
  /// keeps top status bar permanently visible.
  /// On Android: uses native WindowInsetsControllerCompat via platform channel.
  /// On iOS: uses Flutter's edgeToEdge mode.
  static Future<void> setCustomImmersiveMode() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('setBottomNavHiddenSticky');
      } catch (e) {
        // Fallback: only show status bar, hide nav bar
        await SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top],
        );
      }
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }
}
