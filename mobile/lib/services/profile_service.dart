import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import '../utils/logger.dart';

class ProfileService extends ChangeNotifier {
  static const String _cacheKey = 'wavvy_user_profile_cache';

  // Cache
  Future<UserProfile?> getCachedProfile(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? jsonStr = prefs.getString(_cacheKey);
      if (jsonStr != null) {
        final Map<String, dynamic> data = jsonDecode(jsonStr);
        if (data['uid'] == uid) {
          return UserProfile.fromCache(data);
        }
      }
    } catch (e) {
      appLogger.e('Error reading cached profile: $e');
    }
    return null;
  }

  Future<void> setCachedProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(profile.toCache()));
      notifyListeners();
    } catch (e) {
      appLogger.e('Error caching profile: $e');
    }
  }

  Future<void> clearCachedProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
      notifyListeners();
    } catch (e) {
      appLogger.e('Error clearing cached profile: $e');
    }
  }

  // Profile operations (local-only, fast, offline)
  Future<UserProfile?> fetchProfile(String uid) async {
    return await getCachedProfile(uid);
  }

  Future<UserProfile> createProfile(UserProfile profile) async {
    await setCachedProfile(profile);
    return profile;
  }

  Future<void> updateProfile(UserProfile profile, {bool immediate = false}) async {
    await setCachedProfile(profile);
  }

  Future<bool> isUsernameTaken(String username) async {
    return false;
  }
}
