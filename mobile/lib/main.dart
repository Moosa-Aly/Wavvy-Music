import 'utils/logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'theme/app_typography.dart';
import 'services/auth_service.dart';
import 'services/music_service.dart';
import 'services/settings_service.dart';
import 'services/room_service.dart';
import 'services/friends_service.dart';
import 'screens/login_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/main_shell.dart';
import 'services/audio_player_service.dart';
import 'services/profile_service.dart';
import 'services/listening_stats_service.dart';
import 'services/gamification_service.dart';
import 'services/sleep_timer_service.dart';
import 'services/chameleon_theme_service.dart';
import 'utils/system_ui_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");

  // Initialize Firebase (blocking — required for auth)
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

  // Initialize Supabase with short timeout (needed for social features)
  // Supabase init is fire-and-forget so it doesn't block the splash screen
  Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    publishableKey: dotenv.env['SUPABASE_ANON_KEY']!,
  ).timeout(const Duration(milliseconds: 1500)).catchError((e) {
    appLogger.w('Supabase init failed or timed out (social features may be unavailable): $e');
  });


  // Activate Firebase App Check in background (non-blocking to avoid 2-10s startup delay)
  if (!kIsWeb) {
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
          update: (context, auth, previous) => previous ?? MusicService(auth),
        ),
        ChangeNotifierProvider(create: (_) => SettingsService()),
        ChangeNotifierProxyProvider<MusicService, RoomService>(
          create: (context) => RoomService(Provider.of<MusicService>(context, listen: false)),
          update: (context, musicService, previous) => previous ?? RoomService(musicService),
        ),
        ChangeNotifierProxyProvider<AuthService, ListeningStatsService>(
          create: (context) => ListeningStatsService(Provider.of<AuthService>(context, listen: false)),
          update: (context, auth, previous) => previous ?? ListeningStatsService(auth),
        ),
        ChangeNotifierProxyProvider<ListeningStatsService, GamificationService>(
          create: (context) => GamificationService(Provider.of<ListeningStatsService>(context, listen: false)),
          update: (context, stats, previous) => previous ?? GamificationService(stats),
        ),
        ChangeNotifierProvider(create: (_) => FriendsService()),
        ChangeNotifierProxyProvider3<SettingsService, RoomService, AuthService, AudioPlayerService>(
          create: (context) => AudioPlayerService(),
          update: (context, settings, room, auth, player) {
            final p = player ?? AudioPlayerService();
            if (settings.isInitialized) {
              p.setVolume(settings.defaultVolume / 100.0);
              p.setAudioQuality(settings.audioQuality);
            }
            p.attachRoomService(room);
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
        if (!authService.hasSkippedAuth && authService.firebaseUser != null && authService.needsProfileSetup) {
          return const ProfileSetupScreen(key: ValueKey('profile_setup'));
        }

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
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Opacity(
                opacity: _opacityAnimation.value,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      width: 80,
                      height: 80,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Wavvy',
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.primaryContainer,
                        fontSize: 48,
                        letterSpacing: -1.0,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
