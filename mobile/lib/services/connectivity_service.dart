import 'dart:async';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

class ConnectivityService {
  static Timer? _timer;
  static bool _isOnline = true;

  static bool get isOnline => _isOnline;

  static Future<bool> checkNow() async {
    try {
      final response = await http
          .get(Uri.parse('https://clients3.google.com/generate_204'))
          .timeout(const Duration(seconds: 5));
      _isOnline = response.statusCode == 204;
    } catch (_) {
      _isOnline = false;
    }
    return _isOnline;
  }

  /// Start periodic connectivity checks.
  /// Returns current status via [onChange].
  static void start({Duration interval = const Duration(seconds: 30), void Function(bool online)? onChange}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) async {
      final wasOnline = _isOnline;
      await checkNow();
      if (wasOnline != _isOnline) {
        appLogger.i('Connectivity changed: online=$_isOnline');
        onChange?.call(_isOnline);
      }
    });
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
