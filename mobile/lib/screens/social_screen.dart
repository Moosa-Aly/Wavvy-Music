import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_colors.dart';
import '../theme/responsive_utils.dart';
import '../theme/app_typography.dart';
import '../services/room_service.dart';
import '../services/audio_player_service.dart';
import '../services/friends_service.dart';
import '../widgets/wavvy_background.dart';
import '../widgets/main_header.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/friend_profile_sheet.dart';

class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key});

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  int _selectedTab = 0; // 0 for Together, 1 for Friends

  // Friends sub-tab
  int _friendsSubTab = 0; // 0=Friends, 1=Requests, 2=Sent

  // Search state
  Map<String, dynamic>? _searchResult;
  String _searchError = '';
  bool _isSearching = false;

  // Activity feed
  List<Map<String, dynamic>> _activities = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadActivities();
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    final friendsService = Provider.of<FriendsService>(context, listen: false);
    try {
      final activities = await friendsService.fetchActivityFeed();
      if (mounted) {
        setState(() {
          _activities = activities;
        });
      }
    } catch (_) {}
  }

  Future<void> _hostRoom() async {
    setState(() => _isLoading = true);
    try {
      final roomService = Provider.of<RoomService>(context, listen: false);
      final audioService = Provider.of<AudioPlayerService>(context, listen: false);

      final currentQueue = audioService.playQueue;
      if (currentQueue.isEmpty) {
        throw Exception('Your queue is empty. Play some music first!');
      }

      await roomService.createRoom(currentQueue, isPremium: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _joinRoom() async {
    final code = _codeController.text.trim();
    if (code.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a 4-digit code')));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final roomService = Provider.of<RoomService>(context, listen: false);
      await roomService.joinRoom(code);
      _codeController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSearch() async {
    final query = _searchController.text.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResult = null;
      _searchError = '';
    });

    final friendsService = Provider.of<FriendsService>(context, listen: false);
    final result = await friendsService.searchUserByUsername(query);

    if (!mounted) return;

    if (result == null) {
      setState(() {
        _searchError = 'User not found';
        _isSearching = false;
      });
    } else {
      // Check if it's the current user
      final friends = Provider.of<FriendsService>(context, listen: false).friends;
      final sentRequests = Provider.of<FriendsService>(context, listen: false).sentRequests;

      final alreadyFriends = friends.any((f) => f['friendUid'] == result['uid']);
      final alreadySent = sentRequests.any((r) => r['toUid'] == result['uid']);

      setState(() {
        _searchResult = {...result, 'alreadyFriends': alreadyFriends, 'alreadySent': alreadySent};
        _isSearching = false;
        if (alreadyFriends) {
          _searchError = 'Already friends';
        } else if (alreadySent) {
          _searchError = 'Friend request already sent';
        }
      });
    }
  }

  Future<void> _handleSendRequest() async {
    if (_searchResult == null) return;
    final friendsService = Provider.of<FriendsService>(context, listen: false);
    try {
      await friendsService.sendFriendRequest(_searchResult!['uid']);
      setState(() {
        _searchResult = null;
        _searchController.clear();
        _searchError = 'Friend request sent!';
      });
    } catch (e) {
      setState(() => _searchError = e.toString().replaceAll('Exception: ', ''));
    }
  }

  void _handleRemoveFriend(String friendUid) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Remove Friend',
      message: 'Are you sure you want to remove this friend? This action cannot be undone.',
      confirmText: 'Remove Friend',
      cancelText: 'Cancel',
      confirmColor: Colors.redAccent,
    );

    if (confirmed == true && mounted) {
      final friendsService = Provider.of<FriendsService>(context, listen: false);
      await friendsService.removeFriend(friendUid);
    }
  }

  void _handleTogetherInvite(String friendUid) async {
    final roomService = Provider.of<RoomService>(context, listen: false);
    final friendsService = Provider.of<FriendsService>(context, listen: false);

    if (roomService.roomCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please create a Together room first')),
      );
      return;
    }

    try {
      await friendsService.sendTogetherInvite(friendUid, roomService.roomCode!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Together invite sent!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send invite')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomService = Provider.of<RoomService>(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppColors.background,
      body: WavvyBackground(
        glowAlignment: Alignment.topRight,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MainHeader(),
              _buildTabToggle(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: _selectedTab == 0
                      ? (roomService.roomCode != null
                          ? _buildActiveRoom(roomService)
                          : _buildRoomSetup())
                      : _buildFriendsTab(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TAB TOGGLE (Together / Friends)
  // ═══════════════════════════════════════════════════════════

  Widget _buildTabToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          children: [
            _buildTabButton('Together', 0),
            _buildTabButton('Friends', 1),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, int index) {
    final isActive = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.labelLg.copyWith(
              color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // FRIENDS TAB (full implementation)
  // ═══════════════════════════════════════════════════════════

  Widget _buildFriendsTab() {
    return Consumer<FriendsService>(
      builder: (context, friendsService, _) {
        return ListView(
          physics: const BouncingScrollPhysics(),
          children: [
            const SizedBox(height: 16),
            Text('Friends', style: AppTypography.headlineLgMobile.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 8),
            Text(
              'Connect with friends and listen together.',
              style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),

            // Add Friend card
            _buildAddFriendCard(friendsService),
            const SizedBox(height: 24),

            // Activity Feed
            if (_activities.isNotEmpty) ...[
              _buildActivityFeed(),
              const SizedBox(height: 24),
            ],

            // Sub-tabs
            _buildFriendsSubTabs(friendsService),
            const SizedBox(height: 16),

            // Tab content
            if (_friendsSubTab == 0) _buildFriendsList(friendsService),
            if (_friendsSubTab == 1) _buildRequestsList(friendsService),
            if (_friendsSubTab == 2) _buildSentList(friendsService),

            const SizedBox(height: 120), // padding for miniplayer
          ],
        );
      },
    );
  }

  // ─── ADD FRIEND CARD ───

  Widget _buildAddFriendCard(FriendsService friendsService) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add Friend', style: AppTypography.titleLg.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          // Search input
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Text('@', style: AppTypography.titleLg.copyWith(color: AppColors.primary)),
                ),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: AppTypography.bodyLg.copyWith(color: AppColors.onSurface),
                    decoration: InputDecoration(
                      hintText: 'username',
                      hintStyle: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant.withOpacity(0.4)),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                    ),
                    maxLength: 20,
                    buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                    onSubmitted: (_) => _handleSearch(),
                    textInputAction: TextInputAction.search,
                  ),
                ),
                IconButton(
                  onPressed: _isSearching ? null : _handleSearch,
                  icon: _isSearching
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                      : const Icon(Icons.search, color: AppColors.primary),
                ),
              ],
            ),
          ),

          // Error / success message
          if (_searchError.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _searchError,
              style: AppTypography.labelMd.copyWith(
                color: _searchError.contains('sent!') ? Colors.greenAccent : Colors.redAccent,
              ),
            ),
          ],

          // Search result
          if (_searchResult != null) ...[
            const SizedBox(height: 16),
            _buildSearchResultCard(),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResultCard() {
    final result = _searchResult!;
    final photoURL = result['photo_url'] as String?;
    final handle = result['handle'] as String? ?? 'unknown';
    final displayName = result['display_name'] as String? ?? 'Unknown User';
    final alreadyFriends = result['alreadyFriends'] == true;
    final alreadySent = result['alreadySent'] == true;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surfaceVariant,
            backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
            child: photoURL == null ? const Icon(Icons.person, color: AppColors.onSurfaceVariant) : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('@$handle', style: AppTypography.labelLg.copyWith(fontWeight: FontWeight.w700)),
                Text(displayName, style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          if (alreadyFriends)
            _buildMiniButton(Icons.check, 'Friends', enabled: false)
          else if (alreadySent)
            _buildMiniButton(Icons.send, 'Sent', enabled: false)
          else
            _buildMiniButton(Icons.person_add, 'Add', enabled: true, onTap: _handleSendRequest),
        ],
      ),
    );
  }

  Widget _buildMiniButton(IconData icon, String label, {bool enabled = true, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? AppColors.primary : AppColors.surfaceVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: enabled ? Colors.black : AppColors.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.labelMd.copyWith(
                color: enabled ? Colors.black : AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── ACTIVITY FEED ───

  Widget _buildActivityFeed() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.feed, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text('Friend Activity', style: AppTypography.titleMd.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          ...(_activities.take(5).map((activity) => _buildActivityItem(activity))),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    final profile = activity['friendProfile'] as Map<String, dynamic>?;
    final photoURL = profile?['photo_url'] as String?;
    final type = activity['type'] as String? ?? '';

    IconData icon;
    switch (type) {
      case 'song_added': icon = Icons.music_note; break;
      case 'milestone_unlocked': icon = Icons.military_tech; break;
      case 'goal_completed': icon = Icons.emoji_events; break;
      case 'genre_discovered': icon = Icons.category; break;
      case 'artist_discovered': icon = Icons.person; break;
      default: icon = Icons.local_activity;
    }

    final friendName = profile?['display_name'] ?? profile?['handle'] ?? 'A friend';
    String message;
    switch (type) {
      case 'song_added': message = '$friendName added a new song'; break;
      case 'milestone_unlocked': message = '$friendName unlocked "${activity['milestoneName']}"'; break;
      case 'goal_completed': message = '$friendName completed a listening goal'; break;
      case 'genre_discovered': message = '$friendName discovered ${activity['genre']}'; break;
      case 'artist_discovered': message = '$friendName discovered ${activity['artistName']}'; break;
      default: message = '$friendName was active';
    }

    final timestamp = activity['created_at'];
    final timeAgo = _formatTimeAgo(timestamp);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.surfaceVariant,
            backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
            child: photoURL == null ? const Icon(Icons.person, size: 18, color: AppColors.onSurfaceVariant) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        message,
                        style: AppTypography.bodyMd.copyWith(color: AppColors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                Text(timeAgo, style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(dynamic timestamp) {
    if (timestamp == null) return '';
    DateTime date;
    if (timestamp is DateTime) {
      date = timestamp;
    } else if (timestamp is String) {
      date = DateTime.tryParse(timestamp) ?? DateTime.now();
    } else {
      return '';
    }
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}/${date.year}';
  }

  // ─── FRIENDS SUB-TABS ───

  Widget _buildFriendsSubTabs(FriendsService fs) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildSubTab('Friends', fs.friends.length, 0),
          _buildSubTab('Requests', fs.pendingRequests.length, 1),
          _buildSubTab('Sent', fs.sentRequests.length, 2),
        ],
      ),
    );
  }

  Widget _buildSubTab(String label, int count, int index) {
    final isActive = _friendsSubTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _friendsSubTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                index == 0 ? Icons.group : (index == 1 ? Icons.person_add : Icons.send),
                size: 16,
                color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                '$label ($count)',
                style: AppTypography.labelMd.copyWith(
                  color: isActive ? AppColors.primary : AppColors.onSurfaceVariant,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── FRIENDS LIST ───

  Widget _buildFriendsList(FriendsService fs) {
    if (fs.friends.isEmpty) {
      return _buildEmptyState(Icons.group_add, 'No friends yet. Add friends by username to get started!');
    }

    return Column(
      children: fs.friends.map((friend) => _buildFriendCard(friend, fs)).toList(),
    );
  }

  Widget _buildFriendCard(Map<String, dynamic> friend, FriendsService fs) {
    final profile = friend['profile'] as Map<String, dynamic>?;
    final photoURL = profile?['photo_url'] as String?;
    final handle = profile?['handle'] as String? ?? 'unknown';
    final displayName = profile?['display_name'] as String? ?? 'Unknown User';
    final listeningStatus = fs.getListeningStatus(friend);
    final friendUid = friend['friendUid'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          // Tappable avatar
          GestureDetector(
            onTap: () => FriendProfileSheet.show(
              context,
              friend: friend,
              friendsService: fs,
              onInviteTogether: () => _handleTogetherInvite(friendUid),
              onRemoveFriend: () => _handleRemoveFriend(friendUid),
            ),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.surfaceVariant,
              backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
              child: photoURL == null ? const Icon(Icons.person, color: AppColors.onSurfaceVariant) : null,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: GestureDetector(
              onTap: () => FriendProfileSheet.show(
                context,
                friend: friend,
                friendsService: fs,
                onInviteTogether: () => _handleTogetherInvite(friendUid),
                onRemoveFriend: () => _handleRemoveFriend(friendUid),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('@$handle', style: AppTypography.labelLg.copyWith(fontWeight: FontWeight.w700)),
                  Text(displayName, style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
                  if (listeningStatus != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.equalizer, size: 14, color: Colors.greenAccent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Listening to $listeningStatus',
                            style: AppTypography.labelSm.copyWith(color: Colors.greenAccent),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.greenAccent,
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.greenAccent.withOpacity(0.4), blurRadius: 4)],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Action buttons
          IconButton(
            onPressed: () => _handleTogetherInvite(friendUid),
            icon: const Icon(Icons.headphones, color: AppColors.primary, size: 22),
            tooltip: 'Invite to Together',
          ),
          IconButton(
            onPressed: () => _handleRemoveFriend(friendUid),
            icon: Icon(Icons.person_remove, color: Colors.redAccent.withOpacity(0.7), size: 22),
            tooltip: 'Remove friend',
          ),
        ],
      ),
    );
  }

  // ─── REQUESTS LIST ───

  Widget _buildRequestsList(FriendsService fs) {
    if (fs.pendingRequests.isEmpty) {
      return _buildEmptyState(Icons.inbox, 'No pending friend requests.');
    }

    return Column(
      children: fs.pendingRequests.map((request) => _buildRequestCard(request, fs)).toList(),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request, FriendsService fs) {
    final profile = request['senderProfile'] as Map<String, dynamic>?;
    final photoURL = profile?['photo_url'] as String?;
    final handle = profile?['handle'] as String? ?? 'Unknown';
    final displayName = profile?['display_name'] as String? ?? 'Unknown User';
    final requestId = request['id'] as String;
    final fromUid = request['fromUid'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surfaceVariant,
                backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
                child: photoURL == null ? const Icon(Icons.person, color: AppColors.onSurfaceVariant) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('@$handle', style: AppTypography.labelLg.copyWith(fontWeight: FontWeight.w700)),
                    Text(displayName, style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
                    if (profile == null)
                      Text(
                        '(Sender hasn\'t completed profile setup)',
                        style: AppTypography.labelSm.copyWith(color: AppColors.primary),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => fs.acceptFriendRequest(requestId, fromUid),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Accept'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => fs.declineFriendRequest(requestId),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Decline'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    side: BorderSide(color: AppColors.surfaceVariant.withOpacity(0.5)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── SENT LIST ───

  Widget _buildSentList(FriendsService fs) {
    if (fs.sentRequests.isEmpty) {
      return _buildEmptyState(Icons.send, 'No sent friend requests.');
    }

    return Column(
      children: fs.sentRequests.map((request) => _buildSentCard(request, fs)).toList(),
    );
  }

  Widget _buildSentCard(Map<String, dynamic> request, FriendsService fs) {
    final profile = request['recipientProfile'] as Map<String, dynamic>?;
    final photoURL = profile?['photo_url'] as String?;
    final handle = profile?['handle'] as String? ?? 'Unknown';
    final displayName = profile?['display_name'] as String? ?? 'Unknown User';
    final requestId = request['id'] as String;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surfaceVariant,
            backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
            child: photoURL == null ? const Icon(Icons.person, color: AppColors.onSurfaceVariant) : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('@$handle', style: AppTypography.labelLg.copyWith(fontWeight: FontWeight.w700)),
                Text(displayName, style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
                if (profile == null)
                  Text(
                    '(Recipient hasn\'t completed profile setup)',
                    style: AppTypography.labelSm.copyWith(color: AppColors.primary),
                  ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => fs.declineFriendRequest(requestId),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Cancel'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              side: BorderSide(color: AppColors.surfaceVariant.withOpacity(0.5)),
            ),
          ),
        ],
      ),
    );
  }

  // ─── EMPTY STATE ───

  Widget _buildEmptyState(IconData icon, String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.onSurfaceVariant.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TOGETHER TAB (existing implementation)
  // ═══════════════════════════════════════════════════════════

  Widget _buildRoomSetup() {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth > 600;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text('Listen Together', style: AppTypography.headlineLgMobile),
            const SizedBox(height: 8),
            Text(
              'Create a room or join a friend\'s session to listen in sync.',
              style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),

            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _buildHostCard()),
                  const SizedBox(width: 24),
                  Expanded(child: _buildJoinCard()),
                ],
              )
            else
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: _buildHostCard()),
                    SizedBox(height: ResponsiveUtils.scale(context, 16.0)),
                    Expanded(child: _buildJoinCard()),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildHostCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.podcasts, color: AppColors.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Text('Host a Room', style: AppTypography.titleLg),
            ],
          ),
          const SizedBox(height: 12),
          Text('Start a session and share the 4-digit code with a friend.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _hostRoom,
              icon: _isLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                  : const Icon(Icons.add),
              label: const Text('Create Room'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceVariant.withOpacity(0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.surfaceVariant, shape: BoxShape.circle),
                child: const Icon(Icons.headphones, color: AppColors.onSurface, size: 28),
              ),
              const SizedBox(width: 16),
              Text('Join a Room', style: AppTypography.titleLg),
            ],
          ),
          const SizedBox(height: 12),
          Text('Enter a friend\'s 4-digit room code to sync up.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant)),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: AppTypography.headlineLgMobile.copyWith(letterSpacing: 8),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '0000',
                    hintStyle: AppTypography.headlineLgMobile.copyWith(letterSpacing: 8, color: AppColors.onSurfaceVariant.withValues(alpha: 0.3)),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                onPressed: _isLoading ? null : _joinRoom,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.all(18),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Icon(Icons.arrow_forward),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActiveRoom(RoomService roomService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.surface, AppColors.surface.withOpacity(0.5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.05), blurRadius: 40, spreadRadius: 10)],
          ),
          child: Column(
            children: [
              Text(
                roomService.isHosting ? 'You are hosting' : 'Listening together',
                style: AppTypography.labelLg.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(roomService.roomCode ?? '', style: AppTypography.displayLg.copyWith(letterSpacing: 12)),
              const SizedBox(height: 8),
              Text('ROOM CODE', style: AppTypography.labelSm.copyWith(color: AppColors.onSurfaceVariant, letterSpacing: 4)),
              const SizedBox(height: 48),
              if (roomService.roomState != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.people, color: AppColors.onSurfaceVariant, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${(roomService.roomState!['listeners'] as List?)?.length ?? 0} Listeners',
                      style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        roomService.roomState!['isPremiumSync'] ? Icons.sync : Icons.library_music,
                        color: AppColors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        roomService.roomState!['isPremiumSync'] ? 'Synced Playback' : 'Shared Stash',
                        style: AppTypography.labelMd,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: TextButton.icon(
            onPressed: () => roomService.leaveRoom(),
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            label: const Text('Leave Room', style: TextStyle(color: Colors.redAccent)),
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 24)),
          ),
        ),
        const SizedBox(height: 100),
      ],
    );
  }
}
