import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'logger.dart';

/// Global crash & error boundary for Wavvy (Day 3 — Batch 1).
///
/// Uncaught framework errors (`FlutterError.onError`) and uncaught
/// platform/async errors (`PlatformDispatcher.instance.onError`) are logged
/// through [appLogger] and persisted to a local crash log (`wavvy_crash.log`)
/// in the app's documents directory. There is no external crash reporting yet
/// (`SENTRY_DSN` is empty), so the local log is the on-device diagnostic
/// fallback.
class CrashHandler {
  CrashHandler._();

  static const String _logFileName = 'wavvy_crash.log';
  static const int _maxLogBytes = 256 * 1024; // rotate once past 256 KB

  /// Installs the global handlers. Call exactly once from `main()`, after
  /// `WidgetsFlutterBinding.ensureInitialized()` and **before** `runApp`, so
  /// nothing can crash before the boundary exists.
  static void install() {
    // Framework errors: widget build failures, layout overflows, etc.
    FlutterError.onError = (FlutterErrorDetails details) {
      appLogger.e(
        'Unhandled framework error: ${details.exception}',
        error: details.exception,
        stackTrace: details.stack,
      );
      _persist(
        'FRAMEWORK',
        details.exception,
        details.stack,
        reason: details.library ?? details.context?.toString(),
      );
      // Preserve the default debug behavior (red screen) for developers.
      FlutterError.presentError(details);
    };

    // Uncaught async/platform errors outside the framework (zone failures).
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      appLogger.e(
        'Uncaught platform error: $error',
        error: error,
        stackTrace: stack,
      );
      _persist('PLATFORM', error, stack);
      return true; // Marked as handled — the app keeps running.
    };
  }

  /// Appends a formatted crash record to `wavvy_crash.log` (fire-and-forget).
  /// Never throws: a persistence failure is only logged to the console.
  static Future<void> _persist(
    String severity,
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    if (kIsWeb) return; // No local file system on the web target.

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File(p.join(dir.path, _logFileName));

      // Simple rotation: archive the current log before appending past the cap.
      if (await file.exists() && await file.length() >= _maxLogBytes) {
        final backup = File('${file.path}.1');
        if (await backup.exists()) {
          await backup.delete();
        }
        await file.rename(backup.path);
      }

      final buffer = StringBuffer()
        ..writeln('--- ${DateTime.now().toIso8601String()} [$severity] ---')
        ..writeln('reason: ${reason ?? 'n/a'}')
        ..writeln('error: $error')
        ..writeln('stackTrace: $stackTrace')
        ..writeln();

      await file.writeAsString(buffer.toString(), mode: FileMode.append);
    } catch (e) {
      appLogger.e('CrashHandler failed to persist crash log: $e');
    }
  }
}
