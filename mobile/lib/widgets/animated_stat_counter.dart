import 'package:flutter/material.dart';

class AnimatedStatCounter extends ImplicitlyAnimatedWidget {
  final int value;
  final TextStyle? style;
  final String suffix;

  const AnimatedStatCounter({
    Key? key,
    required this.value,
    this.style,
    this.suffix = '',
    Duration duration = const Duration(milliseconds: 1500),
    Curve curve = Curves.easeOutCubic,
  }) : super(key: key, duration: duration, curve: curve);

  @override
  ImplicitlyAnimatedWidgetState<AnimatedStatCounter> createState() => _AnimatedStatCounterState();
}

class _AnimatedStatCounterState extends AnimatedWidgetBaseState<AnimatedStatCounter> {
  IntTween? _valueTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _valueTween = visitor(
      _valueTween,
      widget.value,
      (dynamic value) => IntTween(begin: value as int),
    ) as IntTween?;
  }

  @override
  Widget build(BuildContext context) {
    final int value = _valueTween?.evaluate(animation) ?? 0;
    return Text(
      '$value${widget.suffix}',
      style: widget.style,
    );
  }
}
