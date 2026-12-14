import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/app_localizations_x.dart';
import '../../../../core/utils/app_strings.dart';

part 'order_scene_parts/order_scene_painter.dart';
part 'order_scene_parts/order_scene_pieces.dart';

/// Second onboarding page, on a loop: products fly into the cart, the order
/// is confirmed with a check and confetti, and a delivery scooter picks the
/// parcel up. Three steps underneath light up as the story goes.
class OnboardingOrderScene extends StatefulWidget {
  const OnboardingOrderScene({super.key});

  @override
  State<OnboardingOrderScene> createState() => _OnboardingOrderSceneState();
}

class _OnboardingOrderSceneState extends State<OnboardingOrderScene>
    with TickerProviderStateMixin {
  static const _brand = Color(0xFF1800AD);
  static const _products = ['👕', '👟', '👜'];
  static const _flightStarts = [0.05, 0.20, 0.35];
  static const _flight = 0.13;

  // Loop timeline (fractions of the loop).
  static const _checkIn = 0.52;
  static const _pickup = 0.80;
  static const _rideStart = 0.66;
  static const _rideEnd = 0.94;

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final List<_Confetti> _confetti = _Confetti.generate(18);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _loop.value = 0.6;
      return;
    }
    _intro.forward().whenComplete(() {
      if (mounted) _loop.repeat();
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    _tap.dispose();
    super.dispose();
  }

  void _onCartTap() {
    if (_tap.isAnimating) return;
    HapticFeedback.lightImpact();
    _tap.forward(from: 0);
  }

  /// Progress of [t] inside [begin, end], shaped by [curve].
  static double _iv(double t, double begin, double end, [Curve? curve]) {
    if (t <= begin) return 0;
    if (t >= end) return 1;
    final x = (t - begin) / (end - begin);
    return curve == null ? x : curve.transform(x);
  }

  static Offset _bezier(Offset a, Offset c, Offset b, double q) =>
      a * ((1 - q) * (1 - q)) + c * (2 * (1 - q) * q) + b * (q * q);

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
    final t = _loop.value;
    final intro = _intro.value;
    final cartSize = s * 0.4;
    final cartCenter = Offset(w / 2, h * 0.4);
    final laneY = cartCenter.dy + cartSize / 2 + s * 0.17;
    final reset = 1 - _iv(t, _rideEnd, 1);

    // Products flying into the cart; the cart bounces on every landing.
    final flyers = <Widget>[];
    var inCart = 0;
    var bounce = 0.0;
    var badgePop = 0.0;
    final starts = [
      Offset(-s * 0.1, h * 0.08),
      Offset(w + s * 0.1, h * 0.02),
      Offset(w * 0.2, -s * 0.2),
    ];
    for (var i = 0; i < _products.length; i++) {
      final land = _flightStarts[i] + _flight;
      if (t >= land && t < _pickup) inCart++;
      final b = _iv(t, land, land + 0.08);
      if (b > 0 && b < 1) {
        bounce = math.max(bounce, math.sin(b * math.pi) * (1 - b));
        badgePop = math.sin(b * math.pi);
      }
      final p = _iv(t, _flightStarts[i], land);
      if (p <= 0 || p >= 1) continue;
      final q = Curves.easeInOut.transform(p);
      final to = cartCenter + Offset(0, -cartSize * 0.15);
      final ctrl = Offset(
        (starts[i].dx + to.dx) / 2,
        math.min(starts[i].dy, to.dy) - s * 0.15,
      );
      final pos = _bezier(starts[i], ctrl, to, q);
      final size = s * 0.17 * (1 - 0.45 * q);
      flyers.add(
        Positioned(
          left: pos.dx - size / 2,
          top: pos.dy - size / 2,
          width: size,
          height: size,
          child: Transform.rotate(
            angle: q * 2 * math.pi * (i.isEven ? 1 : -1),
            child: FittedBox(
              child: Text(
                _products[i],
                textScaler: TextScaler.noScaling,
                style: const TextStyle(height: 1.15),
              ),
            ),
          ),
        ),
      );
    }

    // The scooter crosses the lane; the parcel hops on at pickup.
    final ride = _iv(t, _rideStart, _rideEnd, Curves.easeInOutCubic);
    final scooterSize = s * 0.2;
    // The scooter drives the same way the steps read.
    final dir = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final travel = ride * (w + 2 * scooterSize);
    final scooterX = dir > 0 ? -scooterSize + travel : w + scooterSize - travel;
    final riding = t > _rideStart && t < _rideEnd;
    final speed = riding ? math.sin(ride * math.pi) : 0.0;
    final hop = _iv(t, _pickup - 0.04, _pickup, Curves.easeOut);
    final parcelSize = s * 0.1;
    Offset? parcel;
    if (hop > 0 && t < _rideEnd) {
      final onScooter = Offset(scooterX, laneY - scooterSize * 0.55);
      parcel = hop < 1
          ? _bezier(
              cartCenter,
              Offset(
                (cartCenter.dx + onScooter.dx) / 2,
                cartCenter.dy - s * 0.1,
              ),
              onScooter,
              hop,
            )
          : onScooter;
    }

    final check =
        _iv(t, _checkIn, _checkIn + 0.08, Curves.elasticOut) *
        (1 - _iv(t, _pickup - 0.04, _pickup));
    final wiggle = math.sin(_tap.value * math.pi * 4) * 0.15 * (1 - _tap.value);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _OrderScenePainter(
              cartCenter: cartCenter,
              size: s,
              laneY: laneY,
              laneAlpha: intro,
              scooter: Offset(scooterX, laneY),
              scooterSize: scooterSize,
              speed: speed,
              direction: dir,
              confetti: _confetti,
              confettiProgress: _iv(t, _checkIn, _checkIn + 0.2),
              ring: _iv(t, _checkIn, _checkIn + 0.14, Curves.easeOutCubic),
              brand: _brand,
            ),
          ),
        ),
        Positioned(
          left: cartCenter.dx - cartSize / 2,
          top: cartCenter.dy - cartSize / 2,
          width: cartSize,
          height: cartSize,
          child: GestureDetector(
            onTap: _onCartTap,
            child: Transform.scale(
              scale: Curves.elasticOut.transform(intro),
              child: Transform.rotate(
                angle: wiggle,
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(
                    1 + 0.1 * bounce,
                    1 - 0.15 * bounce,
                    1,
                  ),
                  child: _CartTile(
                    size: cartSize,
                    count: inCart,
                    badgePop: badgePop,
                    check: check,
                    brand: _brand,
                  ),
                ),
              ),
            ),
          ),
        ),
        ...flyers,
        if (riding)
          Positioned(
            left: scooterX - scooterSize / 2,
            top: laneY - scooterSize / 2,
            width: scooterSize,
            height: scooterSize,
            child: Transform.rotate(
              angle: -0.08 * speed * dir,
              child: Transform.flip(
                flipX: dir < 0,
                child: Icon(
                  Icons.delivery_dining_rounded,
                  color: _brand,
                  size: scooterSize,
                ),
              ),
            ),
          ),
        if (parcel != null)
          Positioned(
            left: parcel.dx - parcelSize / 2,
            top: parcel.dy - parcelSize / 2,
            width: parcelSize,
            height: parcelSize,
            child: const FittedBox(
              child: Text(
                '📦',
                textScaler: TextScaler.noScaling,
                style: TextStyle(height: 1.15),
              ),
            ),
          ),
        Positioned(
          left: 8,
          right: 8,
          bottom: 4,
          child: Opacity(
            opacity: intro,
            child: _OrderSteps(
              brand: _brand,
              step1: _iv(t, 0, 0.05) * reset,
              line1: _iv(t, 0.05, _checkIn) * reset,
              step2: _iv(t, _checkIn, _checkIn + 0.06) * reset,
              line2: _iv(t, _checkIn + 0.08, _pickup) * reset,
              step3: _iv(t, _pickup, _pickup + 0.06) * reset,
            ),
          ),
        ),
      ],
    );
  }
}
