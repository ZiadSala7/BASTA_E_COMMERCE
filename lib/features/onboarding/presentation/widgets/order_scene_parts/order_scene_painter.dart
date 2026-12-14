part of '../onboarding_order_scene.dart';

/// One piece of confetti thrown out when the order is confirmed.
class _Confetti {
  final double angle;
  final double speed;
  final double spin;
  final Color color;

  const _Confetti(this.angle, this.speed, this.spin, this.color);

  static const _colors = [
    Color(0xFF22C55E),
    Color(0xFFFF5C8A),
    Color(0xFFF2994A),
    Color(0xFF2F80ED),
    Color(0xFF9B51E0),
    Color(0xFFFFC107),
  ];

  static List<_Confetti> generate(int count) {
    final random = math.Random(5);
    return List.generate(
      count,
      (i) => _Confetti(
        -math.pi + random.nextDouble() * math.pi,
        0.5 + random.nextDouble() * 0.6,
        (random.nextDouble() - 0.5) * 12,
        _colors[i % _colors.length],
      ),
    );
  }
}

/// The road, the scooter's speed lines, the check's ring and the confetti.
class _OrderScenePainter extends CustomPainter {
  final Offset cartCenter;
  final double size;
  final double laneY;
  final double laneAlpha;
  final Offset scooter;
  final double scooterSize;
  final double speed;
  final double direction;
  final List<_Confetti> confetti;
  final double confettiProgress;
  final double ring;
  final Color brand;

  const _OrderScenePainter({
    required this.cartCenter,
    required this.size,
    required this.laneY,
    required this.laneAlpha,
    required this.scooter,
    required this.scooterSize,
    required this.speed,
    required this.direction,
    required this.confetti,
    required this.confettiProgress,
    required this.ring,
    required this.brand,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    // Dashed road under the scooter.
    final road = Paint()
      ..color = brand.withValues(alpha: 0.15 * laneAlpha)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final roadY = laneY + scooterSize * 0.48;
    for (var x = 12.0; x < canvasSize.width - 12; x += 22) {
      canvas.drawLine(Offset(x, roadY), Offset(x + 10, roadY), road);
    }

    // Speed lines behind the scooter.
    if (speed > 0.05) {
      final lines = Paint()
        ..color = brand.withValues(alpha: 0.35 * speed)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var k = -1; k <= 1; k++) {
        final y = scooter.dy + k * scooterSize * 0.2;
        final end = scooter.dx - direction * scooterSize * 0.55;
        final length = scooterSize * (0.5 + 0.2 * (k + 1)) * speed;
        canvas.drawLine(
          Offset(end - direction * length, y),
          Offset(end, y),
          lines,
        );
      }
    }

    // Ring around the cart when the order is confirmed.
    if (ring > 0 && ring < 1) {
      canvas.drawCircle(
        cartCenter,
        size * 0.22 + ring * size * 0.35,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1 + 4 * (1 - ring)
          ..color = const Color(0xFF22C55E).withValues(alpha: 0.5 * (1 - ring)),
      );
    }

    // Confetti: thrown up and out, then falling.
    final p = confettiProgress;
    if (p <= 0 || p >= 1) return;
    for (final c in confetti) {
      final reach = size * 0.5 * c.speed * p;
      final pos =
          cartCenter +
          Offset(math.cos(c.angle) * reach, math.sin(c.angle) * reach) +
          Offset(0, size * 0.45 * p * p);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(c.spin * p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 9, height: 5),
          const Radius.circular(1.5),
        ),
        Paint()..color = c.color.withValues(alpha: 1 - p),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_OrderScenePainter oldDelegate) => true;
}
