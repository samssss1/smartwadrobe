import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Logo vektor custom "Smart Wardrobe":
/// Lemari pakaian modern 2 pintu dengan gantungan pakaian (hanger)
/// dan pancaran gelombang sensor pintar IoT bergradasi Cyan -> Emerald.
class SmartWardrobeLogo extends StatelessWidget {
  final double size;
  final bool showGlow;

  const SmartWardrobeLogo({
    super.key,
    this.size = 68,
    this.showGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF22D3EE),
            Color(0xFF0EA5E9),
            Color(0xFF10B981),
          ],
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.32),
                  blurRadius: size * 0.36,
                  offset: Offset(0, size * 0.12),
                ),
              ]
            : null,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kilau kaca halus di bagian atas emblem
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.32),
                  width: 1.2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.24),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: CustomPaint(
              size: Size(size * 0.62, size * 0.62),
              painter: _WardrobeGlyphPainter(),
            ),
          ),
          // Lencana sinyal IoT pintar di sudut kanan atas
          Positioned(
            right: -size * 0.05,
            top: -size * 0.05,
            child: Container(
              width: size * 0.32,
              height: size * 0.32,
              decoration: BoxDecoration(
                color: const Color(0xFF0B0F1A),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF34D399),
                  width: 1.6,
                ),
              ),
              child: Icon(
                Icons.sensors_rounded,
                size: size * 0.19,
                color: const Color(0xFF34D399),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WardrobeGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const ink = Color(0xFF0B0F1A);

    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.068)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 1. Bingkai lemari 2 pintu berujung membulat
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.06, w * 0.80, h * 0.82),
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(bodyRect, stroke);

    // Kaki lemari minimalis
    canvas.drawLine(
      Offset(w * 0.22, h * 0.88),
      Offset(w * 0.18, h * 0.96),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.78, h * 0.88),
      Offset(w * 0.82, h * 0.96),
      stroke,
    );

    // 2. Rel atas & gantungan pakaian (hanger) di bagian atas interior
    final railY = h * 0.23;
    canvas.drawLine(Offset(w * 0.18, railY), Offset(w * 0.82, railY), stroke);

    final hangerPath = Path()
      ..moveTo(w * 0.50, railY)
      ..lineTo(w * 0.50, h * 0.30)
      ..lineTo(w * 0.30, h * 0.42)
      ..lineTo(w * 0.70, h * 0.42)
      ..close();
    canvas.drawPath(hangerPath, stroke);

    // 3. Garis belahan pintu bagian bawah & gagang kembar
    canvas.drawLine(
      Offset(w * 0.50, h * 0.46),
      Offset(w * 0.50, h * 0.86),
      stroke,
    );

    final handlePaint = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.068)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.41, h * 0.57),
      Offset(w * 0.41, h * 0.67),
      handlePaint,
    );
    canvas.drawLine(
      Offset(w * 0.59, h * 0.57),
      Offset(w * 0.59, h * 0.67),
      handlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
