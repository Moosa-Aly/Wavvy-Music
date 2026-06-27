import 'package:flutter/material.dart';

class StatsBarChart extends StatelessWidget {
  final Map<String, double> data; // e.g., "Mon": 0.5, "Tue": 0.8
  final double height;
  final Color barColor;

  const StatsBarChart({
    Key? key,
    required this.data,
    this.height = 150,
    this.barColor = const Color(0xFF6C63FF),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return SizedBox(height: height);

    final maxValue = data.values.reduce((a, b) => a > b ? a : b);
    final normalizedMax = maxValue == 0 ? 1.0 : maxValue;

    return SizedBox(
      height: height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.entries.map((e) {
          final heightFactor = e.value / normalizedMax;
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: FractionallySizedBox(
                  heightFactor: heightFactor,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutQuart,
                    width: 24,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                e.key,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.6),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
