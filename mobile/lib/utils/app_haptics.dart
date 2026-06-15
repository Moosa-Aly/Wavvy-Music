import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter/widgets.dart';
import '../services/settings_service.dart';

/// Centralized haptic feedback utility for luxury interactions.
/// Obeys the user's global "Haptics Enabled" setting.
class AppHaptics {
  /// Check if haptics are globally enabled
  static bool _isEnabled(BuildContext context) {
    try {
      final settings = Provider.of<SettingsService>(context, listen: false);
      return settings.hapticsEnabled;
    } catch (e) {
      // Fallback in case it's called somewhere Provider isn't accessible
      return true;
    }
  }

  /// Very subtle click, used for standard list items and minor interactions.
  static Future<void> lightImpact(BuildContext context) async {
    if (_isEnabled(context)) {
      await HapticFeedback.lightImpact();
    }
  }

  /// Medium impact, used for play/pause or opening important dialogs.
  static Future<void> mediumImpact(BuildContext context) async {
    if (_isEnabled(context)) {
      await HapticFeedback.mediumImpact();
    }
  }

  /// Heavy impact, used for critical actions or deleting things.
  static Future<void> heavyImpact(BuildContext context) async {
    if (_isEnabled(context)) {
      await HapticFeedback.heavyImpact();
    }
  }

  /// Used when swiping through items or changing a selection in a menu/slider.
  static Future<void> selectionClick(BuildContext context) async {
    if (_isEnabled(context)) {
      await HapticFeedback.selectionClick();
    }
  }
}
