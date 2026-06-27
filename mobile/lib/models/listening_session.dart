import 'package:uuid/uuid.dart';

class ListeningSession {
  final String id;
  final String songId;
  final String songTitle;
  final String artist;
  final String? genre;
  final int songDurationMs;
  final int listenedDurationMs;
  final DateTime startedAt;
  final DateTime endedAt;
  final bool countedAsPlay;
  final bool synced;

  ListeningSession({
    String? id,
    required this.songId,
    required this.songTitle,
    required this.artist,
    this.genre,
    required this.songDurationMs,
    required this.listenedDurationMs,
    required this.startedAt,
    required this.endedAt,
    this.countedAsPlay = false,
    this.synced = false,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'song_id': songId,
      'song_title': songTitle,
      'artist': artist,
      'genre': genre,
      'song_duration_ms': songDurationMs,
      'listened_duration_ms': listenedDurationMs,
      'started_at': startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
      'counted_as_play': countedAsPlay ? 1 : 0,
      'synced': synced ? 1 : 0,
    };
  }

  factory ListeningSession.fromMap(Map<String, dynamic> map) {
    return ListeningSession(
      id: map['id'] as String,
      songId: map['song_id'] as String,
      songTitle: map['song_title'] as String,
      artist: map['artist'] as String,
      genre: map['genre'] as String?,
      songDurationMs: map['song_duration_ms'] as int,
      listenedDurationMs: map['listened_duration_ms'] as int,
      startedAt: DateTime.parse(map['started_at'] as String),
      endedAt: DateTime.parse(map['ended_at'] as String),
      countedAsPlay: (map['counted_as_play'] as int) == 1,
      synced: (map['synced'] as int) == 1,
    );
  }

  ListeningSession copyWith({
    String? id,
    String? songId,
    String? songTitle,
    String? artist,
    String? genre,
    int? songDurationMs,
    int? listenedDurationMs,
    DateTime? startedAt,
    DateTime? endedAt,
    bool? countedAsPlay,
    bool? synced,
  }) {
    return ListeningSession(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      songTitle: songTitle ?? this.songTitle,
      artist: artist ?? this.artist,
      genre: genre ?? this.genre,
      songDurationMs: songDurationMs ?? this.songDurationMs,
      listenedDurationMs: listenedDurationMs ?? this.listenedDurationMs,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      countedAsPlay: countedAsPlay ?? this.countedAsPlay,
      synced: synced ?? this.synced,
    );
  }
}
