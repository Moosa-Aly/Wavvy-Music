import '../utils/logger.dart';

/// Audio fingerprinting service.
///
/// Currently returns null (falls back to filename-based matching).
/// When chromaprint .so is compiled for Android, this will invoke FFI to:
///   1. Decode MP3 to PCM via Android MediaCodec
///   2. Feed PCM to chromaprint → compressed fingerprint
///
/// For now the SmartFixerService falls back to MusicBrainz text search
/// when fingerprint is unavailable.
class FingerprintService {
  Future<String?> generateFingerprint(String filePath) async {
    appLogger.d('Fingerprint not yet implemented – using text search fallback');
    return null;
  }
}
