part of '../splash_content.dart';

/// A star at a fixed spot, relative to the screen size.
class _SplashSparkle {
  final double dx;
  final double dy;
  final double radius;
  final double phase;
  final int speed;

  const _SplashSparkle(this.dx, this.dy, this.radius, this.phase, this.speed);

  static List<_SplashSparkle> generate(int count) {
    final random = math.Random(11);
    return List.generate(
      count,
      (_) => _SplashSparkle(
        random.nextDouble(),
        random.nextDouble(),
        3 + random.nextDouble() * 6,
        random.nextDouble(),
        2 + random.nextInt(4),
      ),
    );
  }
}

/// The indigo flood, the landing shockwaves and the stars on the flood.
class _SplashScenePainter extends CustomPainter {
  final Offset floodCenter;
  final double floodRadius;
  final Offset ground;
  final List<double> rings;
  final List<_SplashSparkle> sparkles;
  final double sparkleAlpha;
  final double time;
  final Color brand;

  const _SplashScenePainter({
    required this.floodCenter,
    required this.floodRadius,
    required this.ground,
    required this.rings,
    required this.sparkles,
    required this.sparkleAlpha,
    required this.time,
    required this.brand,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (floodRadius > 0) {
      final rect = Rect.fromCircle(center: floodCenter, radius: floodRadius);
      canvas.drawCircle(
        floodCenter,
        floodRadius,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFF2A10D6), brand, const Color(0xFF0B0066)],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
    }

    for (final v in rings) {
      if (v <= 0 || v >= 1) continue;
      canvas.drawCircle(
        ground,
        60 + v * size.width * 0.7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + 5 * (1 - v)
          ..color = Colors.white.withValues(alpha: 0.6 * (1 - v)),
      );
    }

    if (sparkleAlpha <= 0) return;
    for (final sp in sparkles) {
      final twinkle =
          (math.sin((time * sp.speed + sp.phase) * 2 * math.pi) + 1) / 2;
      _drawStar(
        canvas,
        Offset(sp.dx * size.width, sp.dy * size.height),
        sp.radius * (0.4 + 0.6 * twinkle),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7 * twinkle * sparkleAlpha),
      );
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    final inner = r * 0.28;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + inner, c.dy - inner)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + inner, c.dy + inner)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - inner, c.dy + inner)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - inner, c.dy - inner)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SplashScenePainter oldDelegate) => true;
}
