import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Faint abstract curves and soft washes behind the front page,
/// matching the pale-blue arcs in the reference mockup.
class BackgroundCurvesPainter extends CustomPainter {
  const BackgroundCurvesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFFC9DDEF).withValues(alpha: 0.55);

    // Soft pale washes with feathered (radial gradient) edges, so no hard
    // ellipse outline shows: top-right, mid-left, and bottom-right.
    void drawWash(Offset center, double radiusX, double radiusY) {
      final rect = Rect.fromCenter(
        center: center,
        width: radiusX * 2,
        height: radiusY * 2,
      );
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFEAF2FB).withValues(alpha: 0.6),
            const Color(0xFFEAF2FB).withValues(alpha: 0),
          ],
        ).createShader(rect);
      canvas.drawOval(rect, paint);
    }

    drawWash(Offset(w * 0.88, h * 0.02), w * 0.55, h * 0.20);
    drawWash(Offset(-w * 0.10, h * 0.25), w * 0.5, h * 0.12);
    drawWash(Offset(w * 0.88, h * 0.80), w * 0.55, h * 0.20);

    // Concentric arcs sweeping down from the top-right corner, staying
    // in the top-right area above/behind the logo card.
    final arcCenter = Offset(w * 0.72, -h * 0.12);
    for (var i = 0; i < 3; i++) {
      final radius = w * (0.34 + i * 0.12);
      final rect = Rect.fromCircle(center: arcCenter, radius: radius);
      final path = Path()..addArc(rect, 0.12 * pi, 0.50 * pi);
      canvas.drawPath(path, strokePaint);
    }

    // Gentle wave band on the left, about a quarter down.
    for (var i = 0; i < 2; i++) {
      final dy = i * 15.0;
      final path = Path()
        ..moveTo(-12, h * 0.235 + dy)
        ..cubicTo(
          w * 0.16,
          h * 0.19 + dy,
          w * 0.26,
          h * 0.285 + dy,
          w * 0.44,
          h * 0.245 + dy,
        );
      canvas.drawPath(path, strokePaint);
    }

    // Sweeping curves across the lower third, staying gentle and horizontal
    // like the mockup (no diagonal crossings).
    final lowerPaths = <Path>[
      Path()
        ..moveTo(-12, h * 0.70)
        ..cubicTo(w * 0.28, h * 0.83, w * 0.56, h * 0.68, w + 12, h * 0.80),
      Path()
        ..moveTo(-12, h * 0.77)
        ..cubicTo(w * 0.34, h * 0.90, w * 0.58, h * 0.74, w + 12, h * 0.87),
    ];
    for (final path in lowerPaths) {
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
