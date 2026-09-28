import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/sleep_timer_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'glass_bottom_sheet.dart';

class SleepTimerSheet extends StatefulWidget {
  const SleepTimerSheet({super.key});

  @override
  State<SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends State<SleepTimerSheet> {
  static const List<int> _presets = [15, 30, 45, 60, 90];

  void _startTimer(BuildContext context, Duration duration) {
    context.read<SleepTimerService>().startTimer(duration);
    Navigator.pop(context);
  }

  void _showCustomPicker(BuildContext context) {
    Duration selectedDuration = const Duration(minutes: 30);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
          ),
        ),
        padding: EdgeInsets.only(
          top: 24,
          left: 24,
          right: 24,
          bottom: MediaQuery.of(context).viewPadding.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Custom Timer', style: AppTypography.titleLg.copyWith(color: Colors.white)),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  textTheme: CupertinoTextThemeData(
                    pickerTextStyle: TextStyle(color: Colors.white, fontSize: 22),
                  ),
                ),
                child: CupertinoTimerPicker(
                  mode: CupertinoTimerPickerMode.hm,
                  initialTimerDuration: selectedDuration,
                  onTimerDurationChanged: (Duration newDuration) {
                    selectedDuration = newDuration;
                  },
                ),
              ),
            ),
            const SizedBox(height: 32),
            GlassButton(
              title: 'Start Timer',
              icon: Icons.play_arrow_rounded,
              onPressed: () {
                Navigator.pop(context); // Close picker
                _startTimer(context, selectedDuration); // Will also pop the parent sheet
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SleepTimerService>(
      builder: (context, timerService, child) {
        if (timerService.isActive) {
          return _buildActiveState(context, timerService);
        }
        return _buildInactiveState(context);
      },
    );
  }

  Widget _buildInactiveState(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF1E1E1E).withValues(alpha: 0.4),
                const Color(0xFF131313).withValues(alpha: 0.4),
              ],
            ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      padding: const EdgeInsets.only(
        bottom: 32,
        top: 12,
        left: 24,
        right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grabber
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 24),

          // Icon and Title
          Icon(Icons.bedtime_rounded, color: AppColors.primaryContainer, size: 48),
          const SizedBox(height: 12),
          Text(
            'Sleep Timer',
            style: AppTypography.headlineLgMobile.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Music fades out gently before stopping',
            style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 32),

          // Presets Grid
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: _presets.map((mins) => _buildPresetTile(context, mins)).toList(),
          ),
          const SizedBox(height: 24),

          // Custom button
          InkWell(
            onTap: () => _showCustomPicker(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: Center(
                child: Text(
                  'Custom Time...',
                  style: AppTypography.titleMd.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    ),
      ),
    ),
  );
  }

  Widget _buildPresetTile(BuildContext context, int minutes) {
    return InkWell(
      onTap: () => _startTimer(context, Duration(minutes: minutes)),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: (MediaQuery.of(context).size.width - 48 - 36) / 3, // 3 columns
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryContainer.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              '$minutes',
              style: AppTypography.headlineLgMobile.copyWith(color: AppColors.primaryContainer, fontWeight: FontWeight.bold),
            ),
            Text(
              'min',
              style: AppTypography.bodyMd.copyWith(color: AppColors.primaryContainer.withValues(alpha: 0.7)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveState(BuildContext context, SleepTimerService timer) {
    final isFading = timer.isFadingOut;
    
    return RepaintBoundary(
      child: ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF1E1E1E).withValues(alpha: 0.4),
                const Color(0xFF131313).withValues(alpha: 0.4),
              ],
            ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
         border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
        ),
      ),
      padding: const EdgeInsets.only(
        bottom: 32,
        top: 12,
        left: 24,
        right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Grabber
          Container(
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 48),

          // Animated Ring
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: timer.progress, end: timer.progress),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, value, _) {
                    return CustomPaint(
                      painter: _CountdownRingPainter(
                        progress: value,
                        isFadingOut: isFading,
                      ),
                    );
                  },
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bedtime_rounded, color: isFading ? Colors.deepPurpleAccent : AppColors.primaryContainer, size: 32),
                  const SizedBox(height: 8),
                  Text(
                    timer.remainingFormatted,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 48,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),

          Text(
            isFading ? 'Fading out volume...' : 'Sleep timer active',
            style: AppTypography.titleLg.copyWith(
              color: isFading ? Colors.deepPurpleAccent : AppColors.primaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 48),

          // Actions
          Row(
            children: [
              Expanded(
                child: GlassButton(
                  title: '+5 min',
                  icon: Icons.add_circle_outline,
                  onPressed: () {
                    timer.addTime(const Duration(minutes: 5));
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GlassButton(
                  title: 'Cancel',
                  icon: Icons.close,
                  isDestructive: true,
                  onPressed: () {
                    timer.cancelTimer();
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    ),
      ),
    ),
  );
  }
}

class _CountdownRingPainter extends CustomPainter {
  final double progress;
  final bool isFadingOut;

  _CountdownRingPainter({required this.progress, required this.isFadingOut});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 12.0;

    // Background track
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Active progress arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final startAngle = -3.14159 / 2;
    final sweepAngle = 2 * 3.14159 * (1.0 - progress);

    final activePaint = Paint()
      ..shader = SweepGradient(
        colors: isFadingOut
            ? [Colors.deepPurpleAccent, Colors.blueAccent, Colors.deepPurpleAccent]
            : [AppColors.primaryContainer, Colors.redAccent, AppColors.primaryContainer],
        stops: const [0.0, 0.5, 1.0],
        transform: GradientRotation(startAngle),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Add glow
    final glowPaint = Paint()
      ..color = (isFadingOut ? Colors.deepPurpleAccent : AppColors.primaryContainer).withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * 2
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);

    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);
    canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isFadingOut != isFadingOut;
  }
}
