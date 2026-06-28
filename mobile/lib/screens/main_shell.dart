import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'home_screen.dart';
import 'player_screen.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'social_screen.dart';
import 'now_playing_screen.dart';
import '../widgets/mini_player.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../services/listening_stats_service.dart';
import 'wrapped_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const PlayerScreen(),
    const LibraryScreen(),
    const PlaylistsScreen(),
    const SocialScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowRecap();
    });
  }

  Future<void> _checkAndShowRecap() async {
    final statsService = Provider.of<ListeningStatsService>(context, listen: false);
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();

    // Weekly recap: Every Sunday
    if (now.weekday == DateTime.sunday) {
      final lastWeeklyStr = prefs.getString('last_weekly_recap');
      final todayStr = DateFormat('yyyy-MM-dd').format(now);
      
      if (lastWeeklyStr != todayStr) {
        final data = await statsService.generateWeeklyRecap();
        if (!data.isEmpty) {
          await prefs.setString('last_weekly_recap', todayStr);
          if (mounted) {
             Navigator.of(context).push(MaterialPageRoute(builder: (_) => WrappedScreen(data: data)));
          }
          return; // Don't show both at the exact same time
        }
      }
    }

    // Monthly recap: 1st of the month
    if (now.day == 1) {
      final lastMonthlyStr = prefs.getString('last_monthly_recap');
      final monthStr = DateFormat('yyyy-MM').format(now);

      if (lastMonthlyStr != monthStr) {
        final data = await statsService.generateMonthlyRecap();
        if (!data.isEmpty) {
          await prefs.setString('last_monthly_recap', monthStr);
          if (mounted) {
             Navigator.of(context).push(MaterialPageRoute(builder: (_) => WrappedScreen(data: data)));
          }
        }
      }
    }
  }

  void _openNowPlaying() {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const NowPlayingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Read the bottom padding (navigation bar height)
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    
    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Main content with persistent crossfade transition
          Stack(
            children: List.generate(_screens.length, (index) {
              final isSelected = index == _currentIndex;
              return IgnorePointer(
                ignoring: !isSelected,
                child: AnimatedOpacity(
                  opacity: isSelected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 350),
                  curve: isSelected ? Curves.easeOutCubic : Curves.easeInCubic,
                  child: TickerMode(
                    enabled: isSelected,
                    child: _screens[index],
                  ),
                ),
              );
            }),
          ),
          
          // Persistent Mini Player above Bottom Nav
          Positioned(
            left: 0,
            right: 0,
            bottom: 64 + bottomInset, // Mini player positioned right above the extended bottom nav
            child: MiniPlayer(
              onTap: _openNowPlaying,
            ),
          ),
          
          // Bottom Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF131313),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              padding: EdgeInsets.only(bottom: bottomInset, top: 4),
              height: 64 + bottomInset,
              alignment: Alignment.topCenter,
              child: Theme(
                  data: Theme.of(context).copyWith(
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                  ),
                  child: BottomNavigationBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    type: BottomNavigationBarType.fixed,
                    currentIndex: _currentIndex,
                    selectedItemColor: AppColors.primary,
                    unselectedItemColor: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
                    showSelectedLabels: false,
                    showUnselectedLabels: false,
                    onTap: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.home_outlined),
                        activeIcon: Icon(Icons.home),
                        label: 'Home',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.play_circle_outline),
                        activeIcon: Icon(Icons.play_circle_filled),
                        label: 'Player',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.library_music_outlined),
                        activeIcon: Icon(Icons.library_music),
                        label: 'Library',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.queue_music_outlined),
                        activeIcon: Icon(Icons.queue_music),
                        label: 'Playlists',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.people_outline),
                        activeIcon: Icon(Icons.people),
                        label: 'Together',
                      ),
                    ],
                  ),
                ),
            ),
          ),
        ],
      ),
    );
  }
}
