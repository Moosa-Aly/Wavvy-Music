import 'package:flutter/material.dart';
import '../models/wrapped_data.dart';
import '../widgets/animated_stat_counter.dart';
import '../widgets/stats_bar_chart.dart';
import '../widgets/stats_donut_chart.dart';
import '../widgets/stats_radial_chart.dart';
import '../widgets/streak_flame_widget.dart';

class WrappedScreen extends StatefulWidget {
  final RecapData data;

  const WrappedScreen({Key? key, required this.data}) : super(key: key);

  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    } else {
      Navigator.pop(context);
    }
  }

  Widget _buildTopSongsPage() {
    return Container(
      color: const Color(0xFF1E1E2C),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Your Top Songs', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 40),
          if (widget.data.topSongs.isEmpty)
            const Text('Not enough data', style: TextStyle(color: Colors.white70))
          else
            ...widget.data.topSongs.asMap().entries.map((e) {
              final idx = e.key;
              final song = e.value;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                child: Row(
                  children: [
                    Text('#${idx + 1}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF6C63FF))),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title, style: const TextStyle(fontSize: 18, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(song.artist, style: const TextStyle(fontSize: 14, color: Colors.white70)),
                        ],
                      ),
                    ),
                    AnimatedStatCounter(
                      value: song.playCount,
                      suffix: ' plays',
                      style: const TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildOverviewPage() {
    return Container(
      color: const Color(0xFF2D2A4A),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(widget.data.period == RecapPeriod.weekly ? 'Weekly Recap' : 'Monthly Recap', 
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 60),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  const Text('Minutes', style: TextStyle(fontSize: 16, color: Colors.white70)),
                  AnimatedStatCounter(
                    value: widget.data.totalListeningMs ~/ 60000,
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF00E5FF)),
                  ),
                ],
              ),
              Column(
                children: [
                  const Text('Songs', style: TextStyle(fontSize: 16, color: Colors.white70)),
                  AnimatedStatCounter(
                    value: widget.data.totalSongsPlayed,
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFFFF4081)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 60),
          StreakFlameWidget(streak: widget.data.currentStreak, size: 60),
          const SizedBox(height: 40),
          const Text('Listening Goal', style: TextStyle(fontSize: 16, color: Colors.white70)),
          const SizedBox(height: 20),
          StatsRadialChart(
            progress: (widget.data.totalListeningMs ~/ 60000) / 600, // example 10 hour goal
            size: 150,
            progressColor: const Color(0xFF00E5FF),
            centerWidget: const Icon(Icons.headphones, color: Colors.white, size: 40),
          ),
        ],
      ),
    );
  }

  Widget _buildGenresPage() {
    return Container(
      color: const Color(0xFF1A1A24),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Your Vibe', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 40),
          if (widget.data.topGenres.isEmpty)
             const Text('Not enough data', style: TextStyle(color: Colors.white70))
          else ...[
            StatsDonutChart(
              segments: widget.data.topGenres.map((g) {
                final colors = [const Color(0xFF6C63FF), const Color(0xFFFF4081), const Color(0xFF00E5FF), Colors.orange, Colors.green];
                final idx = widget.data.topGenres.indexOf(g) % colors.length;
                return DonutSegment(label: g.name, value: g.percentage.toDouble(), color: colors[idx]);
              }).toList(),
            ),
            const SizedBox(height: 40),
            ...widget.data.topGenres.map((g) {
              final colors = [const Color(0xFF6C63FF), const Color(0xFFFF4081), const Color(0xFF00E5FF), Colors.orange, Colors.green];
              final idx = widget.data.topGenres.indexOf(g) % colors.length;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  children: [
                    Container(width: 16, height: 16, color: colors[idx]),
                    const SizedBox(width: 12),
                    Expanded(child: Text(g.name, style: const TextStyle(fontSize: 18, color: Colors.white))),
                    AnimatedStatCounter(
                      value: g.percentage,
                      suffix: '%',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
              );
            }).toList(),
          ]
        ],
      ),
    );
  }

  Widget _buildActivityPage() {
    final Map<String, double> chartData = {};
    widget.data.dailyDistribution.forEach((key, value) {
      chartData[key] = value.toDouble();
    });

    return Container(
      color: const Color(0xFF26263A),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Daily Activity', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 40),
          StatsBarChart(
            data: chartData,
            height: 200,
            barColor: const Color(0xFFFF4081),
          ),
          const SizedBox(height: 60),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('Close Recap', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx > width / 2) {
            _nextPage();
          } else {
            if (_currentPage > 0) {
              _pageController.previousPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
            }
          }
        },
        child: Stack(
          children: [
            PageView(
              controller: _pageController,
              onPageChanged: (idx) => setState(() => _currentPage = idx),
              children: [
                _buildOverviewPage(),
                _buildTopSongsPage(),
                _buildGenresPage(),
                _buildActivityPage(),
              ],
            ),
            Positioned(
              top: MediaQuery.of(context).viewPadding.top + 16,
              left: 20,
              right: 20,
              child: Row(
                children: List.generate(4, (index) {
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 4,
                      decoration: BoxDecoration(
                        color: _currentPage >= index ? Colors.white : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
