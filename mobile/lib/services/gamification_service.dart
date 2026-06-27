import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/badge_model.dart';
import 'listening_stats_service.dart';

class GamificationService extends ChangeNotifier {
  final ListeningStatsService _statsService;
  List<BadgeModel> _badges = [];

  List<BadgeModel> get badges => _badges;

  GamificationService(this._statsService) {
    _initBadges();
    _loadUnlockedState();
  }

  void _initBadges() {
    _badges = [
      // Streaks
      BadgeModel(id: 'streak_3', name: 'Spark', description: '3-day listening streak', iconAsset: 'assets/badges/streak_3.png', type: BadgeType.streak, requiredValue: 3),
      BadgeModel(id: 'streak_7', name: 'Flame', description: '7-day listening streak', iconAsset: 'assets/badges/streak_7.png', type: BadgeType.streak, requiredValue: 7),
      BadgeModel(id: 'streak_30', name: 'Inferno', description: '30-day listening streak', iconAsset: 'assets/badges/streak_30.png', type: BadgeType.streak, requiredValue: 30),
      
      // Milestones
      BadgeModel(id: 'play_100', name: 'Century', description: '100 songs fully played', iconAsset: 'assets/badges/play_100.png', type: BadgeType.milestone, requiredValue: 100),
      BadgeModel(id: 'time_10h', name: 'Audiophile', description: '10 hours of listening', iconAsset: 'assets/badges/time_10h.png', type: BadgeType.milestone, requiredValue: 36000000), // 10 hrs in ms
    ];
  }

  Future<void> _loadUnlockedState() async {
    final prefs = await SharedPreferences.getInstance();
    final unlockedData = prefs.getStringList('unlocked_badges') ?? [];
    
    for (int i = 0; i < _badges.length; i++) {
      if (unlockedData.contains(_badges[i].id)) {
        _badges[i] = _badges[i].copyWith(isUnlocked: true, unlockedAt: DateTime.now()); // simplified date logic
      }
    }
    notifyListeners();
  }

  Future<void> checkAchievements() async {
    bool newlyUnlocked = false;
    final prefs = await SharedPreferences.getInstance();
    List<String> unlockedIds = prefs.getStringList('unlocked_badges') ?? [];

    // Check streaks
    final currentStreak = await _statsService.getCurrentStreak();
    
    // Check plays (can be fetched via recap or total query. Simple mockup below)
    // final totalPlays = await DatabaseHelper.instance.getTotalPlays(); 

    for (int i = 0; i < _badges.length; i++) {
      final badge = _badges[i];
      if (!badge.isUnlocked) {
        bool unlock = false;
        if (badge.type == BadgeType.streak && currentStreak >= badge.requiredValue) {
          unlock = true;
        }
        
        if (unlock) {
          _badges[i] = badge.copyWith(isUnlocked: true, unlockedAt: DateTime.now());
          unlockedIds.add(badge.id);
          newlyUnlocked = true;
        }
      }
    }

    if (newlyUnlocked) {
      await prefs.setStringList('unlocked_badges', unlockedIds);
      notifyListeners();
    }
  }
}
