import 'package:flutter/foundation.dart';

enum RecapPeriod {
  weekly,
  monthly,
  yearly
}

class SongStat {
  final String title;
  final String artist;
  final int listenedDurationMs;
  final int playCount;

  SongStat({
    required this.title,
    required this.artist,
    required this.listenedDurationMs,
    required this.playCount,
  });
}

class ArtistStat {
  final String name;
  final int listenedDurationMs;
  final int trackCount;

  ArtistStat({
    required this.name,
    required this.listenedDurationMs,
    required this.trackCount,
  });
}

class GenreStat {
  final String name;
  final int listenedDurationMs;
  final int percentage;

  GenreStat({
    required this.name,
    required this.listenedDurationMs,
    required this.percentage,
  });
}

class RecapData {
  final RecapPeriod period;
  final DateTime startDate;
  final DateTime endDate;
  
  // Core metrics
  final int totalListeningMs;
  final int totalSongsPlayed; // Only those that crossed play count threshold
  final int uniqueSongsPlayed;
  final int uniqueArtistsListened;
  
  // Rankings
  final List<SongStat> topSongs;
  final List<ArtistStat> topArtists;
  final List<GenreStat> topGenres;
  
  // Patterns
  final Map<int, int> hourlyDistribution; // Hour (0-23) -> durationMs
  final Map<String, int> dailyDistribution; // Day ("Mon", etc) -> durationMs
  final int longestSessionMs;
  final int averageSessionMs;
  
  // Comparisons vs previous
  final double listeningChangePercent;
  final int currentStreak;

  RecapData({
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.totalListeningMs,
    required this.totalSongsPlayed,
    required this.uniqueSongsPlayed,
    required this.uniqueArtistsListened,
    required this.topSongs,
    required this.topArtists,
    required this.topGenres,
    required this.hourlyDistribution,
    required this.dailyDistribution,
    required this.longestSessionMs,
    required this.averageSessionMs,
    required this.listeningChangePercent,
    required this.currentStreak,
  });

  bool get isEmpty => totalListeningMs == 0;
}
