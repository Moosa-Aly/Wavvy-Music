import '../utils/logger.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'secure_http_client.dart';
import '../models/lyric_line.dart';

class LyricsService {
  final Map<String, List<LyricLine>> _cache = {};

  Future<List<LyricLine>> fetchLyrics(String title, String artist) async {
    final cacheKey = 'lyrics_${title}_$artist'.toLowerCase();
    
    // 1. Check RAM Cache
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    // 2. Check Disk Cache (SharedPreferences)
    try {
      final prefs = await SharedPreferences.getInstance();
      final diskData = prefs.getString(cacheKey);
      if (diskData != null) {
        final List<dynamic> decoded = json.decode(diskData);
        final cachedLyrics = decoded.map((e) => LyricLine(
          time: Duration(milliseconds: e['timeMs']),
          text: e['text'],
        )).toList();
        
        // Handle cached empty state
        if (cachedLyrics.isNotEmpty && cachedLyrics.first.time.inMilliseconds == -2) {
          _cache[cacheKey] = [];
          return [];
        }
        
        _cache[cacheKey] = cachedLyrics;
        return cachedLyrics;
      }
    } catch (e) {
      appLogger.d('Failed to load lyrics from disk cache: $e');
    }

    // 3. Fetch from Network
    try {
      final cleanTitle = _scrub(title);
      final cleanArtist = (artist.toLowerCase() == 'unknown' || artist.isEmpty) ? '' : _scrub(artist);
      final query = '$cleanTitle $cleanArtist'.trim();

      final uri = Uri.parse('https://lrclib.net/api/search?q=${Uri.encodeComponent(query)}');
      final response = await SecureHttpClient.get(uri);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        List<LyricLine> newLyrics = [];
        
        if (data.isNotEmpty) {
          final trackMatch = data[0];
          
          if (trackMatch['syncedLyrics'] != null && trackMatch['syncedLyrics'].toString().isNotEmpty) {
            newLyrics = _parseLRC(trackMatch['syncedLyrics']);
          } else if (trackMatch['plainLyrics'] != null && trackMatch['plainLyrics'].toString().isNotEmpty) {
            newLyrics = trackMatch['plainLyrics']
                .toString()
                .split('\n')
                .where((l) => l.trim().isNotEmpty)
                .map((text) => LyricLine(time: const Duration(milliseconds: -1), text: text))
                .toList();
          }
        }

        // Cache the result even if it's empty (in RAM for this session)
        _cache[cacheKey] = newLyrics;
        
        try {
          final prefs = await SharedPreferences.getInstance();
          if (newLyrics.isEmpty) {
            // Do not save empty lyrics to disk so it retries in the next session.
            // Remove any previously saved dummy marker if it exists.
            await prefs.remove(cacheKey);
          } else {
            final jsonToSave = json.encode(newLyrics.map((l) => {
              'timeMs': l.time.inMilliseconds,
              'text': l.text,
            }).toList());
            await prefs.setString(cacheKey, jsonToSave);
          }
        } catch (e) {
          appLogger.d('Failed to save lyrics to disk cache: $e');
        }
        return newLyrics;
      }
    } catch (e) {
      appLogger.d('Failed to fetch lyrics from network: $e');
    }

    return [];
  }

  List<LyricLine> _parseLRC(String lrc) {
    final lines = lrc.split('\n');
    final RegExp timeReg = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\]');
    final List<LyricLine> parsedLines = [];

    for (var line in lines) {
      final match = timeReg.firstMatch(line);
      if (match != null) {
        final min = int.parse(match.group(1)!);
        final sec = int.parse(match.group(2)!);
        final msStr = match.group(3)!;
        final ms = msStr.length == 2 ? int.parse(msStr) * 10 : int.parse(msStr);
        final text = line.substring(match.end).trim();

        if (text.isNotEmpty) {
          final duration = Duration(minutes: min, seconds: sec, milliseconds: ms);
          parsedLines.add(LyricLine(time: duration, text: text));
        }
      }
    }
    return parsedLines;
  }

  String _scrub(String s) {
    s = s.replaceAll(RegExp(r'\([^)]*\)'), ''); // Remove ( )
    s = s.replaceAll(RegExp(r'\[[^\]]*\]'), ''); // Remove [ ]
    s = s.replaceAll(RegExp(r'\.mp3|\.flac|\.m4a|\.wav', caseSensitive: false), ''); // Remove extensions
    return s.trim();
  }
}
