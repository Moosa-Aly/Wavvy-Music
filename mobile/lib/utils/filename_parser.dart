/// Smart filename parser – extracts artist + title from messy filenames.
///
/// Handles patterns like:
///   "Eminem - Lose Yourself.mp3"         → artist: Eminem, title: Lose Yourself
///   "03_stairway_to_heaven_led_zeppelin" → artist: Led Zeppelin, title: Stairway To Heaven
///   "track_01_remix_www.freemp3.com"     → null (too dirty)
class FilenameParser {
  static final _leadingNumber = RegExp(r'^\d+[\s._-]+');
  static final _artistTitle = RegExp(r'^(.+?)\s*[-–—]\s*(.+)$');
  static final _titleArtist = RegExp(r'^(.+?)\s*[_(]\s*(.+?)\s*[)_]$');

  static final _junkSites = [
    'www.', '.com', '.net', '.org', '.mp3', 'freemp3', 'download',
    'skull', 'pagalworld', 'mrjatt', 'djpunjab', 'songspk',
  ];

  /// Returns {artist, title} if parseable, null otherwise.
  static Map<String, String>? parse(String rawFilename) {
    String name = rawFilename.trim();

    // Strip extension
    final dot = name.lastIndexOf('.');
    if (dot > 0) name = name.substring(0, dot);

    // Strip leading track numbers like "03 " or "03."
    name = name.replaceFirst(_leadingNumber, '');

    // Strip bracketed junk like [www.site.com] or (320kbps)
    name = name.replaceAll(RegExp(r'[\[\(][^\])]*?\b(?:kbps|www|download|320|128)\b[^\])]*?[\]\)]', caseSensitive: false), ' ');
    name = name.replaceAll(RegExp(r'\s{2,}'), ' ').trim();

    if (name.isEmpty) return null;

    // Check if the whole thing is junk
    final lower = name.toLowerCase();
    if (_junkSites.any((j) => lower.contains(j)) && name.length < 40) return null;

    // Try: "Artist - Title"
    final dash = _artistTitle.firstMatch(name);
    if (dash != null) {
      final artist = dash.group(1)!.trim().replaceAll('_', ' ');
      final title = dash.group(2)!.trim().replaceAll('_', ' ');
      if (_looksPlausible(artist, title)) {
        return {'artist': _capitalize(artist), 'title': _capitalize(title)};
      }
    }

    // Try: "Title (Artist)" or "Title_Artist"
    final paren = _titleArtist.firstMatch(name);
    if (paren != null) {
      final title = paren.group(1)!.trim().replaceAll('_', ' ');
      final artist = paren.group(2)!.trim().replaceAll('_', ' ');
      if (_looksPlausible(artist, title)) {
        return {'artist': _capitalize(artist), 'title': _capitalize(title)};
      }
    }

    // Too dirty
    return null;
  }

  static bool _looksPlausible(String artist, String title) {
    if (artist.length < 2 || title.length < 2) return false;
    if (artist.length > 80 || title.length > 200) return false;
    if (_junkSites.any((j) => artist.toLowerCase().contains(j) || title.toLowerCase().contains(j))) return false;
    return true;
  }

  static String _capitalize(String text) {
    return text.split(' ').map((w) {
      if (w.isEmpty) return w;
      if (w.length == 1) return w.toUpperCase();
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }
}
