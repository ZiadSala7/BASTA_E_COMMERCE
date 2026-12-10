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
      // Always the platform banner shape (3504x652), whatever the image.
      final expectedHeight = bannerCardHeight(width * 0.92);

      expect(pageViewSize.height, closeTo(expectedHeight, 0.1));
      expect(tester.takeException(), isNull);
    }
  });

  test('every banner card has the platform banner shape (3504x652)', () {
    expect(bannerCardHeight(331), closeTo(331 * 652 / 3504, 0.01));
    expect(bannerCardHeight(720), closeTo(720 * 652 / 3504, 0.01));
  });
}
