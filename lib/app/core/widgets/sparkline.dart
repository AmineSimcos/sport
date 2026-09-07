import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Mini-courbe sans axes, dessinee a la main pour rester legere dans les
/// tuiles d'indicateurs.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.strokeWidth = 2,
    this.filled = true,
  });

  final List<double> values;
  final Color color;
  final double strokeWidth;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(values, color, strokeWidth, filled),
      size: Size.infinite,
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.values, this.color, this.strokeWidth, this.filled);

  final List<double> values;
  final Color color;
  final double strokeWidth;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0) return;

    final double maxV = values.reduce(math.max);
    final double minV = values.reduce(math.min);
    final double range = (maxV - minV).abs() < 1e-9 ? 1 : maxV - minV;
    final double dx = size.width / (values.length - 1);

    final Path line = Path();
    final List<Offset> points = <Offset>[
      for (int i = 0; i < values.length; i++)
        Offset(i * dx, size.height - ((values[i] - minV) / range) * size.height),
    ];

    line.moveTo(points.first.dx, points.first.dy);
    // Courbe adoucie par des quadratiques passant par les milieux de segments.
    for (int i = 1; i < points.length; i++) {
      final Offset prev = points[i - 1];
      final Offset cur = points[i];
      final Offset mid = Offset((prev.dx + cur.dx) / 2, (prev.dy + cur.dy) / 2);
      line.quadraticBezierTo(prev.dx, prev.dy, mid.dx, mid.dy);
    }
    line.lineTo(points.last.dx, points.last.dy);

    if (filled) {
      final Path area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              color.withValues(alpha: .28),
              color.withValues(alpha: 0),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) =>
      old.values != values || old.color != color;
}
