import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../services/friends_service.dart';
import 'cached_avatar.dart';

/// Luxury friend profile bottom sheet — mirrors desktop FriendProfileModal.jsx
class FriendProfileSheet extends StatefulWidget {
  final Map<String, dynamic> friend;
  final FriendsService friendsService;
  final VoidCallback? onInviteTogether;
  final VoidCallback? onRemoveFriend;

  const FriendProfileSheet({
    super.key,
    required this.friend,
    required this.friendsService,
    this.onInviteTogether,
    this.onRemoveFriend,
  });

  static void show(
    BuildContext context, {
    required Map<String, dynamic> friend,
    required FriendsService friendsService,
    VoidCallback? onInviteTogether,
    VoidCallback? onRemoveFriend,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FriendProfileSheet(
        friend: friend,
        friendsService: friendsService,
        onInviteTogether: onInviteTogether,
        onRemoveFriend: onRemoveFriend,
      ),
    );
  }

  @override
  State<FriendProfileSheet> createState() => _FriendProfileSheetState();
}

class _FriendProfileSheetState extends State<FriendProfileSheet> {
  List<Map<String, dynamic>> _topSongs = [];
  List<String> _topArtists = [];
  bool _loadingHistory = true;

  Map<String, dynamic>? get _profile => widget.friend['profile'] as Map<String, dynamic>?;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    final friendUid = widget.friend['friend_uid'] as String?;
    if (friendUid == null) {
      setState(() => _loadingHistory = false);
      return;
    }

    final result = await widget.friendsService.fetchFriendListeningHistory(friendUid);
    if (mounted) {
      setState(() {
        _topSongs = List<Map<String, dynamic>>.from(result['topSongs'] ?? []).take(5).toList();
        _topArtists = List<String>.from(result['topArtists'] ?? []).take(3).toList();
        _loadingHistory = false;
      });
    }
  }

  String _formatFriendsSince() {
    final since = widget.friend['created_at'];
    if (since == null) return '';
    DateTime date;
    if (since is DateTime) {
      date = since;
    } else {
      date = DateTime.tryParse(since.toString()) ?? DateTime.now();
    }
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.onSurfaceVariant.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  if (_profile?['bio'] != null && (_profile!['bio'] as String).isNotEmpty)
                    _buildBioSection(),
                  _buildListeningStatus(),
                  _buildMusicTasteMatch(),
                  const SizedBox(height: 24),
                  _buildActions(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final photoURL = _profile?['photo_url'] as String?;
    final handle = _profile?['handle'] as String? ?? 'unknown';
    final displayName = _profile?['display_name'] as String? ?? 'Unknown User';

    return Column(
      children: [
        // Avatar with glow ring
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withOpacity(0.6),
                AppColors.primary.withOpacity(0.2),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.15),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: CachedAvatar(
            radius: 48,
            photoUrl: photoURL,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '@$handle',
          style: AppTypography.titleLg.copyWith(
            color: AppColors.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          displayName,
          style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        // "Friends since" badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome, size: 16, color: AppColors.primary.withOpacity(0.8)),
              const SizedBox(width: 8),
              Text(
                'Friends since ${_formatFriendsSince()}',
                style: AppTypography.labelMd.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBioSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bio',
          style: AppTypography.labelLg.copyWith(
            color: AppColors.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _profile!['bio'] as String,
          style: AppTypography.bodyMd.copyWith(
            color: AppColors.onSurface,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildListeningStatus() {
    final status = widget.friendsService.getListeningStatus(widget.friend);
    if (status == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
          child: Row(
        children: [
          Icon(Icons.music_note, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Currently Listening',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status['track']!,
                  style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (status['artist'] != null && status['artist']!.isNotEmpty && status['artist'] != 'Unknown Artist')
                  Text(
                    status['artist']!,
                    style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          // Green pulsing dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: Colors.greenAccent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.greenAccent.withOpacity(0.4),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMusicTasteMatch() {
    if (_loadingHistory) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.hourglass_empty, color: AppColors.onSurfaceVariant.withOpacity(0.4), size: 32),
            const SizedBox(height: 12),
            Text(
              'Analyzing listening history...',
              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    if (_topSongs.isEmpty && _topArtists.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.library_music, color: AppColors.onSurfaceVariant.withOpacity(0.4), size: 32),
            const SizedBox(height: 12),
            Text(
              "Friend hasn't listened to any songs yet",
              style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Row(
          children: [
            const Icon(Icons.star, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Listening History',
              style: AppTypography.titleMd.copyWith(
                color: AppColors.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Top Artists
        if (_topArtists.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.mic, color: AppColors.onSurfaceVariant, size: 18),
              const SizedBox(width: 8),
              Text(
                'Top Artists',
                style: AppTypography.labelLg.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _topArtists.map((artist) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.primary.withOpacity(0.15)),
              ),
              child: Text(
                artist,
                style: AppTypography.labelMd.copyWith(color: AppColors.primary),
              ),
            )).toList(),
          ),
          const SizedBox(height: 20),
        ],

        // Top Songs
        if (_topSongs.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.music_note, color: AppColors.onSurfaceVariant, size: 18),
              const SizedBox(width: 8),
              Text(
                'Most Listened Songs',
                style: AppTypography.labelLg.copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._topSongs.asMap().entries.map((entry) {
            final index = entry.key;
            final song = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.background.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song['title'] as String? ?? '',
                          style: AppTypography.bodyMd.copyWith(
                            color: AppColors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          song['artist'] as String? ?? '',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${song['count']} plays',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        // Invite to Together
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onInviteTogether?.call();
            },
            icon: const Icon(Icons.headphones),
            label: const Text('Invite to Together'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Remove Friend
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onRemoveFriend?.call();
            },
            icon: const Icon(Icons.person_remove, color: Colors.redAccent, size: 20),
            label: Text(
              'Remove Friend',
              style: AppTypography.labelLg.copyWith(color: Colors.redAccent),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
