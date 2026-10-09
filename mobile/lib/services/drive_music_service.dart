import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../utils/logger.dart';
import '../models/song_model.dart';
import 'auth_service.dart';
import 'database_helper.dart';
import 'music_cache_service.dart';

class DriveMusicService {
  final AuthService _authService;

  DriveMusicService(this._authService);

  Future<List<Map<String, dynamic>>> fetchDriveAudioFiles({String? pageToken}) async {
    final token = await _authService.getDriveToken();
    if (token == null) return [];

    final List<Map<String, dynamic>> allFiles = [];
    String? nextPage = pageToken;

    do {
      final queryParams = <String, String>{
        'q': "mimeType contains 'audio/' and trashed = false",
        'fields': 'nextPageToken, files(id, name, mimeType, size)',
        'spaces': 'drive',
      };

      if (nextPage != null) queryParams['pageToken'] = nextPage;

      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', queryParams);
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        allFiles.addAll(List<Map<String, dynamic>>.from(data['files'] ?? []));
        nextPage = data['nextPageToken'];
      } else {
        throw Exception('Failed to load Drive files: ${response.body}');
      }
    } while (nextPage != null);

    return allFiles;
  }

  Future<Map<String, dynamic>> fetchStorage() async {
    final token = await _authService.getDriveToken(promptLogin: false);
    if (token == null) return {'usage': '0', 'limit': '0'};

    final uri = Uri.https('www.googleapis.com', '/drive/v3/about', {'fields': 'storageQuota'});
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });

    if (response.statusCode == 200) {
      return json.decode(response.body)['storageQuota'] as Map<String, dynamic>;
    }
    throw Exception('Failed to fetch storage info: ${response.body}');
  }

  Future<SongModel> downloadSong(SongModel song, {Map<String, String>? metadataOverrides}) async {
    final token = await _authService.getDriveToken();
    if (token == null) throw Exception('Not logged in to Google Drive');

    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/${song.driveFileId}', {'alt': 'media'});
    final response = await http.get(uri, headers: {'Authorization': 'Bearer $token'});

    if (response.statusCode != 200) {
      throw Exception('Download failed: ${response.statusCode}');
    }

    final bytes = response.bodyBytes;

    final appDocs = await getApplicationDocumentsDirectory();
    final downloadsDir = Directory(p.join(appDocs.path, 'wavvy_downloads'));
    if (!await downloadsDir.exists()) {
      await downloadsDir.create(recursive: true);
      await MusicCacheService.instance.excludeFromICloudBackup(downloadsDir.path);
    }
    final file = await MusicCacheService.instance.saveAudioAtomically(
      songId: song.id,
      bytes: bytes,
      targetDir: downloadsDir,
      filename: '${song.id}.mp3',
    );
    final filePath = file.path;

    String title = song.title;
    String artist = song.artist;
    String? genre = song.genre;

    if (metadataOverrides != null) {
      title = metadataOverrides['title'] ?? title;
      artist = metadataOverrides['artist'] ?? artist;
      genre = metadataOverrides['genre'] ?? genre;
    }

    final updated = song.copyWith(
      title: title,
      artist: artist,
      genre: genre,
      filePath: filePath,
      playableUrl: filePath,
      isDownloaded: true,
      source: SongSource.local,
    );

    await DatabaseHelper.instance.insertOrUpdateSong(updated);
    return updated;
  }

  Future<String?> shareFile(String fileId) async {
    final token = await _authService.getDriveToken();
    if (token == null) throw Exception('Not logged in to Google Drive');

    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId/permissions');
    final response = await http.post(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'role': 'reader', 'type': 'anyone'}),
    );

    if (response.statusCode == 200) {
      return json.decode(response.body)['id'] as String?;
    }
    appLogger.e('Failed to share Drive file: ${response.body}');
    return null;
  }

  Future<void> unshareFile(String fileId, String permissionId) async {
    final token = await _authService.getDriveToken();
    if (token == null) return;

    final uri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId/permissions/$permissionId');
    await http.delete(uri, headers: {'Authorization': 'Bearer $token'});
  }
}
