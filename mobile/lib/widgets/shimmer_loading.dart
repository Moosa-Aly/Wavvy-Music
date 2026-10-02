import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class ShimmerTheme extends StatelessWidget {
  final Widget child;

  const ShimmerTheme({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFF1A1A1A),
      highlightColor: const Color(0xFF2A2A2A),
      child: child,
    );
  }
}

class ShimmerSongCard extends StatelessWidget {
  const ShimmerSongCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ShimmerTheme(
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 150,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 100,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShimmerLyricsBlock extends StatelessWidget {
  const ShimmerLyricsBlock({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerTheme(
      child: Column(
        children: List.generate(5, (index) {
          final width = index % 2 == 0 ? 250.0 : 180.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Container(
              width: width,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class ShimmerListBuilder extends StatelessWidget {
  final int itemCount;
  final Widget child;
  final bool isSliver;

  const ShimmerListBuilder({
    super.key,
    this.itemCount = 5,
    required this.child,
    this.isSliver = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isSliver) {
      return SliverList.builder(
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return child;
        },
      );
    }
    
    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return child;
      },
    );
  }
}
