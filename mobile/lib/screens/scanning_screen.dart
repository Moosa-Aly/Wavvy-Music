import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../utils/page_transitions.dart';
import '../main.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/music_service.dart';

class ScanningScreen extends StatefulWidget {
  final bool isRescan;
  final String scanType; // 'local' or 'drive'
  const ScanningScreen({super.key, this.isRescan = false, this.scanType = 'local'});

  @override
  State<ScanningScreen> createState() => _ScanningScreenState();
}

class _ScanningScreenState extends State<ScanningScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  bool _isComplete = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScan();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    final musicService = Provider.of<MusicService>(context, listen: false);
    
    int count = 0;
    if (widget.scanType == 'drive') {
      count = await musicService.scanGoogleDrive();
    } else {
      count = await musicService.scanLocalFiles();
    }

    if (!mounted) return;

    setState(() {
      _isComplete = true;
    });
    _pulseController.stop();
    _rotationController.stop();

    // Delay slightly to let the user see the result, even if 0 tracks were found

    await Future.delayed(const Duration(seconds: 2));

    if (mounted && !widget.isRescan) {
      await Provider.of<AuthService>(context, listen: false).completeOnboarding();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        CinematicPageRoute(page: const AuthGate()),
        (route) => false,
      );
    } else if (mounted && widget.isRescan) {
      Navigator.pop(context);
    }
  }

  Widget _buildRadar() {
    return SizedBox(
      width: 244,
      height: 244,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient Pulse Glow
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Container(
                width: 140 + (_pulseController.value * 104), // Scales up to 244
                height: 140 + (_pulseController.value * 104),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.02),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      blurRadius: 60,
                      spreadRadius: _pulseController.value * 20,
                    )
                  ],
                ),
              );
            },
          ),
          
          // Rotating Glass Ring
          AnimatedBuilder(
            animation: _rotationController,
            builder: (_, child) => Transform.rotate(
              angle: _rotationController.value * 2 * math.pi,
              child: child,
            ),
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.05),
                  width: 1,
                ),
                gradient: SweepGradient(
                  colors: [
                    Colors.transparent,
                    Colors.white.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
          
          // Inner Solid Core
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF100D0C),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 30,
                  offset: Offset(0, 10),
                ),
              ],
              border: Border.all(
                color: const Color.fromRGBO(255, 181, 156, 0.1),
                width: 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Inner gradient
                Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.3),
                        radius: 0.8,
                        colors: [
                          Colors.white.withValues(alpha: 0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  // Center Icon
                  Image.asset(
                    'assets/images/logo.png',
                    width: 48,
                    height: 48,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final musicService = Provider.of<MusicService>(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.surfaceContainerLowest,
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 1.2,
            colors: [
              AppColors.primaryContainer.withValues(alpha: 0.1),
              Colors.transparent,
            ],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final mqHeight = MediaQuery.of(context).size.height;
            double scaleHeight = math.min(1.0, mqHeight / 800);
            double scaleWidth = math.min(1.0, constraints.maxWidth / 390);
            double scale = math.min(scaleHeight, scaleWidth);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: mqHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.center,
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              SizedBox(height: 24 + MediaQuery.of(context).viewPadding.top),
                              // Logo row matching Onboarding
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Wavvy',
                                    style: AppTypography.displayLg.copyWith(
                                      color: AppColors.primaryContainer,
                                      fontSize: 40,
                                    ),
                                  ),
                                ],
                              ),
                              
                              const Spacer(flex: 1),

                              // The exact Radar at the exact same position as Vinyl Disc
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  double dynamicSize = math.min(244.0, constraints.maxWidth * 0.6);
                                  double radarScale = dynamicSize / 244.0;
                                  return SizedBox(
                                    height: dynamicSize,
                                    child: Center(
                                      child: Transform.scale(
                                        scale: radarScale,
                                        child: _buildRadar(),
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const Spacer(flex: 1),

                              // Rest of screen matching layout nicely
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Typography
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 500),
                                      child: Text(
                                        _isComplete 
                                          ? (musicService.scanCount == 0 
                                              ? 'No tracks found' 
                                              : '${musicService.scanCount} tracks found') 
                                          : (widget.scanType == 'drive' ? 'Syncing Drive' : 'Scanning Device'),
                                        key: ValueKey('${_isComplete}_${musicService.scanCount}'),
                                        style: AppTypography.displayLg.copyWith(
                                          color: AppColors.onSurface,
                                          fontSize: 36,
                                          letterSpacing: -1.0,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 500),
                                      child: Text(
                                        musicService.scanProgress,
                                        key: ValueKey(musicService.scanProgress),
                                        style: AppTypography.bodyLg.copyWith(
                                          color: musicService.scanProgress.contains('Error')
                                              ? Colors.amber.shade300
                                              : AppColors.secondaryFixedDim.withValues(alpha: 0.8),
                                          letterSpacing: 0.5,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),

                                    const SizedBox(height: 40),

                                    // Progress Indicator if not complete
                                    if (!_isComplete)
                                      SizedBox(
                                        width: 150,
                                        child: LinearProgressIndicator(
                                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                                          borderRadius: BorderRadius.circular(999),
                                          minHeight: 6,
                                        ),
                                      ),
                                      
                                    const SizedBox(height: 24),
                                  ],
                                ),
                              ),
                              
                              const Spacer(flex: 2),
                              SizedBox(height: MediaQuery.of(context).viewPadding.bottom),
                            ],
                          ),
                          if (_isComplete && widget.isRescan)
                            Positioned(
                              top: 16 + MediaQuery.of(context).viewPadding.top,
                              right: 16,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
  }
}
