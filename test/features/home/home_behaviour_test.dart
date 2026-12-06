import 'package:busta/core/utils/app_router.dart';
import 'package:busta/features/home/presentation/pages/home_page.dart';
import 'package:busta/features/home/presentation/widgets/home_ad_carousel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadRealFonts);

  Map<String, dynamic> productsWith(Map<String, dynamic> item) => {
    'status': 'success',
    'data': [item],
  };

  testWidgets('an expired discount shows no old price or % badge', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      api.routes({
        'GET api/products': FakeReply.json(
          200,
          productsWith(product(discountExpired: true)),
        ),
      }, fallback: FakeReply.json(200, emptyListBody()));

      await pumpPage(tester, const HomePage());
      await settle(tester);

      expect(find.textContaining('ساعه'), findsWidgets);
      expect(find.textContaining('29%'), findsNothing);
      expect(find.textContaining('35'), findsNothing);
      await unmount(tester);
    });
  });

  testWidgets('a running discount still shows its badge', (tester) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      api.routes({
        'GET api/products': FakeReply.json(200, productsWith(product())),
      }, fallback: FakeReply.json(200, emptyListBody()));

      await pumpPage(tester, const HomePage());
      await settle(tester);

      expect(find.textContaining('29%'), findsWidgets);
      await unmount(tester);
    });
  });

  testWidgets('no banners means no carousel, never placeholder ads', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      api.handler = (_) => FakeReply.json(200, emptyListBody());

      await pumpPage(tester, const HomePage());
      await settle(tester);

      expect(find.byType(HomeAdCarousel), findsNothing);
      await unmount(tester);
    });
  });

  testWidgets('tapping a banner with a product link opens that product', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      final banners = bannersBody();
      (banners['data'] as List).first['linkUrl'] = '/products/rtx-4090';
      api.routes({
        'GET api/banners': FakeReply.json(200, banners),
      }, fallback: FakeReply.json(200, emptyListBody()));

      await pumpPage(tester, const HomePage());
      await settle(tester);
      await tester.tap(find.byType(HomeAdCarousel));
      await settle(tester);

      expect(find.text('route:${AppRoutes.productDetail}'), findsOneWidget);
      await unmount(tester);
    });
  });
}
