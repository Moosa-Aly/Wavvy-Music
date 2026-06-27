import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/listening_session.dart';
import '../models/wrapped_data.dart';
import 'database_helper.dart';
import 'auth_service.dart';
import '../utils/logger.dart';

class ListeningStatsService extends ChangeNotifier {
  final AuthService _authService;
  Timer? _syncTimer;

  ListeningStatsService(this._authService) {
    _startBackgroundSync();
  }

  void _startBackgroundSync() {
    _syncTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      syncSessionsToSupabase();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> syncSessionsToSupabase() async {
    final user = _authService.firebaseUser;
    if (user == null) return;

    try {
      final unsynced = await DatabaseHelper.instance.getUnsyncedSessions();
      if (unsynced.isEmpty) return;

      final client = Supabase.instance.client;
      final payload = unsynced.map((s) {
        final map = s.toMap();
        map['user_uid'] = user.uid;
        map.remove('synced'); // the db doesn't need local sync tracking flag
        return map;
      }).toList();

      await client.from('listening_sessions').upsert(payload, onConflict: 'id');

      // Mark as synced locally
      await DatabaseHelper.instance.markSessionsAsSynced(unsynced.map((s) => s.id).toList());
      appLogger.i('Synced ${unsynced.length} listening sessions to Supabase');
    } catch (e) {
      appLogger.e('Failed to sync listening sessions: $e');
    }
  }

  Future<int> getCurrentStreak() async {
    final sessions = await DatabaseHelper.instance.getSessionsInDateRange(
      DateTime.now().subtract(const Duration(days: 60)), 
      DateTime.now()
    );

    if (sessions.isEmpty) return 0;

    final today = DateTime.now();
    int streak = 0;
    
    // Convert to distinct days with activity
    final activeDays = <String>{};
    for (final s in sessions) {
      activeDays.add(DateFormat('yyyy-MM-dd').format(s.startedAt));
    }

    // Start checking from today backwards
    for (int i = 0; i < 60; i++) {
      final checkDate = today.subtract(Duration(days: i));
      final dateStr = DateFormat('yyyy-MM-dd').format(checkDate);
      
      if (activeDays.contains(dateStr)) {
        streak++;
      } else {
        // If it's today and no activity yet, don't break streak, just check yesterday
        if (i == 0) continue;
        break;
      }
    }

    return streak;
  }

  Future<RecapData> generateWeeklyRecap() async {
    final now = DateTime.now();
    // Go to previous Sunday 11:59 PM (end of last week)
    final endOfWeek = now.subtract(Duration(days: now.weekday % 7)).copyWith(hour: 23, minute: 59, second: 59);
    // Go back 7 days to get Monday 12:00 AM
    final startOfWeek = endOfWeek.subtract(const Duration(days: 6)).copyWith(hour: 0, minute: 0, second: 0);
    
    return _generateRecap(RecapPeriod.weekly, startOfWeek, endOfWeek);
  }

  Future<RecapData> generateMonthlyRecap() async {
    final now = DateTime.now();
    final firstDayOfCurrentMonth = DateTime(now.year, now.month, 1);
    
    // End of previous month
    final endOfMonth = firstDayOfCurrentMonth.subtract(const Duration(seconds: 1));
    // Start of previous month
    final startOfMonth = DateTime(endOfMonth.year, endOfMonth.month, 1);

    return _generateRecap(RecapPeriod.monthly, startOfMonth, endOfMonth);
  }

  Future<RecapData> _generateRecap(RecapPeriod period, DateTime start, DateTime end) async {
    final sessions = await DatabaseHelper.instance.getSessionsInDateRange(start, end);
    
    int totalListeningMs = 0;
    int totalSongsPlayed = 0;
    final uniqueSongs = <String>{};
    final uniqueArtists = <String>{};
    
    final songStats = <String, SongStat>{};
    final artistStats = <String, ArtistStat>{};
    final genreStats = <String, int>{};
    
    final hourlyDistribution = <int, int>{};
    final dailyDistribution = <String, int>{};
    int longestSession = 0;

    for (int i = 0; i < 24; i++) hourlyDistribution[i] = 0;
    
    final daysOfWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (final day in daysOfWeek) dailyDistribution[day] = 0;

    for (final session in sessions) {
      totalListeningMs += session.listenedDurationMs;
      
      if (session.listenedDurationMs > longestSession) {
        longestSession = session.listenedDurationMs;
      }
      
      hourlyDistribution[session.startedAt.hour] = (hourlyDistribution[session.startedAt.hour] ?? 0) + session.listenedDurationMs;
      
      final dayStr = DateFormat('E').format(session.startedAt); // Mon, Tue, etc
      dailyDistribution[dayStr] = (dailyDistribution[dayStr] ?? 0) + session.listenedDurationMs;

      if (session.countedAsPlay) {
        totalSongsPlayed++;
        uniqueSongs.add(session.songId);
        uniqueArtists.add(session.artist);

        // Song stat
        if (!songStats.containsKey(session.songId)) {
          songStats[session.songId] = SongStat(title: session.songTitle, artist: session.artist, listenedDurationMs: 0, playCount: 0);
        }
        final sStat = songStats[session.songId]!;
        songStats[session.songId] = SongStat(
          title: sStat.title, 
          artist: sStat.artist, 
          listenedDurationMs: sStat.listenedDurationMs + session.listenedDurationMs, 
          playCount: sStat.playCount + 1
        );

        // Artist stat
        if (!artistStats.containsKey(session.artist)) {
          artistStats[session.artist] = ArtistStat(name: session.artist, listenedDurationMs: 0, trackCount: 0);
        }
        final aStat = artistStats[session.artist]!;
        artistStats[session.artist] = ArtistStat(
          name: aStat.name,
          listenedDurationMs: aStat.listenedDurationMs + session.listenedDurationMs,
          trackCount: aStat.trackCount + 1
        );

        // Genre stat
        final genre = session.genre ?? 'Unknown';
        genreStats[genre] = (genreStats[genre] ?? 0) + session.listenedDurationMs;
      }
    }

    final topSongs = songStats.values.toList()..sort((a, b) => b.listenedDurationMs.compareTo(a.listenedDurationMs));
    final topArtists = artistStats.values.toList()..sort((a, b) => b.listenedDurationMs.compareTo(a.listenedDurationMs));
    
    final sortedGenres = genreStats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topGenres = sortedGenres.take(5).map((e) {
      final percentage = totalListeningMs > 0 ? (e.value / totalListeningMs * 100).round() : 0;
      return GenreStat(name: e.key, listenedDurationMs: e.value, percentage: percentage);
    }).toList();

    int streak = await getCurrentStreak();

    // Previous period diff calculation omitted for brevity (requires fetching older data)
    
    return RecapData(
      period: period,
      startDate: start,
      endDate: end,
      totalListeningMs: totalListeningMs,
      totalSongsPlayed: totalSongsPlayed,
      uniqueSongsPlayed: uniqueSongs.length,
      uniqueArtistsListened: uniqueArtists.length,
      topSongs: topSongs.take(5).toList(),
      topArtists: topArtists.take(5).toList(),
      topGenres: topGenres,
      hourlyDistribution: hourlyDistribution,
      dailyDistribution: dailyDistribution,
      longestSessionMs: longestSession,
      averageSessionMs: sessions.isEmpty ? 0 : (totalListeningMs ~/ sessions.length),
      listeningChangePercent: 0, // Mocked for now
      currentStreak: streak,
    );
  }
}
