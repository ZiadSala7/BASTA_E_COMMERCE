// A product image that cannot be shown (empty or failing URL) must fit any box:
// the 58x58 gallery thumbnails used to show "OVERFLOWED" stripes.
import 'package:busta/l10n/app_localizations.dart';
import 'package:busta/features/products/presentation/widgets/detail_product_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadRealFonts);

  for (final size in [
    const Size(58, 58),
    const Size(40, 40),
    const Size(360, 370),
  ]) {
    for (final url in [null, '', 'http://127.0.0.1:9/missing.jpg']) {
      testWidgets('placeholder fits ${size.width}x${size.height} (url: $url)', (
        tester,
      ) async {
        await ignoringFontErrors(() async {
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Center(
                  child: SizedBox.fromSize(
                    size: size,
                    child: DetailProductImage(imageUrl: url),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        });
      });
    }
  }
}
