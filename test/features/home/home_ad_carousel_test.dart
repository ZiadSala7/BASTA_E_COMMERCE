import 'package:busta/features/home/presentation/widgets/home_ad_carousel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const banner = HomeAdBanner(
    id: 'banner',
    title: 'Promotion',
    buttonText: 'Shop now',
  );

  testWidgets('banner height keeps a responsive wide aspect ratio', (
    tester,
  ) async {
    for (final width in [284.0, 390.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: const HomeAdCarousel(items: [banner]),
              ),
            ),
          ),
        ),
      );

      final pageViewSize = tester.getSize(find.byType(PageView));
      // Until the image size is known the card uses 1.9:1.
      final expectedHeight = bannerCardHeight(width * 0.92, 1.9);

      expect(pageViewSize.height, closeTo(expectedHeight, 0.1));
      expect(tester.takeException(), isNull);
    }
  });

  test('the card takes the shape of the uploaded image (no cropping)', () {
    // The platform uploads 3504x652 banners with the text inside the image.
    expect(bannerCardHeight(331, 3504 / 652), closeTo(331 * 652 / 3504, 0.01));
    expect(bannerCardHeight(331, 1900 / 1000), closeTo(331 / 1.9, 0.01));
    // Extreme shapes stay within phone limits.
    expect(bannerCardHeight(331, 20), 56);
    expect(bannerCardHeight(331, 0.5), 260);
  });
}
