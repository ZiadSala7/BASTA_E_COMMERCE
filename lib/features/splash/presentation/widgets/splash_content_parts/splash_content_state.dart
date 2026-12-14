part of '../splash_content.dart';

/// Splash: the logo starts where the system launch screen left it, crouches,
/// jumps with a full spin, and on landing floods the screen in Bs6a indigo
/// while the shop categories burst out. The name pops in, then the colour
/// closes back into the logo and the app moves on.
class _SplashContentState extends State<SplashContent>
    with SingleTickerProviderStateMixin {
  static const _brand = Color(0xFF1800AD);
  static const _logoSize = 150.0;

  static const _bubbles = <(IconData, Color)>[
    (Icons.checkroom_rounded, Color(0xFFFF5C8A)),
    (Icons.local_cafe_rounded, Color(0xFF9C5B2E)),
    (Icons.phone_iphone_rounded, Color(0xFF2F80ED)),
    (Icons.spa_rounded, Color(0xFF9B51E0)),
    (Icons.card_giftcard_rounded, Color(0xFFF2994A)),
    (Icons.chair_rounded, Color(0xFF27AE60)),
    (Icons.diamond_rounded, Color(0xFF00A3C4)),
    (Icons.sports_esports_rounded, Color(0xFFEB5757)),
  ];

  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final List<_SplashSparkle> _sparkles = _SplashSparkle.generate(22);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        context.read<SplashBloc>().add(const SplashAnimationCompleted());
      }
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.value = 1;
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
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
    final size = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => _buildFrame(size),
    );
  }

  Widget _buildFrame(Size size) {
    final t = _ctrl.value;
    final w = size.width;
    final h = size.height;
    final ground = Offset(w / 2, h / 2);

    // Timeline.
    final squat = _iv(t, 0, 0.10, Curves.easeOut);
    final jump = _iv(t, 0.10, 0.30);
    final landed = t >= 0.30;
    final impact = _iv(t, 0.30, 0.48, Curves.elasticOut);
    final reveal = _iv(t, 0.30, 0.48, Curves.easeInOutCubic);
    final rise = _iv(t, 0.38, 0.52, Curves.easeOutCubic);
    final textOut = _iv(t, 0.80, 0.88, Curves.easeIn);
    final hide = _iv(t, 0.84, 0.97, Curves.easeInCubic);
    final vanish = _iv(t, 0.88, 1, Curves.easeInBack);

    // Squash and stretch: crouch, stretch in the air, squash on landing.
    double sx;
    double sy;
    if (!landed && jump == 0) {
      sx = 1 + 0.12 * squat;
      sy = 1 - 0.16 * squat;
    } else if (!landed) {
      final stretch = math.sin(math.pi * jump);
      sx = 1 - 0.1 * stretch;
      sy = 1 + 0.14 * stretch;
    } else {
      sx = 1.25 - 0.25 * impact;
      sy = 0.78 + 0.22 * impact;
    }
    final shrink = 1 - vanish;
    final jumpY = -math.sin(math.pi * jump) * h * 0.16;
    final restY = -rise * _logoSize * 0.55;
    final logoCenter = ground + Offset(0, restY + jumpY);
    final spin = Curves.easeInOutCubic.transform(jump) * 2 * math.pi;
    final flood = reveal * (1 - hide);

    // Category bubbles thrown out on landing.
    final bubbles = <Widget>[];
    final burst = _iv(t, 0.30, 0.62, Curves.easeOutCubic);
    final bubbleFade = 1 - _iv(t, 0.48, 0.64);
    if (burst > 0 && bubbleFade > 0) {
      for (var i = 0; i < _bubbles.length; i++) {
        final angle = i * 2 * math.pi / _bubbles.length + 0.3 + burst * 0.8;
        final dist = burst * w * (0.5 + 0.08 * (i % 3));
        const bubble = 46.0;
        bubbles.add(
          Positioned(
            left: ground.dx + math.cos(angle) * dist - bubble / 2,
            top: ground.dy + math.sin(angle) * dist - bubble / 2,
            width: bubble,
            height: bubble,
            child: Opacity(
              opacity: bubbleFade,
              child: Transform.rotate(
                angle: burst * math.pi * (i.isEven ? 1 : -1),
                child: Transform.scale(
                  scale: 0.4 + 0.6 * math.min(1.0, burst * 3),
                  child: _BurstBubble(
                    icon: _bubbles[i].$1,
                    color: _bubbles[i].$2,
                    size: bubble,
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: flood > 0.5
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SplashScenePainter(
                  floodCenter: logoCenter,
                  floodRadius: math.sqrt(w * w + h * h) * flood,
                  ground: ground,
                  rings: [
                    _iv(t, 0.30, 0.60, Curves.easeOutCubic),
                    _iv(t, 0.34, 0.68, Curves.easeOutCubic),
                  ],
                  sparkles: _sparkles,
                  sparkleAlpha: flood,
                  time: t,
                  brand: _brand,
                ),
              ),
            ),
            ...bubbles,
            Positioned(
              left: logoCenter.dx - _logoSize / 2,
              top: logoCenter.dy - _logoSize / 2,
              width: _logoSize,
              height: _logoSize,
              child: Transform.scale(
                scale: shrink,
                child: Transform.rotate(
                  angle: spin + vanish * 0.8,
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.diagonal3Values(sx, sy, 1),
                    child: _SplashLogo(
                      size: _logoSize,
                      round: 1 - _iv(t, 0.02, 0.30, Curves.easeInOut),
                      frame: _iv(t, 0.30, 0.42, Curves.easeOut),
                      shimmer: _iv(t, 0.58, 0.76, Curves.easeInOut),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: ground.dy - _logoSize * 0.55 + _logoSize / 2 + 30,
              child: Opacity(
                opacity: 1 - textOut,
                child: _SplashWordmark(
                  name: _iv(t, 0.42, 0.62, Curves.elasticOut),
                  nameFade: _iv(t, 0.42, 0.48),
                  letters: [
                    for (var i = 0; i < 4; i++)
                      _iv(t, 0.50 + i * 0.04, 0.66 + i * 0.04, Curves.elasticOut),
                  ],
                  tagline: _iv(t, 0.60, 0.72, Curves.easeOut),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
