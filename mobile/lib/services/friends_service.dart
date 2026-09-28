import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// FriendsService — mirrors the desktop FriendsContext.jsx
/// Provides real-time friends list, friend requests, and social actions.
class FriendsService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  List<Map<String, dynamic>> _friends = [];
  List<Map<String, dynamic>> _pendingRequests = [];
  List<Map<String, dynamic>> _sentRequests = [];
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;

  // Stream subscriptions for cleanup
  StreamSubscription? _authSub;
  RealtimeChannel? _friendsChannel;
  RealtimeChannel? _pendingChannel;
  RealtimeChannel? _sentChannel;
  RealtimeChannel? _notificationsChannel;
  RealtimeChannel? _friendProfileChannel;

  // Getters
  List<Map<String, dynamic>> get friends => _friends;
  List<Map<String, dynamic>> get pendingRequests => _pendingRequests;
  List<Map<String, dynamic>> get sentRequests => _sentRequests;
  List<Map<String, dynamic>> get notifications => _notifications;
  bool get loading => _loading;

  FriendsService() {
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _cancelAllListeners();

      if (user == null) {
        _friends = [];
        _pendingRequests = [];
        _sentRequests = [];
        _notifications = [];
        _loading = false;
        notifyListeners();
        return;
      }

      final uid = user.uid;
      _loading = true;
      notifyListeners();
      _listenFriends(uid);
      _listenPendingRequests(uid);
      _listenSentRequests(uid);
      _listenNotifications(uid);
    });
  }

  void _cancelAllListeners() {
    _friendsChannel?.unsubscribe();
    _friendsChannel = null;
    _pendingChannel?.unsubscribe();
    _pendingChannel = null;
    _sentChannel?.unsubscribe();
    _sentChannel = null;
    _notificationsChannel?.unsubscribe();
    _notificationsChannel = null;
    _friendProfileChannel?.unsubscribe();
    _friendProfileChannel = null;
  }

  // ═══════════════════════════════════════════════════
  // REAL-TIME LISTENERS
  // ═══════════════════════════════════════════════════

  void _listenFriends(String uid) {
    _fetchFriends(uid);

    _friendsChannel = _supabase
        .channel('friends-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friends',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: uid,
          ),
          callback: (_) => _fetchFriends(uid),
        )
        .subscribe();
  }

  Future<void> _fetchFriends(String uid) async {
    try {
      final data = await _supabase
          .from('friends')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);

      final friendsList = List<Map<String, dynamic>>.from(data);

      // Fetch profiles for each friend
      final enriched = await Future.wait(
        friendsList.map((friend) async {
          try {
            final profileData = await _supabase
                .from('profiles')
                .select()
                .eq('id', friend['friend_uid'])
                .maybeSingle();
            if (profileData != null) {
              return {...friend, 'profile': profileData};
            }
          } catch (e) {
            appLogger.e('Error fetching friend profile: $e');
          }
          return friend;
        }),
      );

      _friends = enriched;
      _loading = false;
      notifyListeners();
      _listenFriendProfiles(uid);
    } catch (e) {
      appLogger.e('Error fetching friends: $e');
      _loading = false;
      notifyListeners();
    }
  }

  void _listenPendingRequests(String uid) {
    _fetchPendingRequests(uid);

    _pendingChannel = _supabase
        .channel('pending-requests-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friend_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'to_uid',
            value: uid,
          ),
          callback: (_) => _fetchPendingRequests(uid),
        )
        .subscribe();
  }

  Future<void> _fetchPendingRequests(String uid) async {
    try {
      final data = await _supabase
          .from('friend_requests')
          .select()
          .eq('to_uid', uid)
          .eq('status', 'pending');

      final requests = List<Map<String, dynamic>>.from(data);

      final enriched = await Future.wait(
        requests.map((request) async {
          try {
            final senderData = await _supabase
                .from('profiles')
                .select()
                .eq('id', request['from_uid'])
                .maybeSingle();
            return {...request, 'senderProfile': senderData};
          } catch (e) {
            appLogger.e('Error fetching sender profile: $e');
          }
          return {...request, 'senderProfile': null};
        }),
      );

      _pendingRequests = enriched;
      notifyListeners();
    } catch (e) {
      appLogger.e('Error fetching pending requests: $e');
    }
  }

  void _listenSentRequests(String uid) {
    _fetchSentRequests(uid);

    _sentChannel = _supabase
        .channel('sent-requests-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'friend_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'from_uid',
            value: uid,
          ),
          callback: (_) => _fetchSentRequests(uid),
        )
        .subscribe();
  }

  Future<void> _fetchSentRequests(String uid) async {
    try {
      final data = await _supabase
          .from('friend_requests')
          .select()
          .eq('from_uid', uid)
          .eq('status', 'pending');

      final requests = List<Map<String, dynamic>>.from(data);

      final enriched = await Future.wait(
        requests.map((request) async {
          try {
            final recipientData = await _supabase
                .from('profiles')
                .select()
                .eq('id', request['to_uid'])
                .maybeSingle();
            return {...request, 'recipientProfile': recipientData};
          } catch (e) {
            appLogger.e('Error fetching recipient profile: $e');
          }
          return {...request, 'recipientProfile': null};
        }),
      );

      _sentRequests = enriched;
      notifyListeners();
    } catch (e) {
      appLogger.e('Error fetching sent requests: $e');
    }
  }

  void _listenNotifications(String uid) {
    _fetchNotifications(uid);

    _notificationsChannel = _supabase
        .channel('notifications-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'to_uid',
            value: uid,
          ),
          callback: (_) => _fetchNotifications(uid),
        )
        .subscribe();
  }

  Future<void> _fetchNotifications(String uid) async {
    try {
      final data = await _supabase
          .from('notifications')
          .select()
          .eq('to_uid', uid)
          .order('created_at', ascending: false);

      _notifications = List<Map<String, dynamic>>.from(data);
      notifyListeners();
    } catch (e) {
      appLogger.e('Error fetching notifications: $e');
    }
  }

  void _listenFriendProfiles(String uid) {
    if (_friends.isEmpty) return;

    _friendProfileChannel?.unsubscribe();
    _friendProfileChannel = _supabase
        .channel('friend-profiles-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'profiles',
          callback: (payload) {
            final changedId = payload.newRecord['id'] as String?;
            final isFriend = _friends.any((f) => f['friend_uid'] == changedId);
            if (isFriend) {
              _fetchFriends(uid);
            }
          },
        )
        .subscribe();
  }

  // ═══════════════════════════════════════════════════
  // ACTIONS
  // ═══════════════════════════════════════════════════

  /// Search for a user by their @handle
  /// Tries Supabase first, falls back to Firestore if Supabase not available
  Future<Map<String, dynamic>?> searchUserByUsername(String username) async {
    // Try Supabase first (primary social DB)
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('handle', username.toLowerCase())
          .maybeSingle();

      if (data != null) {
        return {'uid': data['id'], ...data};
      }
    } catch (e) {
      appLogger.w('Supabase user search failed, trying Firestore fallback: $e');
    }

    // Fallback: Search Firestore (Source of Truth for user profiles)
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('handle', isEqualTo: username.toLowerCase())
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final data = doc.data();
        return {
          'uid': doc.id,
          'id': doc.id,
          'handle': data['handle'] ?? username,
          'display_name': data['display_name'] ?? '',
          'photo_url': data['photo_url'] ?? data['avatar_url'],
          'email': data['email'],
          'bio': data['bio'] ?? '',
        };
      }
    } catch (e) {
      appLogger.e('Firestore user search also failed: $e');
    }

    return null;
  }

  /// Send a friend request
  Future<void> sendFriendRequest(String toUid) async {
    final myUid = _uid;
    if (myUid == null) throw Exception('Must be logged in');
    if (toUid == myUid) throw Exception('You cannot add yourself');

    // Check if already sent
    final existing = await _supabase
        .from('friend_requests')
        .select()
        .eq('from_uid', myUid)
        .eq('to_uid', toUid)
        .eq('status', 'pending')
        .limit(1);

    if (existing.isNotEmpty) {
      throw Exception('Friend request already sent');
    }

    // Check if already friends
    final alreadyFriends = await _supabase
        .from('friends')
        .select()
        .eq('user_id', myUid)
        .eq('friend_uid', toUid)
        .limit(1);

    if (alreadyFriends.isNotEmpty) {
      throw Exception('Already friends');
    }

    // Create request
    await _supabase.from('friend_requests').insert({
      'from_uid': myUid,
      'to_uid': toUid,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    });

    // Create notification
    await _supabase.from('notifications').insert({
      'to_uid': toUid,
      'from_uid': myUid,
      'type': 'friend_request',
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Accept a friend request
  Future<void> acceptFriendRequest(String fromUid, String toUid) async {
    try {
      // Update request status
      await _supabase
          .from('friend_requests')
          .update({'status': 'accepted'})
          .eq('from_uid', fromUid)
          .eq('to_uid', toUid);

      // Create bidirectional friendship docs
      await _supabase.from('friends').insert({
        'user_id': toUid,
        'friend_uid': fromUid,
        'created_at': DateTime.now().toIso8601String(),
      });

      await _supabase.from('friends').insert({
        'user_id': fromUid,
        'friend_uid': toUid,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Send notification
      await _supabase.from('notifications').insert({
        'to_uid': fromUid,
        'from_uid': toUid,
        'type': 'friend_accepted',
        'read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      appLogger.e('Error accepting friend request: $e');
      rethrow;
    }
  }

  /// Decline or cancel a friend request
  Future<void> declineFriendRequest(String fromUid, String toUid) async {
    try {
      await _supabase
          .from('friend_requests')
          .delete()
          .eq('from_uid', fromUid)
          .eq('to_uid', toUid);
    } catch (e) {
      appLogger.e('Error declining friend request: $e');
      rethrow;
    }
  }

  /// Remove a friend (bidirectional)
  Future<void> removeFriend(String friendUid) async {
    final myUid = _uid;
    if (myUid == null) return;

    await _supabase
        .from('friends')
        .delete()
        .eq('user_id', myUid)
        .eq('friend_uid', friendUid);

    await _supabase
        .from('friends')
        .delete()
        .eq('user_id', friendUid)
        .eq('friend_uid', myUid);
  }

  /// Send a Together invite notification
  Future<void> sendTogetherInvite(String friendUid, String roomCode) async {
    final myUid = _uid;
    if (myUid == null) return;

    await _supabase.from('notifications').insert({
      'to_uid': friendUid,
      'from_uid': myUid,
      'type': 'together_invite',
      'data': {'roomCode': roomCode},
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Fetch friend activity feed
  Future<List<Map<String, dynamic>>> fetchActivityFeed() async {
    if (_friends.isEmpty) return [];

    final friendUids = _friends.map((f) => f['friend_uid'] as String).toList();

    // Supabase doesn't have whereIn limit like Firestore
    // Fetch all activities for friends, then sort and limit client-side
    final data = await _supabase
        .from('user_activity')
        .select()
        .inFilter('user_id', friendUids)
        .order('created_at', ascending: false)
        .limit(100);

    final List<Map<String, dynamic>> allActivities = [];
    for (var row in data) {
      final friend = _friends.firstWhere(
        (f) => f['friend_uid'] == row['user_id'],
        orElse: () => <String, dynamic>{},
      );
      allActivities.add({
        ...row,
        'friendProfile': friend['profile'],
      });
    }

    return allActivities.take(20).toList();
  }

  /// Fetch a friend's top songs and artists from playCounts
  Future<Map<String, dynamic>> fetchFriendListeningHistory(String friendUid) async {
    try {
      final data = await _supabase
          .from('play_counts')
          .select()
          .eq('user_uid', friendUid);

      final playData = <Map<String, dynamic>>[];
      final artistCounts = <String, int>{};

      for (var row in data) {
        final title = row['song_title'] as String;
        final artist = (row['artist'] as String?) ?? 'Unknown Artist';
        final count = (row['count'] as int?) ?? 0;

        playData.add({'title': title, 'artist': artist, 'count': count});

        if (artist != 'Unknown Artist') {
          artistCounts[artist] = (artistCounts[artist] ?? 0) + count;
        }
      }

      // Top 5 songs
      playData.sort((a, b) => (b['count'] as int).compareTo(a['count'] as int));
      final topSongs = playData.take(5).toList();

      // Top 3 artists
      final sortedArtists = artistCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topArtists = sortedArtists.take(3).map((e) => e.key).toList();

      return {'topSongs': topSongs, 'topArtists': topArtists};
    } catch (e) {
      appLogger.e('Error fetching friend listening history: $e');
      return {'topSongs': [], 'topArtists': []};
    }
  }

  /// Get listening status of a friend. Returns {track, artist} map or null.
  Map<String, String>? getListeningStatus(Map<String, dynamic> friend) {
    final profile = friend['profile'] as Map<String, dynamic>?;
    if (profile == null) return null;
    
    final isListening = profile['is_listening'] as bool? ?? false;
    final currentTrack = profile['current_track'] as String?;
    
    if (!isListening || currentTrack == null) return null;

    // Check if last update was within 5 minutes
    final lastUpdated = profile['last_updated'];
    if (lastUpdated != null) {
      DateTime lastDate;
      lastDate = DateTime.tryParse(lastUpdated.toString()) ?? DateTime.now();
      if (DateTime.now().difference(lastDate).inMinutes > 5) {
        return null;
      }
    }

    return {
      'track': currentTrack,
      'artist': (profile['current_artist'] as String?) ?? 'Unknown Artist',
    };
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelAllListeners();
    super.dispose();
  }
}
