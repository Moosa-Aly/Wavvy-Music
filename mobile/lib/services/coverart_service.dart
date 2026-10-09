import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';
import 'music_cache_service.dart';

/// Free cover art download service.
/// Sources: Cover Art Archive (via MusicBrainz) + iTunes Search API fallback.
class CoverArtService {
  /// Try Cover Art Archive first (free, no key, high quality).
  Future<Uint8List?> fromMusicBrainz(String releaseGroupId) async {
    try {
      final uri = Uri.parse(
        'https://coverartarchive.org/release-group/$releaseGroupId/front-500',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200 && response.bodyBytes.length > 1024) {
        return response.bodyBytes;
      }
    } catch (e) {
      appLogger.d('Cover Art Archive failed: $e');
    }
    return null;
  }

  /// Fallback: iTunes Search API (free, public, no key).
  Future<Uint8List?> fromiTunes(String artist, String album) async {
    try {
      final cleanArtist = artist.replaceAll(RegExp(r'[^\w\s]'), ' ').trim();
      final cleanAlbum = album.replaceAll(RegExp(r'[^\w\s]'), ' ').trim();

      final query = Uri.encodeComponent('$cleanArtist $cleanAlbum');
      final uri = Uri.parse(
        'https://itunes.apple.com/search?term=$query&entity=album&limit=1',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;

      final data = json.decode(response.body);
      final results = data['results'] as List?;
      if (results == null || results.isEmpty) return null;

      final artworkUrl = results.first['artworkUrl100'] as String?;
      if (artworkUrl == null) return null;

      // Replace 100x100 with 600x600 for high-res
      final hqUrl = artworkUrl.replaceAll('100x100', '600x600');
      final imgResponse = await http.get(Uri.parse(hqUrl)).timeout(const Duration(seconds: 15));
      if (imgResponse.statusCode == 200 && imgResponse.bodyBytes.length > 1024) {
        return imgResponse.bodyBytes;
      }
    } catch (e) {
      appLogger.d('iTunes cover art failed: $e');
    }
    return null;
  }

  /// Generic search — tries single query across both sources.
  Future<Uint8List?> searchCover(String artist, String album) async {
    return await fromiTunes(artist, album);
  }

  /// Tier 4 Disk Artwork Cache integration:
  /// Checks local disk cache first, falling back to network fetch,
  /// then saving atomically to disk without storing BLOBs in SQLite.
  Future<Uint8List?> fetchAndCacheCover({
    required String songId,
    required String artist,
    required String album,
    String? releaseGroupId,
  }) async {
    // 1. Check Tier 4 Disk Artwork Cache
    final cached = await MusicCacheService.instance.getCachedArtworkBytes(songId);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    // 2. Fetch from remote sources
    Uint8List? bytes;
    if (releaseGroupId != null && releaseGroupId.isNotEmpty) {
      bytes = await fromMusicBrainz(releaseGroupId);
    }
    bytes ??= await fromiTunes(artist, album);

    // 3. Atomically persist to disk thumbnail cache
    if (bytes != null && bytes.isNotEmpty) {
      try {
        await MusicCacheService.instance.saveArtworkAtomically(
          songId: songId,
          bytes: bytes,
        );
      } catch (e) {
        appLogger.w('CoverArtService: Failed to cache artwork to disk: $e');
      }
    }

    return bytes;
  }
}
