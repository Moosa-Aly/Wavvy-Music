import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

/// Free, open-source MusicBrainz API client.
/// Rate limit: 1 request/sec. Add User-Agent header.
class MusicBrainzService {
  static const _baseUrl = 'https://musicbrainz.org/ws/2';
  static const _userAgent = 'WavvyMusic/1.0 (wavvy-music-app)';

  /// Search for a recording by artist + title.
  Future<Map<String, dynamic>?> searchByArtistTitle(String artist, String title) async {
    try {
      // Try exact match first
      final query = Uri.encodeComponent('"$title" AND artist:"$artist"');
      final uri = Uri.parse('$_baseUrl/recording/?query=$query&fmt=json&limit=3');

      var response = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 15));

      // If exact match fails, try title-only fuzzy search
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final recordings = data['recordings'] as List?;
        if (recordings != null && recordings.isNotEmpty) {
          return _extractMetadata(recordings.first);
        }
      }

      // Fallback: title-only search (no artist requirement)
      final fuzzyQuery = Uri.encodeComponent(title);
      final fuzzyUri = Uri.parse('$_baseUrl/recording/?query=$fuzzyQuery&fmt=json&limit=5');
      response = await http.get(fuzzyUri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final recordings = data['recordings'] as List?;
        if (recordings != null && recordings.isNotEmpty) {
          for (final record in recordings) {
            final metadata = _extractMetadata(record);
            if (_isMatchSimilar(title, metadata['title'] as String)) {
              return metadata;
            }
          }
        }
      }

      return null;
    } catch (e) {
      appLogger.d('MusicBrainz search failed: $e');
      return null;
    }
  }

  bool _isMatchSimilar(String query, String result) {
    final qWords = query.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+')).where((w) => w.length > 2).toSet();
    final rWords = result.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(RegExp(r'\s+')).toSet();
    
    if (qWords.isEmpty) return true; // Can't reliably check
    
    int matches = 0;
    for (final w in qWords) {
      if (rWords.contains(w)) matches++;
    }
    
    final similarity = matches / qWords.length;
    return similarity >= 0.5; // At least half the meaningful words must match
  }

  /// Lookup recording by MusicBrainz ID.
  Future<Map<String, dynamic>?> lookupById(String recordingId) async {
    try {
      final uri = Uri.parse('$_baseUrl/recording/$recordingId')
          .replace(queryParameters: {'inc': 'artists+releases+genres+tags', 'fmt': 'json'});

      final response = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      return _extractMetadata(data);
    } catch (e) {
      appLogger.d('MusicBrainz lookup failed: $e');
      return null;
    }
  }

  Map<String, dynamic> _extractMetadata(Map<String, dynamic> raw) {
    final title = raw['title'] as String? ?? '';

    // Extract artist credit
    String artist = '';
    final credits = raw['artist-credit'] as List?;
    if (credits != null) {
      artist = credits.map((c) {
        if (c is Map) return (c['name'] ?? c['artist']?['name'] ?? '') as String;
        return '';
      }).where((s) => s.isNotEmpty).join(', ');
    }

    // Album & release group ID
    String? album;
    String? releaseGroupId;
    final releases = raw['releases'] as List?;
    if (releases != null && releases.isNotEmpty) {
      album = releases.first['title'] as String?;
      releaseGroupId = releases.first['release-group']?['id'] as String?;
    }

    // Year from first release date
    String year = '';
    if (releases != null && releases.isNotEmpty) {
      final date = releases.first['date'] as String?;
      if (date != null && date.length >= 4) {
        year = date.substring(0, 4);
      }
    }

    // Genre from tags
    String genre = '';
    final tags = raw['tags'] as List?;
    if (tags != null) {
      genre = tags.map((t) => t['name'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .take(3)
          .join(', ');
    }

    return {
      'title': title,
      'artist': artist.isNotEmpty ? artist : 'Unknown Artist',
      'album': album ?? '',
      'year': year,
      'genre': genre,
      'releaseGroupId': releaseGroupId ?? '',
    };
  }
}
