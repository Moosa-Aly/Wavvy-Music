import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String uid;
  final String? email;
  final String username;
  final String displayName;
  final String? photoURL;
  final String bio;
  final String? status;
  final bool listeningActivity;
  final DateTime? lastActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? usernameLastChangedAt;
  final DateTime? photoLastChangedAt;
  final DateTime? statusLastChangedAt;
  final int profileVersion;

  UserProfile({
    required this.uid,
    this.email,
    required this.username,
    required this.displayName,
    this.photoURL,
    this.bio = '',
    this.status,
    this.listeningActivity = true,
    this.lastActive,
    this.createdAt,
    this.updatedAt,
    this.usernameLastChangedAt,
    this.photoLastChangedAt,
    this.statusLastChangedAt,
    this.profileVersion = 1,
  });

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return UserProfile(
      uid: doc.id,
      email: data['email'] as String?,
      username: data['handle'] as String? ?? data['username'] as String? ?? '',
      displayName: data['display_name'] as String? ?? data['displayName'] as String? ?? 'Guest',
      photoURL: data['photo_url'] as String? ?? data['photoURL'] as String? ?? data['avatar_url'] as String?,
      bio: data['bio'] as String? ?? '',
      status: data['status'] as String?,
      listeningActivity: data['listening_activity'] as bool? ?? data['listeningActivity'] as bool? ?? true,
      lastActive: _parseTimestamp(data['last_active'] ?? data['lastActive']),
      createdAt: _parseTimestamp(data['created_at'] ?? data['createdAt']),
      updatedAt: _parseTimestamp(data['updated_at'] ?? data['updatedAt']),
      usernameLastChangedAt: _parseTimestamp(data['username_last_changed'] ?? data['usernameLastChangedAt']),
      photoLastChangedAt: _parseTimestamp(data['photo_last_changed'] ?? data['profile_photo_last_changed'] ?? data['photoLastChangedAt']),
      statusLastChangedAt: _parseTimestamp(data['status_last_changed_at'] ?? data['statusLastChangedAt']),
      profileVersion: data['profileVersion'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'handle': username, // Using 'handle' for compatibility
      'display_name': displayName,
      'photo_url': photoURL,
      'avatar_url': photoURL,
      'bio': bio,
      'status': status,
      'listening_activity': listeningActivity,
      'last_active': lastActive?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'updated_at': FieldValue.serverTimestamp(),
      'username_last_changed': usernameLastChangedAt?.toIso8601String(),
      'profile_photo_last_changed': photoLastChangedAt?.toIso8601String(),
      'status_last_changed_at': statusLastChangedAt?.toIso8601String(),
      'profileVersion': profileVersion,
    };
  }

  factory UserProfile.fromCache(Map<String, dynamic> data) {
    return UserProfile(
      uid: data['uid'] as String? ?? '',
      email: data['email'] as String?,
      username: data['username'] as String? ?? data['handle'] as String? ?? '',
      displayName: data['displayName'] as String? ?? data['display_name'] as String? ?? 'Guest',
      photoURL: data['photoURL'] as String? ?? data['photo_url'] as String? ?? data['avatar_url'] as String?,
      bio: data['bio'] as String? ?? '',
      status: data['status'] as String?,
      listeningActivity: data['listeningActivity'] as bool? ?? data['listening_activity'] as bool? ?? true,
      lastActive: _parseStringDate(data['lastActive'] ?? data['last_active']),
      createdAt: _parseStringDate(data['createdAt'] ?? data['created_at']),
      updatedAt: _parseStringDate(data['updatedAt'] ?? data['updated_at']),
      usernameLastChangedAt: _parseStringDate(data['usernameLastChangedAt'] ?? data['username_last_changed']),
      photoLastChangedAt: _parseStringDate(data['photoLastChangedAt'] ?? data['profile_photo_last_changed']),
      statusLastChangedAt: _parseStringDate(data['statusLastChangedAt'] ?? data['status_last_changed_at']),
      profileVersion: data['profileVersion'] as int? ?? 1,
    );
  }

  factory UserProfile.fromSupabase(Map<String, dynamic> data) {
    return UserProfile(
      uid: data['id'] as String? ?? '',
      email: data['email'] as String?,
      username: data['handle'] as String? ?? '',
      displayName: data['display_name'] as String? ?? 'Guest',
      photoURL: data['photo_url'] as String? ?? data['avatar_url'] as String?,
      bio: data['bio'] as String? ?? '',
      status: data['status'] as String?,
      listeningActivity: data['listening_activity'] as bool? ?? true,
      lastActive: _parseStringDate(data['last_active']),
      createdAt: _parseStringDate(data['created_at']),
      updatedAt: _parseStringDate(data['updated_at']),
      usernameLastChangedAt: _parseStringDate(data['username_last_changed']),
      photoLastChangedAt: _parseStringDate(data['profile_photo_last_changed']),
      statusLastChangedAt: _parseStringDate(data['status_last_changed_at']),
      profileVersion: 1,
    );
  }

  Map<String, dynamic> toCache() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'handle': username,
      'displayName': displayName,
      'display_name': displayName,
      'photoURL': photoURL,
      'photo_url': photoURL,
      'avatar_url': photoURL,
      'bio': bio,
      'status': status,
      'listeningActivity': listeningActivity,
      'listening_activity': listeningActivity,
      'lastActive': lastActive?.toIso8601String(),
      'last_active': lastActive?.toIso8601String(),
      'createdAt': createdAt?.toIso8601String(),
      'created_at': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'usernameLastChangedAt': usernameLastChangedAt?.toIso8601String(),
      'username_last_changed': usernameLastChangedAt?.toIso8601String(),
      'photoLastChangedAt': photoLastChangedAt?.toIso8601String(),
      'profile_photo_last_changed': photoLastChangedAt?.toIso8601String(),
      'statusLastChangedAt': statusLastChangedAt?.toIso8601String(),
      'status_last_changed_at': statusLastChangedAt?.toIso8601String(),
      'profileVersion': profileVersion,
    };
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? username,
    String? displayName,
    String? photoURL,
    String? bio,
    String? status,
    bool? listeningActivity,
    DateTime? lastActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? usernameLastChangedAt,
    DateTime? photoLastChangedAt,
    DateTime? statusLastChangedAt,
    int? profileVersion,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      photoURL: photoURL ?? this.photoURL,
      bio: bio ?? this.bio,
      status: status ?? this.status,
      listeningActivity: listeningActivity ?? this.listeningActivity,
      lastActive: lastActive ?? this.lastActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      usernameLastChangedAt: usernameLastChangedAt ?? this.usernameLastChangedAt,
      photoLastChangedAt: photoLastChangedAt ?? this.photoLastChangedAt,
      statusLastChangedAt: statusLastChangedAt ?? this.statusLastChangedAt,
      profileVersion: profileVersion ?? this.profileVersion,
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static DateTime? _parseStringDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool get canChangeUsername {
    if (usernameLastChangedAt == null) return true;
    return DateTime.now().difference(usernameLastChangedAt!).inDays >= 7;
  }

  Duration get usernameCooldownRemaining {
    if (usernameLastChangedAt == null) return Duration.zero;
    final nextAllowed = usernameLastChangedAt!.add(const Duration(days: 7));
    final remaining = nextAllowed.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get canChangePhoto {
    if (photoLastChangedAt == null) return true;
    return DateTime.now().difference(photoLastChangedAt!).inDays >= 7;
  }

  Duration get photoCooldownRemaining {
    if (photoLastChangedAt == null) return Duration.zero;
    final nextAllowed = photoLastChangedAt!.add(const Duration(days: 7));
    final remaining = nextAllowed.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get canChangeStatus {
    if (statusLastChangedAt == null) return true;
    return DateTime.now().difference(statusLastChangedAt!).inHours >= 6;
  }

  Duration get statusCooldownRemaining {
    if (statusLastChangedAt == null) return Duration.zero;
    final nextAllowed = statusLastChangedAt!.add(const Duration(hours: 6));
    final remaining = nextAllowed.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }
}
