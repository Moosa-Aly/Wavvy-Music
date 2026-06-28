import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

/// Free AcoustID API client.
/// Register at https://acoustid.org/ to get a free API key.
/// Rate limit: 3 requests/sec.
class AcoustIdService {
  // TODO: Replace with your key from https://acoustid.org/api-key
  static const _apiKey = 'YOUR_ACOUSTID_API_KEY';
  static const _baseUrl = 'https://api.acoustid.org/v2/lookup';

  /// Look up a recording ID from a chromaprint fingerprint.
  /// Returns MusicBrainz recording ID string, or null.
  Future<String?> lookupRecordingId({
    required String fingerprint,
    required int durationSeconds,
  }) async {
    if (_apiKey == 'YOUR_ACOUSTID_API_KEY') {
      appLogger.w('AcoustID API key not set. Skipping fingerprint lookup.');
      return null;
    }

    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'client': _apiKey,
        'meta': 'recordings',
        'duration': durationSeconds.toString(),
        'fingerprint': fingerprint,
      });

      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      final results = data['results'] as List?;
      if (results == null || results.isEmpty) return null;

      // Best match by score
      double bestScore = 0;
      String? bestId;
      for (final r in results) {
        final score = (r['score'] as num?)?.toDouble() ?? 0;
        if (score > bestScore && score > 0.7) {
          bestScore = score;
          final recordings = r['recordings'] as List?;
          if (recordings != null && recordings.isNotEmpty) {
            bestId = recordings.first['id'] as String?;
          }
        }
      }
      return bestId;
    } catch (e) {
      appLogger.d('AcoustID lookup failed: $e');
      return null;
    }
  }
}
