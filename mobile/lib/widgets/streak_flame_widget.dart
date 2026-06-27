import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

class StreakFlameWidget extends StatefulWidget {
  final int streak;
  final double size;

  const StreakFlameWidget({
    Key? key,
    required this.streak,
    this.size = 40,
  }) : super(key: key);

  @override
  State<StreakFlameWidget> createState() => _StreakFlameWidgetState();
}

class _StreakFlameWidgetState extends State<StreakFlameWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.1).animate(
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
    if (widget.streak == 0) {
      return Icon(CupertinoIcons.flame, color: Colors.grey.withOpacity(0.5), size: widget.size);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Icon(
                CupertinoIcons.flame_fill,
                color: Colors.orangeAccent,
                size: widget.size,
                shadows: [
                  Shadow(color: Colors.orange.withOpacity(0.5), blurRadius: 10 * _scaleAnimation.value),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          '${widget.streak} Days',
          style: const TextStyle(
            color: Colors.orangeAccent,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Animation<double> get _animation => _controller;
}
