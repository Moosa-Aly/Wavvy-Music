import 'utils/logger.dart';
import 'utils/crash_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';

import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'theme/app_typography.dart';
import 'services/auth_service.dart';
import 'services/music_service.dart';
import 'services/settings_service.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_shell.dart';
import 'services/audio_player_service.dart';
import 'services/profile_service.dart';
import 'services/listening_stats_service.dart';
import 'services/sleep_timer_service.dart';
import 'services/chameleon_theme_service.dart';
import 'utils/system_ui_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Day 3 Batch 1: global crash & error boundary — installed before anything
  // can fail so no error escapes to a black-screen crash. Uncaught errors are
  // logged and persisted to `wavvy_crash.log` in the app documents directory.
  CrashHandler.install();

  // Load .env (web Firebase config) — web-only: native Android gets its Firebase
  // config from google-services.json via the Gradle plugin, so .env is dead
  // weight in the APK and is no longer bundled as an asset. Still guarded:
  // a missing/corrupt file must never brick startup.
  if (kIsWeb) {
    try {
      await dotenv.load(fileName: ".env");
    } catch (e) {
      appLogger.e('Failed to load .env (continuing without it): $e');
    }
  }

  // Initialize Firebase — guarded: on failure the app degrades gracefully to
  // the offline/guest path (AuthService handles a missing default app via its
  // internal try/catch) instead of a black-screen startup crash. The dotenv
  // options are only used on the web branch; native uses google-services.json.
  try {
    await Firebase.initializeApp(
      options: kIsWeb
          ? FirebaseOptions(
              apiKey: dotenv.env['FIREBASE_API_KEY'] ?? '',
              authDomain: dotenv.env['FIREBASE_AUTH_DOMAIN'] ?? '',
              projectId: dotenv.env['FIREBASE_PROJECT_ID'] ?? '',
              storageBucket: dotenv.env['FIREBASE_STORAGE_BUCKET'] ?? '',
              messagingSenderId: dotenv.env['FIREBASE_MESSAGING_SENDER_ID'] ?? '',
              appId: dotenv.env['FIREBASE_APP_ID'] ?? '',
            )
          : null,
    );
  } catch (e) {
    appLogger.e('Firebase initialization failed (continuing in offline/guest mode): $e');
  }

  // Activate Firebase App Check in background (non-blocking to avoid 2-10s startup delay)
  if (!kIsWeb) {
    try {
      FirebaseAppCheck.instance.activate(
        androidProvider: kReleaseMode
            ? AndroidProvider.playIntegrity
            : AndroidProvider.debug,
        appleProvider: kReleaseMode
            ? AppleProvider.deviceCheck
            : AppleProvider.debug,
      ).catchError((e) {
        appLogger.e('Firebase App Check activation failed: $e');
      });
    } catch (e) {
      appLogger.e('Firebase App Check activation failed: $e');
    }
  }

  // Force dark status bar + transparent system navigation bar completely
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  ));
  // Show both top status bar and bottom navigation bar (edge-to-edge)
  await SystemUiHelper.setCustomImmersiveMode();
  
  // Lock app to portrait mode only
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Enable high refresh rate (90Hz/120Hz) on Android after binding is fully initialized
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await FlutterDisplayMode.setHighRefreshRate();
      } catch (e) {
        appLogger.e('Failed to set high refresh rate: $e');
      }
    });
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProfileService()),
        ChangeNotifierProxyProvider<ProfileService, AuthService>(
          create: (context) => AuthService(Provider.of<ProfileService>(context, listen: false)),
          update: (context, profile, previous) => previous ?? AuthService(profile),
        ),
        ChangeNotifierProxyProvider<AuthService, MusicService>(
          create: (context) => MusicService(Provider.of<AuthService>(context, listen: false)),
          update: (context, auth, previous) {
            final ms = previous ?? MusicService(auth);
            if (auth.firebaseUser == null && !auth.hasSkippedAuth && !auth.isGoogleConnected) {
              ms.onLogout();
            }
            return ms;
          },
        ),
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProxyProvider<AuthService, ListeningStatsService>(
          create: (context) => ListeningStatsService(Provider.of<AuthService>(context, listen: false)),
          update: (context, auth, previous) => previous ?? ListeningStatsService(auth),
        ),
        ChangeNotifierProxyProvider2<SettingsService, AuthService, AudioPlayerService>(
          create: (context) => AudioPlayerService(),
          update: (context, settings, auth, player) {
            final p = player ?? AudioPlayerService();
            if (settings.isInitialized) {
              p.setVolume(settings.defaultVolume / 100.0);
              p.setAudioQuality(settings.audioQuality);
            }
            p.attachAuthService(auth);
            return p;
          },
        ),
        ChangeNotifierProxyProvider<AudioPlayerService, SleepTimerService>(
          create: (context) => SleepTimerService(Provider.of<AudioPlayerService>(context, listen: false)),
          update: (context, audioPlayer, previous) => previous ?? SleepTimerService(audioPlayer),
        ),
        ChangeNotifierProxyProvider<AudioPlayerService, ChameleonThemeService>(
          create: (context) => ChameleonThemeService(Provider.of<AudioPlayerService>(context, listen: false)),
          update: (context, audioPlayer, previous) => previous ?? ChameleonThemeService(audioPlayer),
        ),
      ],
      child: const WavvyMusicApp(),
    ),
  );
}

class WavvyMusicApp extends StatelessWidget {
  const WavvyMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wavvy Music',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AuthGate(),
      builder: (context, child) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.light,
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child!,
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    Widget _buildCurrentScreen() {
      if (authService.isLoading) {
        return const SplashLoadingScreen(key: ValueKey('splash'));
      }

      if (authService.hasSkippedAuth || authService.firebaseUser != null) {
        if (authService.onboardingCompleted) {
          return const MainShell(key: ValueKey('main_shell'));
        } else {
          return const OnboardingScreen(key: ValueKey('onboarding'));
        }
      }

      return const LoginScreen(key: ValueKey('login'));
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return RepaintBoundary(
          child: FadeTransition(
            key: ValueKey<Key?>(child.key),
            opacity: animation,
            child: child,
          ),
        );
      },
      child: _buildCurrentScreen(),
    );
  }
}

class SplashLoadingScreen extends StatefulWidget {
  const SplashLoadingScreen({super.key});

  @override
  State<SplashLoadingScreen> createState() => _SplashLoadingScreenState();
}

class _SplashLoadingScreenState extends State<SplashLoadingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _textOpacityAnimation;
  late Animation<double> _textSlideAnimation;

  // Must match pubspec.yaml → flutter_native_splash → color: "#0C0C0C"
  static const Color _splashBackground = Color(0xFF0C0C0C);

  // Native splash logo size in dp.
  // Source image is 384 px; flutter_native_splash generates density buckets
  // (mdpi 96 px, hdpi 144 px, … xxxhdpi 384 px) → 96 logical dp on every device.
  static const double _nativeLogoSize = 96.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // Logo starts at native-splash scale (1.0) and smoothly grows to 1.15,
    // creating the "seamless grow" illusion (Instagram-style).
    _logoScaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    // "Wavvy" text fades in after a short stagger so the logo grows first.
    _textOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
      ),
    );

    // Text slides upward 16 dp as it fades in (0.0 → 1.0 maps to +16 → 0).
    _textSlideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    // One-shot forward — no repeat, no reverse.
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _splashBackground,
      body: Align(
        alignment: const Alignment(0, -0.05),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: _logoScaleAnimation.value,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: _nativeLogoSize,
                    height: _nativeLogoSize,
                  ),
                ),
                const SizedBox(height: 24),
                Transform.translate(
                  offset: Offset(0, (1 - _textSlideAnimation.value) * 16),
                  child: Opacity(
                    opacity: _textOpacityAnimation.value,
                    child: Text(
                      'Wavvy',
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.primaryContainer,
                        fontSize: 48,
                        letterSpacing: -1.0,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
