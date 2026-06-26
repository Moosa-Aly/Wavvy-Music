import 'package:flutter/material.dart';
import '../theme/app_typography.dart';

class GenreCard extends StatefulWidget {
  final String genreName;
  final int? trackCount;
  final List<Color> gradientColors;
  final String? thumbnailAsset;
  final VoidCallback onTap;

  const GenreCard({
    super.key,
    required this.genreName,
    this.trackCount,
    required this.gradientColors,
    this.thumbnailAsset,
    required this.onTap,
  });

  @override
  State<GenreCard> createState() => _GenreCardState();
}

class _GenreCardState extends State<GenreCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    // Default rotation is 12 degrees (approx 0.21 radians), animating to 0 when hovered/pressed
    _rotationAnimation = Tween<double>(begin: 0.21, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }



  void _onEnter() {
    setState(() => _isHovered = true);
    _controller.forward();
  }

  void _onExit() {
    setState(() => _isHovered = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: MouseRegion(
        onEnter: (_) => _onEnter(),
      onExit: (_) => _onExit(),
      child: GestureDetector(
        onLongPressStart: (_) => _onEnter(),
        onLongPressEnd: (_) => _onExit(),
        onLongPressUp: _onExit,
        onTap: widget.onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: widget.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: widget.gradientColors.first.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    )
                  ]
                : [],
          ),
          child: Stack(
            children: [
              // 20% Black overlay for depth
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.black.withValues(alpha: 0.2),
                ),
              ),

              // Content
              LayoutBuilder(
                builder: (context, constraints) {
                  // Use constraints.maxWidth to determine scale
                  final width = constraints.maxWidth;
                  final double nameSize = (width * 0.12).clamp(14.0, 22.0);
                  final double trackSize = (width * 0.08).clamp(10.0, 14.0);
                  
                  return Padding(
                    padding: EdgeInsets.all(width * 0.08), // Dynamic padding
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.genreName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleLg.copyWith(
                            color: Colors.white,
                            fontSize: nameSize,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.trackCount != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${widget.trackCount} tracks',
                            style: AppTypography.bodyMd.copyWith(
                              color: Colors.white,
                              fontSize: trackSize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ]
                      ],
                    ),
                  );
                }
              ),

              // Thumbnail Image (Decorative)
              Positioned(
                bottom: -8,
                right: -8,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double thumbnailSize = (constraints.maxWidth * 0.4).clamp(48.0, 72.0);
                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(_isHovered ? -4 : 0, _isHovered ? -4 : 0),
                          child: Transform.scale(
                            scale: _scaleAnimation.value,
                            child: Transform.rotate(
                              angle: _rotationAnimation.value,
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: thumbnailSize,
                        height: thumbnailSize,
                        decoration: BoxDecoration(
                          color: widget.thumbnailAsset == null ? Colors.black.withValues(alpha: 0.3) : null,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 8,
                              offset: const Offset(-2, 2),
                            )
                          ],
                          image: widget.thumbnailAsset != null
                              ? DecorationImage(
                                  image: AssetImage(widget.thumbnailAsset!),
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.medium,
                                )
                              : null,
                        ),
                        child: widget.thumbnailAsset == null
                            ? Icon(
                                Icons.music_note_rounded,
                                color: Colors.white54,
                                size: thumbnailSize * 0.5,
                              )
                            : null,
                      ),
                    );
                  }
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

// Modified by Antigravity - UI Polish & Bug Fixes
