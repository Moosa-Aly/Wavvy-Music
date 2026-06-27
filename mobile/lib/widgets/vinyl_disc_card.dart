import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class VinylDiscCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String labelText;
  final bool isActive;
  final bool isPlaying;
  final Color? accentOverride;
  final Uint8List? coverBytes;

  const VinylDiscCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.labelText,
    this.isActive = false,
    this.isPlaying = false,
    this.accentOverride,
    this.coverBytes,
  });

  @override
  State<VinylDiscCard> createState() => _VinylDiscCardState();
}

class _VinylDiscCardState extends State<VinylDiscCard> with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (widget.isPlaying) {
      _rotationController.repeat();
    }
  }

  @override
  void didUpdateWidget(VinylDiscCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !oldWidget.isPlaying) {
      _rotationController.repeat();
    } else if (!widget.isPlaying && oldWidget.isPlaying) {
      _rotationController.stop();
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  String get _safeLabelText {
    String t = widget.labelText.toUpperCase();
    if (t.length > 35) {
      return '${t.substring(0, 32)}...';
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isActive ? AppColors.primaryContainer.withValues(alpha: 0.3) : Colors.white.withValues(alpha: 0.05),
          width: 1,
        ),
        boxShadow: widget.isActive ? [
          BoxShadow(
            color: AppColors.primaryContainer.withValues(alpha: 0.1),
            blurRadius: 16,
            spreadRadius: 2,
          )
        ] : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The Vinyl Disc Stack
          SizedBox(
            width: 120,
            height: 120,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // The Disc
                RepaintBoundary(
                  child: RotationTransition(
                    turns: _rotationController,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const SweepGradient(
                        colors: [
                          Color(0xFF1A1A1A),
                          Color(0xFF2A2A2A),
                          Color(0xFF1A1A1A),
                          Color(0xFF333333),
                          Color(0xFF1A1A1A),
                          Color(0xFF222222),
                          Color(0xFF1A1A1A),
                        ],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 10,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Grooves
                        for (double s = 1.0; s <= 3.0; s++)
                          Container(
                            width: 120 - (s * 16),
                            height: 120 - (s * 16),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.05),
                                width: 0.5,
                              ),
                            ),
                          ),
                        // Text on Black Vinyl (Centered between label and outer edge)
                        CustomPaint(
                          size: const Size(120, 120),
                          painter: CurvedTextPainter(
                            text: _safeLabelText,
                            textStyle: AppTypography.labelSm.copyWith(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontWeight: FontWeight.w600,
                              fontSize: 8,
                              letterSpacing: 2,
                            ),
                            radius: 40,
                          ),
                        ),
                        // Center Label
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.accentOverride ?? AppColors.primaryContainer,
                            boxShadow: [
                              BoxShadow(
                                color: (widget.accentOverride ?? AppColors.primaryContainer).withValues(alpha: 0.6),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: Stack(
                              fit: StackFit.expand,
                              alignment: Alignment.center,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 500),
                                  switchInCurve: Curves.easeOut,
                                  switchOutCurve: Curves.easeIn,
                                  child: widget.coverBytes != null
                                      ? Image.memory(
                                          widget.coverBytes!,
                                          key: const ValueKey('cover'),
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          key: const ValueKey('gradient'),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              center: const Alignment(-0.3, -0.3),
                                              radius: 0.8,
                                              colors: [
                                                widget.accentOverride != null
                                                    ? widget.accentOverride!.withValues(alpha: 0.7)
                                                    : AppColors.primary,
                                                widget.accentOverride ?? AppColors.primaryContainer,
                                              ],
                                            ),
                                          ),
                                        ),
                                ),
                                // Center hole
                                Center(
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )),
                // Play Button
                Positioned(
                  bottom: -4,
                  right: -4,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (widget.accentOverride ?? AppColors.primaryContainer).withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: widget.accentOverride ?? AppColors.primaryContainer,
                      child: Icon(
                        (widget.isActive && widget.isPlaying) ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Title
          Text(
            widget.title,
            style: AppTypography.titleMd.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          // Subtitle
          Text(
            widget.subtitle.toUpperCase(),
            style: AppTypography.labelSm.copyWith(
              color: AppColors.onSurfaceVariant,
              letterSpacing: 1.5,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class CurvedTextPainter extends CustomPainter {
  final String text;
  final TextStyle textStyle;
  final double radius;

  CurvedTextPainter({
    required this.text,
    required this.textStyle,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    
    final characters = text.split('');
    final List<TextPainter> painters = [];
    double totalWidth = 0;
    
    for (var char in characters) {
      final tp = TextPainter(
        text: TextSpan(text: char, style: textStyle),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      painters.add(tp);
      totalWidth += tp.width;
    }
    
    double totalAngle = totalWidth / radius;
    double currentAngle = -math.pi / 2 - totalAngle / 2;
    
    for (int i = 0; i < painters.length; i++) {
      final tp = painters[i];
      final charAngle = tp.width / radius;
      
      canvas.save();
      final x = radius * math.cos(currentAngle + charAngle / 2);
      final y = radius * math.sin(currentAngle + charAngle / 2);
      canvas.translate(x, y);
      canvas.rotate(currentAngle + charAngle / 2 + math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
      
      currentAngle += charAngle;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
