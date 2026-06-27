import 'dart:math' as math;
import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_colors.dart';

class DesktopVinylDisc extends StatelessWidget {
  final String? imageUrl;
  final Uint8List? imageBytes;
  final String? songTitle;
  final bool isPlaying;
  final double angle;

  const DesktopVinylDisc({
    super.key,
    this.imageUrl,
    this.imageBytes,
    this.songTitle,
    this.isPlaying = false,
    this.angle = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    const double shellSize = 280.0;
    const double recordSize = 270.0;
    const double labelSize = 160.0;

    return SizedBox(
      width: shellSize,
      height: shellSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. vinyl-cover-shell
          Container(
            width: shellSize,
            height: shellSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF100d0c),
                  Color(0xFF21120d),
                  AppColors.surfaceContainerLowest,
                ],
                stops: [0.0, 0.54, 1.0],
              ),
              border: Border.all(
                color: const Color.fromRGBO(255, 181, 156, 0.07),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(255, 95, 31, 0.26),
                  blurRadius: 72,
                  spreadRadius: -20,
                  offset: Offset(0, 28),
                ),
                BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.58),
                  blurRadius: 42,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const RadialGradient(
                        center: Alignment(-0.06, -0.12),
                        radius: 0.42,
                        colors: [Color.fromRGBO(255, 95, 31, 0.2), Colors.transparent],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const RadialGradient(
                        center: Alignment.center,
                        radius: 0.62,
                        colors: [Color.fromRGBO(255, 181, 156, 0.08), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. playlist-vinyl-cover
          RepaintBoundary(
            child: Transform.rotate(
              angle: angle,
              child: Container(
              width: recordSize,
              height: recordSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
              color: const Color(0xFF070707),
              border: Border.all(
                color: const Color.fromRGBO(255, 181, 156, 0.22),
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color.fromRGBO(0, 0, 0, 0.54),
                  blurRadius: 40,
                  offset: Offset(0, 18),
                ),
                const BoxShadow(
                  color: Color.fromRGBO(255, 95, 31, 0.18),
                  blurRadius: 44,
                ),
              ],
              gradient: const SweepGradient(
                startAngle: 18 * math.pi / 180,
                endAngle: 2 * math.pi + (18 * math.pi / 180),
                colors: [
                  Color(0xFF050505),
                  Color(0xFF191817),
                  Color(0xFF060606),
                  Color(0xFF262321),
                  Color(0xFF070707),
                  Color(0xFF11100f),
                  Color(0xFF040404),
                  Color(0xFF050505),
                ],
                stops: [0.0, 0.18, 0.34, 0.47, 0.62, 0.77, 1.0, 1.0],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (double r = 40; r < recordSize / 2 - 10; r += 15)
                  Container(
                    width: r * 2,
                    height: r * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.04),
                        width: 1,
                      ),
                    ),
                  ),

                if (songTitle != null && songTitle!.isNotEmpty)
                  SizedBox(
                    width: recordSize,
                    height: recordSize,
                    child: CustomPaint(
                      painter: CurvedTextPainter(
                        text: songTitle!.toUpperCase(),
                        textStyle: const TextStyle(
                          color: Color.fromRGBO(255, 255, 255, 0.4),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.0,
                        ),
                        radius: 80.0, // Center of the black area
                      ),
                    ),
                  ),

                Container(
                  width: labelSize + 40,
                  height: labelSize + 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color.fromRGBO(255, 181, 156, 0.12),
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.6),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                ),

                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        startAngle: 20 * math.pi / 180,
                        endAngle: 2 * math.pi + (20 * math.pi / 180),
                        colors: const [
                          Colors.transparent,
                          Color.fromRGBO(255, 255, 255, 0.09),
                          Colors.transparent,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.15, 0.25, 1.0],
                      ),
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: Alignment(-0.3, -0.4),
                        radius: 0.2,
                        colors: [Color.fromRGBO(255, 255, 255, 0.08), Colors.transparent],
                      ),
                    ),
                  ),
                ),

                // 3. vinyl-label
                Container(
                  width: labelSize,
                  height: labelSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: imageUrl != null ? AppColors.surfaceContainer : AppColors.primaryContainer,
                    boxShadow: const [
                      BoxShadow(color: Color.fromRGBO(5, 5, 5, 0.62), spreadRadius: 6),
                      BoxShadow(color: Color.fromRGBO(255, 181, 156, 0.08), spreadRadius: 7),
                    ],
                  ),
                  child: ClipOval(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageBytes != null)
                          Image.memory(imageBytes!, fit: BoxFit.cover)
                        else if (imageUrl != null)
                          imageUrl!.startsWith('assets/')
                              ? Image.asset(imageUrl!, fit: BoxFit.cover)
                              : (imageUrl!.startsWith('http://') || imageUrl!.startsWith('https://')
                                  ? CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover)
                                  : kIsWeb
                                      ? CachedNetworkImage(imageUrl: imageUrl!, fit: BoxFit.cover)
                                      : Image.file(File(imageUrl!), fit: BoxFit.cover))
                        else
                          const Icon(
                            Icons.queue_music,
                            size: 34,
                            color: AppColors.onPrimaryContainer,
                          ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment(-0.36, -0.52),
                              radius: 0.24,
                              colors: [Color.fromRGBO(255, 255, 255, 0.22), Colors.transparent],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ))),

          // 4. vinyl-reader
          Positioned(
            right: 8,
            top: 14,
            child: Transform.rotate(
              angle: (isPlaying ? 3.0 : -4.0) * math.pi / 180,
              alignment: const Alignment(0.68, -0.69),
              child: SizedBox(
                width: 112,
                height: 130,
                child: Stack(
                  children: [
                    Positioned(
                      right: 14,
                      top: 24,
                      child: Transform.rotate(
                        angle: 126 * math.pi / 180,
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: 104,
                          height: 7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [
                                Color.fromRGBO(255, 255, 255, 0.78),
                                Color.fromRGBO(170, 137, 127, 0.95),
                                Color.fromRGBO(44, 35, 31, 0.92),
                              ],
                              stops: [0.0, 0.42, 1.0],
                            ),
                            border: const Border(top: BorderSide(color: Color.fromRGBO(255, 255, 255, 0.45), width: 1)),
                          ),
                        ),
                      ),
                    ),
                    
                    Positioned(
                      right: 1,
                      top: 3,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color.fromRGBO(255, 181, 156, 0.22)),
                          boxShadow: const [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.18), blurRadius: 6, blurStyle: BlurStyle.inner)],
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF3b302d), Color(0xFF15110f)],
                          ),
                        ),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: Alignment(-0.3, -0.4),
                              radius: 0.32,
                              colors: [Color.fromRGBO(255, 255, 255, 0.32), Colors.transparent],
                            ),
                          ),
                        ),
                      ),
                    ),

                    Positioned(
                      left: 22,
                      bottom: 12,
                      child: Transform.rotate(
                        angle: -22 * math.pi / 180,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 26,
                              height: 16,
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(5),
                                  topRight: Radius.circular(5),
                                  bottomLeft: Radius.circular(9),
                                  bottomRight: Radius.circular(9),
                                ),
                                border: Border.all(color: const Color.fromRGBO(255, 181, 156, 0.2)),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF2c2421), Color(0xFF0b0908)],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 11,
                              bottom: -8,
                              child: Container(
                                width: 3,
                                height: 10,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: AppColors.primary,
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
            ),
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
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    
    double angleSpan = 0.0;
    List<double> charAngles = [];
    for (int i = 0; i < text.length; i++) {
      textPainter.text = TextSpan(text: text[i], style: textStyle);
      textPainter.layout();
      double angle = (textPainter.width + 2) / radius; // character width + spacing
      charAngles.add(angle);
      angleSpan += angle;
    }

    // Start angle so it centers at the top
    canvas.rotate(-angleSpan / 2 + (charAngles.isNotEmpty ? charAngles[0] / 2 : 0));
    
    for (int i = 0; i < text.length; i++) {
      textPainter.text = TextSpan(text: text[i], style: textStyle);
      textPainter.layout();
      
      canvas.save();
      canvas.translate(0, -radius);
      textPainter.paint(canvas, Offset(-textPainter.width / 2, -textPainter.height / 2));
      canvas.restore();
      
      canvas.rotate(charAngles[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
