import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class LuxuryLoader extends StatefulWidget {
  final double size;
  const LuxuryLoader({super.key, this.size = 36.0});

  @override
  State<LuxuryLoader> createState() => _LuxuryLoaderState();
}

class _LuxuryLoaderState extends State<LuxuryLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ambient Glow
          Container(
            width: widget.size - 4,
            height: widget.size - 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          // Spinning Gradient Ring
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.rotate(
                angle: _controller.value * 2 * math.pi,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return SweepGradient(
                      colors: [
                        AppColors.primaryContainer.withValues(alpha: 0.1),
                        AppColors.primaryContainer,
                      ],
                      stops: const [0.0, 1.0],
                    ).createShader(rect);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white, // Color is overridden by ShaderMask
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // Pulsing central dot
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
            onEnd: () {},
            builder: (context, value, child) {
              return Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
