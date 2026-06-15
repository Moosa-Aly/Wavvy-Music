import 'dart:async';
import '../utils/logger.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide OAuthProvider;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Configure Google Sign-In with Drive scopes
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '421681742261-k2d74jhghstrpqjf2h9a896gjukid8ve.apps.googleusercontent.com',
    scopes: [
      'email',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  User? _firebaseUser;
  Map<String, dynamic>? _userProfile;
  bool _hasSkippedAuth = false;
  bool _isLoading = true;
  bool _loginInProgress = false;
  bool _onboardingCompleted = false;
  StreamSubscription? _authStateSub;

  // Getters
  User? get firebaseUser => _firebaseUser;
  Map<String, dynamic>? get userProfile => _userProfile;
  bool get hasSkippedAuth => _hasSkippedAuth;
  bool get isLoading => _isLoading;
  bool get loginInProgress => _loginInProgress;
  bool get onboardingCompleted => _onboardingCompleted;

  String? get uid => _supabase.auth.currentUser?.id ?? _firebaseUser?.uid;

  // Constructor
  AuthService() {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final oldToken = prefs.getString('wavvy_drive_token');
      if (oldToken != null) {
        await _secureStorage.write(key: 'wavvy_drive_token', value: oldToken);
        await prefs.remove('wavvy_drive_token');
      }

      final skipped = prefs.getBool('wavvy_skip_auth') ?? false;
      if (skipped) {
        _hasSkippedAuth = true;
      }

      final onboarding = prefs.getBool('wavvy_onboarding_completed') ?? false;
      _onboardingCompleted = onboarding;

      _authStateSub = _auth.authStateChanges().listen((User? user) async {
        _firebaseUser = user;
        if (user != null) {
          await _ensureSupabaseAuth();
          _fetchAndSyncProfile();
          _hasSkippedAuth = true;
          await prefs.setBool('wavvy_skip_auth', true);
        } else {
          _userProfile = null;
        }
        _isLoading = false;
        notifyListeners();
      });
    } catch (e) {
      appLogger.e('Error initializing AuthService: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _ensureSupabaseAuth() async {
    try {
      final currentSession = _supabase.auth.currentSession;
      if (currentSession != null) return;

      final GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();
      if (googleUser == null) return;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null) return;

      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
        accessToken: googleAuth.accessToken,
      );
      appLogger.i('Supabase Auth session restored');
    } catch (e) {
      appLogger.e('Supabase Auth restore failed: $e');
    }
  }

  Future<void> _fetchAndSyncProfile() async {
    final user = _firebaseUser;
    final sbUserId = uid;
    if (user == null || sbUserId == null) return;

    try {
      _userProfile ??= {
        'display_name': user.displayName ?? 'Guest',
        'email': user.email,
        'photo_url': user.photoURL,
        'handle': '',
      };
      notifyListeners();

      final docSnap = await _supabase
          .from('profiles')
          .select()
          .eq('id', sbUserId)
          .maybeSingle();

      if (docSnap == null) {
        final profileData = {
          'id': sbUserId,
          'display_name': user.displayName ?? 'Guest',
          'email': user.email,
          'photo_url': user.photoURL,
          'handle': '',
          'created_at': DateTime.now().toIso8601String(),
          'username_last_changed': null,
          'profile_photo_last_changed': null,
        };
        await _supabase.from('profiles').upsert(profileData, onConflict: 'id');
        _userProfile = profileData;
      } else {
        final data = Map<String, dynamic>.from(docSnap);
        bool needsUpdate = false;
        final updates = <String, dynamic>{};

        if (user.photoURL != null && data['photo_url'] != user.photoURL) {
          updates['photo_url'] = user.photoURL;
          data['photo_url'] = user.photoURL;
          needsUpdate = true;
        }

        if (user.displayName != null &&
            (data['display_name'] == null || data['display_name'] == 'Guest')) {
          updates['display_name'] = user.displayName;
          data['display_name'] = user.displayName;
          needsUpdate = true;
        }

        if (needsUpdate) {
          await _supabase.from('profiles').update(updates).eq('id', sbUserId);
        }
        _userProfile = data;
        notifyListeners();
      }
    } catch (e) {
      appLogger.e('Error fetching/syncing user profile: $e');
      _userProfile = {
        'display_name': _firebaseUser?.displayName ?? 'Guest',
        'email': _firebaseUser?.email,
        'photo_url': _firebaseUser?.photoURL,
        'handle': '',
      };
    }
  }

  // Google Sign-In -> Firebase Auth + Supabase Auth
  Future<void> loginWithGoogle() async {
    if (_loginInProgress) return;
    _loginInProgress = true;
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google Sign-In was cancelled or failed due to a missing SHA-1 signature. Please check your Firebase configuration.');
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      if (googleAuth.accessToken != null) {
        await _secureStorage.write(key: 'wavvy_drive_token', value: googleAuth.accessToken!);
      }

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCred = await _auth.signInWithCredential(credential);
      final User? user = userCred.user;

      if (user != null) {
        if (googleAuth.idToken != null) {
          try {
            await _supabase.auth.signInWithIdToken(
              provider: OAuthProvider.google,
              idToken: googleAuth.idToken!,
              accessToken: googleAuth.accessToken,
            );
            appLogger.i('Supabase Auth sign-in successful');
          } catch (e) {
            appLogger.e('Supabase Auth sign-in failed: $e');
          }
        }
        _fetchAndSyncProfile();
        _hasSkippedAuth = true;
        await prefs.setBool('wavvy_skip_auth', true);
      }
    } catch (e) {
      appLogger.e('Google Sign-In failed: $e');
      rethrow;
    } finally {
      _loginInProgress = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> getDriveToken({bool promptLogin = true}) async {
    try {
      final cachedToken = await _secureStorage.read(key: 'wavvy_drive_token');
      if (cachedToken != null) {
        return cachedToken;
      }

      final GoogleSignInAccount? googleUser = promptLogin
          ? (await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn())
          : await _googleSignIn.signInSilently();

      if (googleUser != null) {
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        if (googleAuth.accessToken != null) {
          await _secureStorage.write(key: 'wavvy_drive_token', value: googleAuth.accessToken!);
          return googleAuth.accessToken;
        }
      }
    } catch (e) {
      appLogger.e('Failed to get Google Drive token: $e');
    }
    return null;
  }

  Future<void> skipAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _auth.signOut();
      _firebaseUser = null;
      _userProfile = null;
      _hasSkippedAuth = true;
      await prefs.setBool('wavvy_skip_auth', true);
      notifyListeners();
    } catch (e) {
      appLogger.e('Sign out failed during skip: $e');
    }
  }

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('wavvy_onboarding_completed', true);
    notifyListeners();
  }

  Future<void> updateProfile({required String handle, required String displayName, required String bio}) async {
    final sbUserId = uid;
    if (sbUserId == null || _userProfile == null) throw Exception('User not logged in');

    final cleanHandle = handle.trim().toLowerCase();
    final cleanDisplayName = displayName.trim();
    final cleanBio = bio.trim();

    if (cleanDisplayName.isEmpty) throw Exception('Display name cannot be empty.');
    if (cleanDisplayName.length > 50) throw Exception('Display name is too long (max 50 chars).');
    
    if (cleanBio.length > 160) throw Exception('Bio is too long (max 160 chars).');

    if (cleanHandle.isNotEmpty) {
      if (cleanHandle.length < 3) throw Exception('Username must be at least 3 characters.');
      if (cleanHandle.length > 20) throw Exception('Username is too long (max 20 chars).');
      final validCharacters = RegExp(r'^[a-z0-9_]+$');
      if (!validCharacters.hasMatch(cleanHandle)) {
        throw Exception('Username can only contain lowercase letters, numbers, and underscores.');
      }
    }

    Map<String, dynamic> updates = {};

    if (cleanDisplayName != _userProfile!['display_name']) {
      updates['display_name'] = cleanDisplayName;
    }

    if (cleanBio != (_userProfile!['bio'] ?? '')) {
      updates['bio'] = cleanBio;
    }

    if (cleanHandle != _userProfile!['handle']) {
      final lastChangedStr = _userProfile!['username_last_changed'];
      if (lastChangedStr != null) {
        final lastChanged = DateTime.parse(lastChangedStr);
        final difference = DateTime.now().difference(lastChanged);
        if (difference.inDays < 7) {
          throw Exception('Username can only be changed once every 7 days. Try again later.');
        }
      }
      updates['handle'] = cleanHandle;
      updates['username_last_changed'] = DateTime.now().toIso8601String();
    }

    if (updates.isNotEmpty) {
      await _supabase.from('profiles').update(updates).eq('id', sbUserId);
      _userProfile!.addAll(updates);
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        appLogger.e('Google Sign-Out failed: $e');
      }

      await _supabase.auth.signOut();
      await _auth.signOut();
      _firebaseUser = null;
      _userProfile = null;
      _hasSkippedAuth = false;
      _onboardingCompleted = false;
      await prefs.remove('wavvy_skip_auth');
      await _secureStorage.delete(key: 'wavvy_drive_token');
      await prefs.remove('wavvy_onboarding_completed');
      notifyListeners();
    } catch (e) {
      appLogger.e('Logout failed: $e');
    }
  }

  @override
  void dispose() {
    _authStateSub?.cancel();
    super.dispose();
  }
}
