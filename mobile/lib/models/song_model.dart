import 'dart:typed_data';

enum SongSource {
  local,
  googleDrive,
}

class SongModel {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final int? durationMs; // nullable for Drive initially
  String? filePath;
  final int? fileSize;
  final String? genre;
  final SongSource source;
  final String? driveFileId;
  bool isDownloaded;
  String? playableUrl;
  Uint8List? audioBytes;
  Uint8List? artworkBytes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  int playCount;
  DateTime? lastPlayedAt;

  SongModel({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    this.durationMs,
    this.filePath,
    this.fileSize,
    this.genre,
    required this.source,
    this.driveFileId,
    this.isDownloaded = true,
    this.playableUrl,
    this.audioBytes,
    this.artworkBytes,
    this.createdAt,
    this.updatedAt,
    this.playCount = 0,
    this.lastPlayedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'durationMs': durationMs,
      'filePath': filePath,
      'fileSize': fileSize,
      'genre': genre,
      'source': source == SongSource.local ? 0 : 1,
      'driveFileId': driveFileId,
      'isDownloaded': isDownloaded ? 1 : 0,
      'playableUrl': playableUrl,
      'createdAt': createdAt?.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'playCount': playCount,
      'lastPlayedAt': lastPlayedAt?.millisecondsSinceEpoch,
      // NOTE: artworkBytes is NOT stored in SQLite — fetched on-demand during scan
    };
  }

  factory SongModel.fromMap(Map<String, dynamic> map) {
    return SongModel(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'Unknown',
      artist: (map['artist'] as String?) ?? 'Unknown Artist',
      album: map['album'] as String?,
      durationMs: map['durationMs'] as int?,
      filePath: map['filePath'] as String?,
      fileSize: map['fileSize'] as int?,
      genre: map['genre'] as String?,
      source: (map['source'] == null || map['source'] == 0)
          ? SongSource.local
          : SongSource.googleDrive,
      driveFileId: map['driveFileId'] as String?,
      isDownloaded: map['isDownloaded'] == null ? true : (map['isDownloaded'] as int) == 1,
      playableUrl: map['playableUrl'] as String?,
      artworkBytes: map['artworkBytes'] as Uint8List?,
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int)
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
          : null,
      playCount: (map['playCount'] as int?) ?? 0,
      lastPlayedAt: map['lastPlayedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastPlayedAt'] as int)
          : null,
    );
  }

  // Helper getter for formatted duration
  String get formattedDuration {
    if (durationMs == null) return '--:--';
    final duration = Duration(milliseconds: durationMs!);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  // Helper getter for formatted file size
  String get formattedSize {
    if (fileSize == null) return 'Unknown size';
    final kb = fileSize! / 1024;
    final mb = kb / 1024;
    if (mb > 1) {
      return '${mb.toStringAsFixed(2)} MB';
    }
    return '${kb.toStringAsFixed(2)} KB';
  }

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    int? durationMs,
    String? filePath,
    int? fileSize,
    String? genre,
    SongSource? source,
    String? driveFileId,
    bool? isDownloaded,
    String? playableUrl,
    Uint8List? audioBytes,
    Uint8List? artworkBytes,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? playCount,
    DateTime? lastPlayedAt,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      durationMs: durationMs ?? this.durationMs,
      filePath: filePath ?? this.filePath,
      fileSize: fileSize ?? this.fileSize,
      genre: genre ?? this.genre,
      source: source ?? this.source,
      driveFileId: driveFileId ?? this.driveFileId,
      isDownloaded: isDownloaded ?? this.isDownloaded,
      playableUrl: playableUrl ?? this.playableUrl,
      audioBytes: audioBytes ?? this.audioBytes,
      artworkBytes: artworkBytes ?? this.artworkBytes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      playCount: playCount ?? this.playCount,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
    );
  }
}

