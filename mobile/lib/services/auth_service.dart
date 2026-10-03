import 'dart:async';
import '../utils/logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:firebase_auth/firebase_auth.dart' hide OAuthProvider;
import 'package:google_sign_in/google_sign_in.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user_profile.dart';
import 'profile_service.dart';

class AuthService extends ChangeNotifier with WidgetsBindingObserver {
  // Day 3 Batch 1: `late final` defers evaluation to first use so a failed
  // `Firebase.initializeApp()` cannot crash AuthService construction during
  // widget build — the app degrades to the guest/offline path instead.
  late final FirebaseAuth _auth = FirebaseAuth.instance;

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final ProfileService _profileService;

  // FIX: On Android, do NOT pass clientId — let google-services.json handle it.
  // Passing clientId forces a slow web-based OAuth flow instead of the fast native GIS flow.
  // Only pass clientId on web/desktop where google-services.json isn't available.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: (kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.linux)
        ? '421681742261-k2d74jhghstrpqjf2h9a896gjukid8ve.apps.googleusercontent.com'
        : null,
    scopes: [
      'email',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  User? _firebaseUser;
  UserProfile? _userProfileModel;
  bool _hasSkippedAuth = false;
  bool _isLoading = true;
  bool _loginInProgress = false;
  bool _isLoggingOut = false;
  bool _onboardingCompleted = false;
  bool _needsProfileSetup = false;
  bool _profileFetched = false;
  bool _isGoogleConnected = false;
  StreamSubscription? _authStateSub;

  // FIX: Cache SharedPreferences to avoid repeated disk I/O
  SharedPreferences? _prefs;

  // Getters
  User? get firebaseUser => _firebaseUser;
  UserProfile? get userProfileModel => _userProfileModel;
  bool get hasSkippedAuth => _hasSkippedAuth;
  bool get isLoading => _isLoading;
  bool get loginInProgress => _loginInProgress;
  bool get isLoggingOut => _isLoggingOut;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get needsProfileSetup => _needsProfileSetup;
  bool get isGoogleConnected => _isGoogleConnected;

  String? get uid => _firebaseUser?.uid;

  AuthService(this._profileService) {
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> _initialize() async {
    final stopwatch = Stopwatch()..start();
    try {
      final prefs = await _getPrefs();
      appLogger.i('[Auth] SharedPreferences loaded in ${stopwatch.elapsedMilliseconds}ms');

      try {
        final oldToken = prefs.getString('wavvy_drive_token');
        if (oldToken != null) {
          await _secureStorage.write(key: 'wavvy_drive_token', value: oldToken);
          await prefs.remove('wavvy_drive_token');
        }
      } catch (e) {
        appLogger.e('Failed to migrate drive token: $e');
      }

      final skipped = prefs.getBool('wavvy_skip_auth') ?? false;
      if (skipped) {
        _hasSkippedAuth = true;
      }

      // Check if drive token exists to set initial Google connection state
      try {
        final hasDriveToken = await _secureStorage.read(key: 'wavvy_drive_token') != null;
        _isGoogleConnected = hasDriveToken;
      } catch (e) {
        appLogger.e('Failed to read drive token: $e');
        _isGoogleConnected = false;
      }

      final onboarding = prefs.getBool('wavvy_onboarding_completed') ?? false;
      _onboardingCompleted = onboarding;

      _authStateSub = _auth.authStateChanges().listen((User? user) async {
        _firebaseUser = user;
        if (user != null) {
          // Mark that user has logged in (enables fast silent sign-in on next cold start)
          if (prefs.getBool('wavvy_has_logged_in') != true) {
            await prefs.setBool('wavvy_has_logged_in', true);
          }

          // FIX: If loginWithGoogle() already fetched the profile, skip all redundant work
          if (_profileFetched) {
            _isLoading = false;
            notifyListeners();
            return;
          }

          // Attempt fast cache load
          final cacheStopwatch = Stopwatch()..start();
          final cachedProfile = await _profileService.getCachedProfile(user.uid);
          appLogger.i('[Auth] Cache lookup took ${cacheStopwatch.elapsedMilliseconds}ms');
          if (cachedProfile != null) {
            _userProfileModel = cachedProfile;
            _isLoading = false;
            _needsProfileSetup = false;
            notifyListeners();
          }



          // PERF: If cache hit, fire-and-forget the network fetch (don't block UI).
          // If cache miss, await it so we have something to show.
          if (cachedProfile != null) {
            _fetchAndSyncProfile(user); // fire-and-forget, no timeout needed
          } else {
            try {
              // Add a timeout to prevent indefinite splash screen hang if offline
              await _fetchAndSyncProfile(user).timeout(const Duration(seconds: 3));
            } catch (e) {
              appLogger.w('Profile fetch timed out or failed (likely offline): $e');
            }
          }

          if (_hasSkippedAuth) {
            _hasSkippedAuth = false;
            await prefs.remove('wavvy_skip_auth');
          }
        } else {
          if (!_hasSkippedAuth) {
            final hasLoggedInBefore = prefs.getBool('wavvy_has_logged_in') == true;
            if (hasLoggedInBefore) {
              try {
                final silentStopwatch = Stopwatch()..start();
                // Attempt silent sign-in with a short timeout to prevent hanging
                final googleUser = await _googleSignIn.signInSilently().timeout(
                  const Duration(seconds: 3),
                  onTimeout: () => null,
                );
                appLogger.i('[Auth] signInSilently took ${silentStopwatch.elapsedMilliseconds}ms');
                if (googleUser != null) {
                  final googleAuth = await googleUser.authentication;
                  if (googleAuth.accessToken != null) {
                    _secureStorage.write(key: 'wavvy_drive_token', value: googleAuth.accessToken!);
                  }
                  final credential = GoogleAuthProvider.credential(
                    accessToken: googleAuth.accessToken,
                    idToken: googleAuth.idToken,
                  );
                  await _auth.signInWithCredential(credential);
                  // Refresh last login time so token validity stays fresh conceptually
                  await prefs.setInt('wavvy_last_login_time', DateTime.now().millisecondsSinceEpoch);
                  return; // Let the next stream event handle the successful login
                }
              } catch (e) {
                appLogger.w('Silent Google sign-in failed: $e');
              }
            }
          }
          _userProfileModel = null;
          _needsProfileSetup = false;
          _profileFetched = false;
        }
        _isLoading = false;
        notifyListeners();
      });

      appLogger.i('[Auth] _initialize completed in ${stopwatch.elapsedMilliseconds}ms');
    } catch (e) {
      appLogger.e('Error initializing AuthService: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchAndSyncProfile(User user) async {
    try {
      final stopwatch = Stopwatch()..start();
      final profile = await _profileService.fetchProfile(user.uid);
      appLogger.i('[Auth] Firestore profile fetch took ${stopwatch.elapsedMilliseconds}ms');
      if (profile != null) {
        _userProfileModel = profile;
        _needsProfileSetup = false;
      } else {
        final autoProfile = UserProfile(
          uid: user.uid,
          email: user.email,
          username: '',
          displayName: (user.displayName?.trim().isNotEmpty == true)
              ? user.displayName!
              : (user.email?.split('@').first ?? 'Wavvy User'),
          photoURL: user.photoURL,
          bio: '',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await _profileService.createProfile(autoProfile);
        markProfileSetupComplete(autoProfile);
      }
      notifyListeners();
    } catch (e) {
      appLogger.e('Error fetching/syncing user profile: $e');
      rethrow;
    }
  }

  // Google Sign-In
  Future<void> loginWithGoogle() async {
    if (_loginInProgress) return;
    _loginInProgress = true;
    notifyListeners();

    final totalStopwatch = Stopwatch()..start();

    try {
      // FIX: Set _profileFetched BEFORE signInWithCredential so the authStateChanges
      // listener knows to skip redundant work when it fires
      _profileFetched = true;

      // Phase 1: Google Sign-In (user interaction)
      final phase1 = Stopwatch()..start();
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _profileFetched = false;
        throw Exception('Login Cancelled');
      }
      appLogger.i('[Auth] Phase 1 - Google Sign-In dialog: ${phase1.elapsedMilliseconds}ms');

      // Phase 2: Get auth tokens
      final phase2 = Stopwatch()..start();
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      appLogger.i('[Auth] Phase 2 - Token exchange: ${phase2.elapsedMilliseconds}ms');
      
      // Store Drive token (non-blocking)
      if (googleAuth.accessToken != null) {
        _secureStorage.write(key: 'wavvy_drive_token', value: googleAuth.accessToken!);
      }

      // Phase 3: Firebase credential sign-in
      final phase3 = Stopwatch()..start();
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final UserCredential userCred = await _auth.signInWithCredential(credential);
      final User? user = userCred.user;
      appLogger.i('[Auth] Phase 3 - Firebase signInWithCredential: ${phase3.elapsedMilliseconds}ms');

      if (user != null) {
        final prefs = await _getPrefs();


        // Phase 4: Fetch or auto-create profile (cache-first — fast path for returning users)
        final phase4 = Stopwatch()..start();
        final cachedProfile = await _profileService.getCachedProfile(user.uid);
        if (cachedProfile != null) {
          _userProfileModel = cachedProfile;
          _needsProfileSetup = false;
          notifyListeners();
          _fetchAndSyncProfile(user).catchError((_) {}); // fire-and-forget — background
        } else {
          final autoProfile = UserProfile(
            uid: user.uid,
            email: user.email,
            username: '',
            displayName: (user.displayName?.trim().isNotEmpty == true)
                ? user.displayName!
                : (user.email?.split('@').first ?? 'Wavvy User'),
            photoURL: user.photoURL,
            bio: '',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
          await _profileService.createProfile(autoProfile);
          markProfileSetupComplete(autoProfile);
          _fetchAndSyncProfile(user).catchError((_) {});
        }
        appLogger.i('[Auth] Phase 4 - Profile fetch/create (cache ${cachedProfile != null ? "hit" : "miss"}): ${phase4.elapsedMilliseconds}ms');
        
        _hasSkippedAuth = false;
        _isGoogleConnected = true;

        // Batch SharedPreferences writes to avoid sequential disk flushing delays
        Future.wait([
          prefs.setBool('wavvy_has_logged_in', true),
          prefs.remove('wavvy_skip_auth'),
          prefs.setInt('wavvy_last_login_time', DateTime.now().millisecondsSinceEpoch),
        ]).catchError((e) {
          appLogger.e('Failed to save auth preferences: $e');
          return <bool>[];
        });
      }

      appLogger.i('[Auth] ✅ TOTAL loginWithGoogle: ${totalStopwatch.elapsedMilliseconds}ms');
    } catch (e) {
      _profileFetched = false;
      appLogger.e('Google Sign-In failed: $e');
      rethrow;
    } finally {
      _loginInProgress = false;
      notifyListeners();
    }
  }

  Future<String?> getDriveToken({bool promptLogin = true}) async {
    try {
      // FIX: Always get a fresh token instead of relying on cached token in secure storage
      // Google tokens expire after 1 hour. Using signInSilently refreshes it automatically.
      final GoogleSignInAccount? googleUser = promptLogin
          ? (await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn())
          : await _googleSignIn.signInSilently();

      if (googleUser != null) {
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        if (googleAuth.accessToken != null) {
          await _secureStorage.write(key: 'wavvy_drive_token', value: googleAuth.accessToken!);
          if (!_isGoogleConnected) {
            _isGoogleConnected = true;
            notifyListeners();
          }
          return googleAuth.accessToken;
        }
      }
    } catch (e) {
      appLogger.e('Failed to get Google Drive token: $e');
    }
    return null;
  }

  Future<String?> getStreamingToken() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();
      if (googleUser != null) {
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        if (googleAuth.accessToken != null) {
          return googleAuth.accessToken;
        }
      }
      
      // Fallback to secure storage if silent sign in failed but we have a token
      return await _secureStorage.read(key: 'wavvy_drive_token');
    } catch (e) {
      appLogger.e('Failed to get streaming token: $e');
      return await _secureStorage.read(key: 'wavvy_drive_token');
    }
  }

  Future<void> skipAuth() async {
    try {
      final prefs = await _getPrefs();
      await _auth.signOut();
      _firebaseUser = null;
      _userProfileModel = null;
      _hasSkippedAuth = true;
      _needsProfileSetup = false;
      await prefs.setBool('wavvy_skip_auth', true);
      notifyListeners();
    } catch (e) {
      appLogger.e('Sign out failed during skip: $e');
    }
  }

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    final prefs = await _getPrefs();
    await prefs.setBool('wavvy_onboarding_completed', true);
    notifyListeners();
  }

  void markProfileSetupComplete(UserProfile profile) {
    _userProfileModel = profile;
    _needsProfileSetup = false;
    notifyListeners();
  }

  void updateLocalProfile(UserProfile profile) {
    _userProfileModel = profile;
    notifyListeners();
  }

  Future<void> resetSkippedAuth() async {
    _hasSkippedAuth = false;
    try {
      final prefs = await _getPrefs();
      await prefs.remove('wavvy_skip_auth');
    } catch (e) {
      appLogger.e('Failed to reset skip auth flag: $e');
    }
    notifyListeners();
  }

  Future<void> logout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    try {
      final prefs = await _getPrefs();
      
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        appLogger.e('Google Sign-Out failed: $e');
      }

      await _auth.signOut();
      _firebaseUser = null;
      _userProfileModel = null;
      _hasSkippedAuth = false;
      _onboardingCompleted = false;
      _needsProfileSetup = false;
      _profileFetched = false;
      _isGoogleConnected = false;
      await prefs.remove('wavvy_skip_auth');
      await _secureStorage.delete(key: 'wavvy_drive_token');
      await prefs.remove('wavvy_onboarding_completed');
      await prefs.remove('wavvy_has_logged_in');
      await prefs.remove('wavvy_last_login_time');
      await _profileService.clearCachedProfile();
      notifyListeners();
    } catch (e) {
      appLogger.e('Logout failed: $e');
    } finally {
      _isLoggingOut = false;
    }
  }

  @override
  void dispose() {
    _authStateSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_userProfileModel == null) return;
    
    if (state == AppLifecycleState.resumed || state == AppLifecycleState.paused) {
      final updated = _userProfileModel!.copyWith(lastActive: DateTime.now());
      updateLocalProfile(updated);
      _profileService.updateProfile(updated, immediate: false);
    }
  }
}
