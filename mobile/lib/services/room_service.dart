import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import '../models/song_model.dart';
import 'music_service.dart';

class RoomService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  final MusicService _musicService;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  RoomService(this._musicService);

  String? _roomCode;
  bool _isHosting = false;
  Map<String, dynamic>? _roomState;
  RealtimeChannel? _roomChannel;
  
  String? get roomCode => _roomCode;
  bool get isHosting => _isHosting;
  Map<String, dynamic>? get roomState => _roomState;

  // Create a room (Host)
  Future<String> createRoom(List<SongModel> queue, {bool isPremium = false}) async {
    final myUid = _uid;
    if (myUid == null) throw Exception('Must be logged in to host a room.');

    String code = '';
    bool codeExists = true;
    while (codeExists) {
      code = (1000 + (DateTime.now().millisecondsSinceEpoch % 9000)).toString();
      final existing = await _supabase.from('rooms').select('code').eq('code', code).maybeSingle();
      if (existing == null) {
        codeExists = false;
      } else {
        await Future.delayed(const Duration(milliseconds: 10));
      }
    }

    final serializedQueue = await Future.wait(queue.map((song) async {
      String? permissionId;
      if (song.source == SongSource.googleDrive && song.driveFileId != null) {
        permissionId = await _musicService.shareDriveFile(song.driveFileId!);
      }
      return {
        'id': song.id,
        'title': song.title,
        'artist': song.artist,
        'driveFileId': song.driveFileId,
        'permissionId': permissionId,
        'durationMs': song.durationMs,
      };
    }));

    final roomData = {
      'code': code,
      'host_uid': myUid,
      'is_premium_sync': isPremium,
      'queue': serializedQueue,
      'current_track_index': 0,
      'is_playing': false,
      'progress_ms': 0,
      'last_update': DateTime.now().toIso8601String(),
      'listeners': [myUid],
      'created_at': DateTime.now().toIso8601String(),
    };

    await _supabase.from('rooms').insert(roomData);

    _roomCode = code;
    _isHosting = true;
    _roomState = roomData;
    _listenToRoom(code);
    notifyListeners();

    return code;
  }

  // Join a room (Guest)
  Future<void> joinRoom(String code) async {
    final myUid = _uid;
    if (myUid == null) throw Exception('Must be logged in to join a room.');

    final doc = await _supabase
        .from('rooms')
        .select()
        .eq('code', code)
        .maybeSingle();

    if (doc == null) throw Exception('Room not found.');

    final listeners = List<String>.from(doc['listeners'] ?? []);
    if (!listeners.contains(myUid)) {
      listeners.add(myUid);
    }

    await _supabase
        .from('rooms')
        .update({'listeners': listeners})
        .eq('code', code);

    _roomCode = code;
    _isHosting = false;
    _roomState = doc;
    _roomState!['listeners'] = listeners;
    _listenToRoom(code);
    notifyListeners();
  }

  // Leave / Close Room
  Future<void> leaveRoom() async {
    if (_roomCode == null) return;
    final code = _roomCode!;

    _roomChannel?.unsubscribe();
    _roomChannel = null;
    
    if (_isHosting) {
      if (_roomState == null) {
        _roomState = await _supabase.from('rooms').select().eq('code', code).maybeSingle();
      }
      
      // Unshare files
      if (_roomState != null && _roomState!['queue'] != null) {
        for (var item in _roomState!['queue']) {
          if (item['driveFileId'] != null && item['permissionId'] != null) {
            await _musicService.unshareDriveFile(item['driveFileId'], item['permissionId']);
          }
        }
      }
      // Delete room
      await _supabase.from('rooms').delete().eq('code', code);
    } else {
      final myUid = _uid;
      if (myUid != null) {
        final doc = await _supabase
            .from('rooms')
            .select('listeners')
            .eq('code', code)
            .maybeSingle();

        if (doc != null) {
          final listeners = List<String>.from(doc['listeners'] ?? []);
          listeners.remove(myUid);
          await _supabase
              .from('rooms')
              .update({'listeners': listeners})
              .eq('code', code);
        }
      }
    }

    _roomCode = null;
    _isHosting = false;
    _roomState = null;
    notifyListeners();
  }

  // Real-time listener
  void _listenToRoom(String code) {
    _roomChannel?.unsubscribe();

    _roomChannel = _supabase
        .channel('room-$code')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'rooms',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'code',
            value: code,
          ),
          callback: (payload) {
            if (payload.eventType == PostgresChangeEvent.delete) {
              // Room was deleted by host
              if (!_isHosting) {
                leaveRoom();
              }
              return;
            }
            _roomState = payload.newRecord;
            notifyListeners();
          },
        )
        .subscribe();
  }

  // Host updates playback state
  Future<void> updatePlaybackState(int trackIndex, bool isPlaying, int progressMs) async {
    if (!_isHosting || _roomCode == null) return;
    
    await _supabase
        .from('rooms')
        .update({
      'current_track_index': trackIndex,
      'is_playing': isPlaying,
      'progress_ms': progressMs,
      'last_update': DateTime.now().toIso8601String(),
    }).eq('code', _roomCode!);
  }

  Future<void> updateQueue(List<SongModel> queue) async {
    if (!_isHosting || _roomCode == null) return;
    
    final serializedQueue = await Future.wait(queue.map((song) async {
      String? permissionId;
      if (song.source == SongSource.googleDrive && song.driveFileId != null) {
        permissionId = await _musicService.shareDriveFile(song.driveFileId!);
      }
      return {
        'id': song.id,
        'title': song.title,
        'artist': song.artist,
        'driveFileId': song.driveFileId,
        'permissionId': permissionId,
        'durationMs': song.durationMs,
      };
    }));

    await _supabase
        .from('rooms')
        .update({'queue': serializedQueue})
        .eq('code', _roomCode!);
  }

  @override
  void dispose() {
    _roomChannel?.unsubscribe();
    super.dispose();
  }
}
