part of '../splash_content.dart';

/// The app icon: round like the system launch screen at first ([round] = 1),
/// then a rounded square in a white frame ([frame] = 1), with a light sweep
/// across it while [shimmer] runs from 0 to 1.
class _SplashLogo extends StatelessWidget {
  final double size;
  final double round;
  final double frame;
  final double shimmer;

  const _SplashLogo({
    required this.size,
    required this.round,
    required this.frame,
    required this.shimmer,
  });

  @override
  Widget build(BuildContext context) {
    final outerRadius = size * (0.28 + 0.22 * round);
    final pad = size * 0.07 * frame;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: frame),
        borderRadius: BorderRadius.circular(outerRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25 * frame),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            math.max(0, outerRadius - pad * 0.8),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(Assets.imagesAppLogo, fit: BoxFit.cover),
              if (shimmer > 0 && shimmer < 1)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-2 + 3 * shimmer, -1),
                      end: Alignment(-1 + 3 * shimmer, 1),
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.white.withValues(alpha: 0.5),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A product thrown out of the logo.
class _BurstBubble extends StatelessWidget {
  final String emoji;
  final Color color;
  final double size;

  const _BurstBubble({
    required this.emoji,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.5),
            blurRadius: size * 0.4,
          ),
        ],
      ),
      child: Center(
        child: Text(
          emoji,
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: size * 0.5, height: 1.15),
        ),
      ),
    );
  }
}

/// "بسطة - Bs6a": the Arabic word drops in, the Latin letters pop one by
/// one, then the tagline slides up.
class _SplashWordmark extends StatelessWidget {
  final double name;
  final double nameFade;
  final List<double> letters;
  final double tagline;

  const _SplashWordmark({
    required this.name,
    required this.nameFade,
    required this.letters,
    required this.tagline,
  });

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.cairo(
      fontSize: 34,
      fontWeight: FontWeight.w900,
      color: Colors.white,
      height: 1.3,
    );
    const latin = 'Bs6a';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: TextDirection.rtl,
          children: [
            Opacity(
              opacity: nameFade,
              child: Transform.translate(
                offset: Offset(0, (1 - name) * -40),
                child: Text('بسطة', style: style),
              ),
            ),
            Opacity(
              opacity: nameFade,
              child: Text('  -  ', style: style),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr,
              children: [
                for (var i = 0; i < latin.length; i++)
                  Transform.rotate(
                    angle: (1 - letters[i]) * 0.6,
                    child: Transform.scale(
                      scale: letters[i],
                      child: Text(latin[i], style: style),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Opacity(
          opacity: tagline,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - tagline)),
            child: Text(
              appStrings().pick(
                ar: 'تجربة تسوق فريدة وسريعة',
                en: 'A fast, one-of-a-kind shopping experience',
              ),
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
