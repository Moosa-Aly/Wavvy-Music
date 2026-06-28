import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../utils/logger.dart';

class ProfileService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SupabaseClient _supabase = Supabase.instance.client;
  
  static const String _cacheKey = 'wavvy_user_profile_cache';
  Timer? _debounceTimer;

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
    } catch (e) {
      appLogger.e('Error caching profile: $e');
    }
  }

  Future<void> clearCachedProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (e) {
      appLogger.e('Error clearing cached profile: $e');
    }
  }

  // Firestore
  Future<UserProfile?> fetchProfile(String uid) async {
    try {
      // 1. Fetch from Firestore (100% Source of Truth for Login/Auth)
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final profile = UserProfile.fromFirestore(doc);
        await setCachedProfile(profile);
        
        // AWAIT Supabase sync so social features can find this user immediately
        try {
          await _syncToSupabase(profile);
        } catch (e) {
          // Non-fatal — profile is in Firestore, social fallback will handle it
          appLogger.e('Supabase sync failed during fetch (non-fatal): $e');
        }
        
        return profile;
      }
    } catch (e) {
      appLogger.e('Error fetching profile from Firestore: $e');
    }
    return null;
  }

  Future<UserProfile> createProfile(UserProfile profile) async {
    try {
      final docRef = _firestore.collection('users').doc(profile.uid);
      await docRef.set(profile.toFirestore());
      await setCachedProfile(profile);
      // AWAIT the Supabase sync so profile exists before social features are used
      try {
        await _syncToSupabase(profile);
      } catch (e) {
        // Supabase failure is non-fatal — profile is still in Firestore
        // Social features will fall back to Firestore for user lookup
        appLogger.e('Supabase sync failed during profile creation (non-fatal): $e');
      }
      return profile;
    } catch (e) {
      appLogger.e('Error creating profile: $e');
      rethrow;
    }
  }

  Future<void> updateProfile(UserProfile profile, {bool immediate = false}) async {
    // Update local cache first
    await setCachedProfile(profile);
    
    if (immediate) {
      _debounceTimer?.cancel();
      await _writeProfileToBackend(profile);
    } else {
      // 5-minute debounce for non-critical updates like bio/displayName
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(minutes: 5), () {
        _writeProfileToBackend(profile);
      });
    }
  }

  Future<void> _writeProfileToBackend(UserProfile profile) async {
    try {
      final docRef = _firestore.collection('users').doc(profile.uid);
      await docRef.update(profile.toFirestore());
      _syncToSupabase(profile);
    } catch (e) {
      appLogger.e('Error writing profile to Firestore: $e');
      rethrow;
    }
  }

  Future<bool> isUsernameTaken(String username) async {
    try {
      // Check Firestore strictly (since it's the 100% source of truth now)
      final querySnapshot = await _firestore
          .collection('users')
          .where('handle', isEqualTo: username)
          .limit(1)
          .get();
          
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      appLogger.e('Error checking username: $e');
      return false; // Fail open to allow retry
    }
  }

  // Supabase Background Sync (Best Effort)
  Future<void> _syncToSupabase(UserProfile profile) async {
    try {
      final data = {
        'id': profile.uid, // Supabase allows text ID, so firebase uid can be used safely
        'display_name': profile.displayName,
        'email': profile.email,
        'handle': profile.username,
        'bio': profile.bio,
        'photo_url': profile.photoURL,
        'avatar_url': profile.photoURL,
        'status': profile.status,
        'listening_activity': profile.listeningActivity,
        'last_active': profile.lastActive?.toIso8601String() ?? DateTime.now().toIso8601String(),
        'username_last_changed': profile.usernameLastChangedAt?.toIso8601String(),
        'profile_photo_last_changed': profile.photoLastChangedAt?.toIso8601String(),
        'status_last_changed_at': profile.statusLastChangedAt?.toIso8601String(),
      };
      await _supabase.from('profiles').upsert(data);
    } catch (e) {
      appLogger.e('❌ Supabase profile sync FAILED: $e');
      // Re-throw so callers can handle the failure (e.g., show retry UI)
      rethrow;
    }
  }

  Future<void> updateListeningActivity(String uid, bool isListening, String? currentTrack) async {
    try {
      final data = {
        'id': uid,
        'isListening': isListening,
        'currentTrack': currentTrack,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
      await _supabase.from('profiles').upsert(data);
    } catch (e) {
      appLogger.w('Failed to update listening activity: $e');
    }
  }
}
