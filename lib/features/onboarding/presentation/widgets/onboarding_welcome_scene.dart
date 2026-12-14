import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/assets.dart';

part 'welcome_scene_parts/welcome_scene_painter.dart';
part 'welcome_scene_parts/welcome_orbit_bubble.dart';

/// First onboarding page: the Bs6a logo falls in, lands with a squash and a
/// shockwave, and the shop categories burst out of it into a 3D orbit.
/// Tapping the logo makes it jump and spin.
class OnboardingWelcomeScene extends StatefulWidget {
  const OnboardingWelcomeScene({super.key});

  @override
  State<OnboardingWelcomeScene> createState() => _OnboardingWelcomeSceneState();
}

class _OnboardingWelcomeSceneState extends State<OnboardingWelcomeScene>
    with TickerProviderStateMixin {
  static const _brand = Color(0xFF1800AD);
  static const _orbitTilt = -0.18;

  static const _items = <(IconData, Color)>[
    (Icons.checkroom_rounded, Color(0xFFFF5C8A)),
    (Icons.local_cafe_rounded, Color(0xFF9C5B2E)),
    (Icons.phone_iphone_rounded, Color(0xFF2F80ED)),
    (Icons.spa_rounded, Color(0xFF9B51E0)),
    (Icons.card_giftcard_rounded, Color(0xFFF2994A)),
    (Icons.chair_rounded, Color(0xFF27AE60)),
    (Icons.diamond_rounded, Color(0xFF00A3C4)),
    (Icons.sports_esports_rounded, Color(0xFFEB5757)),
  ];

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  late final List<_Sparkle> _sparkles = _Sparkle.generate(16);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      return;
    }
    _intro.forward();
    _loop.repeat();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    _tap.dispose();
    super.dispose();
  }

  void _onLogoTap() {
    if (_intro.value < 1 || _tap.isAnimating) return;
    HapticFeedback.mediumImpact();
    _tap.forward(from: 0);
  }

  /// Progress of [t] inside [begin, end], shaped by [curve].
  static double _iv(double t, double begin, double end, [Curve? curve]) {
    if (t <= begin) return 0;
    if (t >= end) return 1;
    final x = (t - begin) / (end - begin);
    return curve == null ? x : curve.transform(x);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: Listenable.merge([_intro, _loop, _tap]),
          builder: (context, _) =>
              _buildFrame(constraints.maxWidth, constraints.maxHeight),
        ),
      ),
    );
  }

  Widget _buildFrame(double w, double h) {
    final s = math.min(w, h);
    final t = _intro.value;
    final loop = _loop.value;
    final tap = _tap.value;
    final center = Offset(w / 2, h / 2);
    final logoSize = s * 0.36;

    // Fall, land with a squash, then settle into a gentle float.
    final fall = _iv(t, 0, 0.28, Curves.easeInCubic);
    final landed = t >= 0.28;
    final impact = _iv(t, 0.28, 0.62, Curves.elasticOut);
    final settle = _iv(t, 0.55, 1, Curves.easeOut);
    final dropY = (1 - fall) * -(h / 2 + logoSize);
    final floatY = math.sin(loop * 2 * math.pi * 4) * s * 0.018 * settle;
    final jumpY = -math.sin(math.pi * tap) * s * 0.22;
    final logoY = dropY + floatY + jumpY;
    final breath = 1 + math.sin(loop * 2 * math.pi * 8) * 0.015 * settle;
    final scaleX = (landed ? 1.3 - 0.3 * impact : 0.9) * breath;
    final scaleY = (landed ? 0.72 + 0.28 * impact : 1.12) * breath;
    final rotation =
        (1 - fall) * -0.6 + Curves.easeInOutCubic.transform(tap) * 2 * math.pi;

    final bubbleSize = s * 0.14;
    final back = <Widget>[];
    final front = <Widget>[];
    for (var i = 0; i < _items.length; i++) {
      final burst = _iv(t, 0.32 + i * 0.035, 0.80 + i * 0.025, Curves.elasticOut);
      if (burst == 0) continue;
      final angle = loop * 2 * math.pi + i * 2 * math.pi / _items.length;
      final ex = math.cos(angle) * s * 0.44 * burst;
      final ey = math.sin(angle) * s * 0.17 * burst;
      final x = ex * math.cos(_orbitTilt) - ey * math.sin(_orbitTilt);
      final y = ex * math.sin(_orbitTilt) + ey * math.cos(_orbitTilt);
      final depth = (math.sin(angle) + 1) / 2;
      final scale = (0.7 + 0.45 * depth) * math.min(1.0, burst * 1.2);
      final bubble = Positioned(
        left: center.dx + x - bubbleSize / 2,
        top: center.dy + y + floatY * 0.5 - bubbleSize / 2,
        width: bubbleSize,
        height: bubbleSize,
        child: Opacity(
          opacity: ((0.55 + 0.45 * depth) * math.min(1.0, burst * 3))
              .clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: _OrbitBubble(
              icon: _items[i].$1,
              color: _items[i].$2,
              size: bubbleSize,
            ),
          ),
        ),
      );
      (math.sin(angle) > 0 ? front : back).add(bubble);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _WelcomeScenePainter(
              center: center,
              size: s,
              logoSize: logoSize,
              settle: settle,
              loop: loop,
              lift: -logoY,
              visible: t > 0,
              flash: landed ? 1 - _iv(t, 0.28, 0.5) : 0,
              rings: [
                _iv(t, 0.28, 0.8, Curves.easeOutCubic),
                _iv(t, 0.36, 0.95, Curves.easeOutCubic),
                _iv(tap, 0, 0.6, Curves.easeOutCubic),
              ],
              tilt: _orbitTilt,
              sparkles: _sparkles,
              brand: _brand,
            ),
          ),
        ),
        ...back,
        Positioned(
          left: center.dx - logoSize / 2,
          top: center.dy - logoSize / 2 + logoY,
          width: logoSize,
          height: logoSize,
          child: GestureDetector(
            onTap: _onLogoTap,
            child: Transform.rotate(
              angle: rotation,
              child: Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.diagonal3Values(scaleX, scaleY, 1),
                child: _LogoTile(size: logoSize),
              ),
            ),
          ),
        ),
        ...front,
      ],
    );
  }
}
