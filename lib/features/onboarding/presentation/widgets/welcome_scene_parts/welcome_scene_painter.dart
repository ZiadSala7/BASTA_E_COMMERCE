part of '../onboarding_welcome_scene.dart';

/// A twinkling star at a fixed spot, relative to the scene size.
class _Sparkle {
  final double dx;
  final double dy;
  final double radius;
  final double phase;
  final int speed;

  const _Sparkle(this.dx, this.dy, this.radius, this.phase, this.speed);

  static List<_Sparkle> generate(int count) {
    final random = math.Random(7);
    return List.generate(
      count,
      (_) => _Sparkle(
        random.nextDouble() - 0.5,
        random.nextDouble() - 0.5,
        0.008 + random.nextDouble() * 0.014,
        random.nextDouble(),
        3 + random.nextInt(5),
      ),
    );
  }
}

/// Everything behind the logo: glow, landing shadow, shockwaves, the orbit
/// path and the sparkles.
class _WelcomeScenePainter extends CustomPainter {
  final Offset center;
  final double size;
  final double logoSize;
  final double settle;
  final double loop;
  final double lift;
  final bool visible;
  final double flash;
  final List<double> rings;
  final double tilt;
  final List<_Sparkle> sparkles;
  final Color brand;

  const _WelcomeScenePainter({
    required this.center,
    required this.size,
    required this.logoSize,
    required this.settle,
    required this.loop,
    required this.lift,
    required this.visible,
    required this.flash,
    required this.rings,
    required this.tilt,
    required this.sparkles,
    required this.brand,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (!visible) return;
    final pulse = math.sin(loop * 2 * math.pi * 8);

    // Glow behind the logo, brighter for a moment on landing.
    final glowRadius = logoSize * 0.95 * (1 + 0.06 * pulse * settle);
    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            brand.withValues(alpha: (0.16 * settle + 0.3 * flash).clamp(0, 1)),
            brand.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
    );

    // Shadow on the ground, smaller and fainter the higher the logo is.
    final k = (1 - lift / (size * 0.6)).clamp(0.15, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(0, logoSize * 0.6),
        width: logoSize * 0.8 * k,
        height: logoSize * 0.12 * k,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.14 * k)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Shockwaves from the landing and from a tap.
    for (final v in rings) {
      if (v <= 0 || v >= 1) continue;
      canvas.drawCircle(
        center,
        logoSize * 0.5 + v * size * 0.55,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + 4 * (1 - v)
          ..color = brand.withValues(alpha: 0.45 * (1 - v)),
      );
    }

    // The orbit path, dashed and tilted like the bubbles' ellipse.
    if (settle > 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(tilt);
      final orbit = Rect.fromCenter(
        center: Offset.zero,
        width: size * 0.88,
        height: size * 0.34,
      );
      final dash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = brand.withValues(alpha: 0.22 * settle);
      const dashes = 48;
      for (var i = 0; i < dashes; i += 2) {
        canvas.drawArc(
          orbit,
          i * 2 * math.pi / dashes + loop * 2 * math.pi,
          2 * math.pi / dashes,
          false,
          dash,
        );
      }
      canvas.restore();
    }

    // Twinkling sparkles.
    for (final sp in sparkles) {
      final twinkle =
          (math.sin((loop * sp.speed + sp.phase) * 2 * math.pi) + 1) / 2;
      final r = sp.radius * size * (0.4 + 0.6 * twinkle);
      final p = Offset(
        center.dx + sp.dx * canvasSize.width,
        center.dy + sp.dy * canvasSize.height,
      );
      _drawStar(
        canvas,
        p,
        r,
        Paint()..color = brand.withValues(alpha: 0.5 * twinkle * settle),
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
  bool shouldRepaint(_WelcomeScenePainter oldDelegate) => true;
}
