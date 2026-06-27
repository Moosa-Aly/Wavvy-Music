import 'package:flutter/material.dart';
import 'dart:math';

class DonutSegment {
  final String label;
  final double value;
  final Color color;

  DonutSegment({required this.label, required this.value, required this.color});
}

class StatsDonutChart extends StatefulWidget {
  final List<DonutSegment> segments;
  final double size;

  const StatsDonutChart({
    Key? key,
    required this.segments,
    this.size = 200,
  }) : super(key: key);

  @override
  State<StatsDonutChart> createState() => _StatsDonutChartState();
}

class _StatsDonutChartState extends State<StatsDonutChart> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _DonutPainter(widget.segments, _animation.value),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  final double progress;

  _DonutPainter(this.segments, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    double total = segments.fold(0, (sum, item) => sum + item.value);
    if (total == 0) return;

    double startAngle = -pi / 2;

    for (var segment in segments) {
      final sweepAngle = (segment.value / total) * 2 * pi * progress;
      paint.color = segment.color;
      
      canvas.drawArc(
        rect.deflate(paint.strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.segments != segments;
  }
}
