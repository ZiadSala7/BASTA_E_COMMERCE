part of '../onboarding_order_scene.dart';

/// The cart card with its item count, and the green check over it once the
/// order is confirmed.
class _CartTile extends StatelessWidget {
  final double size;
  final int count;
  final double badgePop;
  final double check;
  final Color brand;

  const _CartTile({
    required this.size,
    required this.count,
    required this.badgePop,
    required this.check,
    required this.brand,
  });

  @override
  Widget build(BuildContext context) {
    final badge = size * 0.28;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(size * 0.28),
              boxShadow: [
                BoxShadow(
                  color: brand.withValues(alpha: 0.25),
                  blurRadius: size * 0.3,
                  offset: Offset(0, size * 0.1),
                ),
              ],
            ),
            child: Center(
              child: Opacity(
                opacity: 1 - 0.7 * check.clamp(0.0, 1.0),
                child: Icon(
                  Icons.shopping_cart_rounded,
                  color: brand,
                  size: size * 0.55,
                ),
              ),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -badge * 0.3,
            right: -badge * 0.3,
            width: badge,
            height: badge,
            child: Transform.scale(
              scale: 1 + 0.4 * badgePop,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFFF3B5C),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                child: Center(
                  child: Text(
                    '$count',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: badge * 0.5,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (check > 0)
          Center(
            child: Transform.scale(
              scale: check,
              child: Container(
                width: size * 0.5,
                height: size * 0.5,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF22C55E).withValues(alpha: 0.45),
                      blurRadius: size * 0.2,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: size * 0.36,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Pick → Order → Receive": each step lights up, the lines between fill.
class _OrderSteps extends StatelessWidget {
  final Color brand;
  final double step1;
  final double line1;
  final double step2;
  final double line2;
  final double step3;

  const _OrderSteps({
    required this.brand,
    required this.step1,
    required this.line1,
    required this.step2,
    required this.line2,
    required this.step3,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepDot(
          icon: Icons.touch_app_rounded,
          label: appStrings().pick(ar: 'اختار', en: 'Pick'),
          active: step1,
          brand: brand,
        ),
        _StepLine(fill: line1, brand: brand),
        _StepDot(
          icon: Icons.shopping_bag_rounded,
          label: appStrings().pick(ar: 'اطلب', en: 'Order'),
          active: step2,
          brand: brand,
        ),
        _StepLine(fill: line2, brand: brand),
        _StepDot(
          icon: Icons.home_rounded,
          label: appStrings().pick(ar: 'استلم', en: 'Receive'),
          active: step3,
          brand: brand,
        ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  static const double size = 42;

  final IconData icon;
  final String label;
  final double active;
  final Color brand;

  const _StepDot({
    required this.icon,
    required this.label,
    required this.active,
    required this.brand,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.scale(
            scale: 1 + 0.18 * math.sin(active * math.pi),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Color.lerp(Colors.white, brand, active),
                shape: BoxShape.circle,
                border: Border.all(color: brand.withValues(alpha: 0.25)),
                boxShadow: [
                  BoxShadow(
                    color: brand.withValues(alpha: 0.3 * active),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 22,
                color: Color.lerp(
                  brand.withValues(alpha: 0.45),
                  Colors.white,
                  active,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color.lerp(const Color(0xFF94A3B8), brand, active),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final double fill;
  final Color brand;

  const _StepLine({required this.fill, required this.brand});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(top: _StepDot.size / 2 - 1.5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 3,
            color: brand.withValues(alpha: 0.12),
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: fill,
              heightFactor: 1,
              child: ColoredBox(color: brand),
            ),
          ),
        ),
      ),
    );
  }
}
