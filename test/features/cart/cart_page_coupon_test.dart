// T11: the cart page shows a coupon the server already applied to the cart
// and hands it to checkout; applying another one replaces it (the server
// saves the new one on the cart, F12).
import 'package:busta/features/cart/presentation/pages/cart_checkout_page.dart';
import 'package:busta/features/cart/presentation/pages/cart_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

/// Tall enough for the whole cart list to be built at once.
const Size _tall = Size(400, 2000);

void _routes(
  FakeApi api, {
  required Map<String, dynamic> cart,
  FakeReply? applyCoupon,
}) => api.routes({
  'GET api/carts': FakeReply.json(200, cart),
  'POST api/carts/apply-coupon': ?applyCoupon,
  'POST api/shipping/calculate': FakeReply.json(200, {
    'status': 'success',
    'data': {'city': 'Amman', 'shippingFee': 3.5},
  }),
}, fallback: FakeReply.json(200, emptyListBody()));

/// The "proceed to checkout" button in the cart's bottom summary.
Finder get _checkoutButton => find.ancestor(
  of: find.byIcon(Icons.lock_outline_rounded),
  matching: find.byWidgetPredicate((widget) => widget is FilledButton),
);

Future<CartCheckoutPage> _openCheckout(WidgetTester tester) async {
  await tester.tap(_checkoutButton);
  await settle(tester);
  return tester.widget<CartCheckoutPage>(find.byType(CartCheckoutPage));
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('a server coupon with a discount is shown and sent to checkout', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      _routes(api, cart: cartBody(coupon: 'SAVE10', discount: 10));

      await pumpPage(tester, const CartPage(), screen: _tall);
      await settle(tester);

      expect(find.text('كوبون مطبّق: SAVE10'), findsOneWidget);
      expect(find.text('خصم الكوبون (SAVE10)'), findsOneWidget);
      expect(find.textContaining('-10.00'), findsOneWidget);
      // 50.00 subtotal - 10.00 coupon (+ 3.50 shipping).
      expect(find.textContaining('43.50'), findsOneWidget);

      final checkout = await _openCheckout(tester);
      expect(checkout.couponCode, 'SAVE10');
      expect(checkout.couponDiscount, 10);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });

  testWidgets('a server coupon without an amount is applied at checkout', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      _routes(api, cart: cartBody(coupon: {'code': 'LATER'}));

      await pumpPage(tester, const CartPage(), screen: _tall);
      await settle(tester);

      expect(find.text('كوبون مطبّق: LATER'), findsOneWidget);
      expect(find.text('خصم الكوبون (LATER)'), findsOneWidget);
      expect(find.text('يُطبّق عند الدفع'), findsOneWidget);
      expect(find.textContaining('53.50'), findsOneWidget);

      final checkout = await _openCheckout(tester);
      expect(checkout.couponCode, 'LATER');
      expect(checkout.couponDiscount, 0);
      await unmount(tester);
    });
  });

  testWidgets('no coupon on the cart shows none and sends none', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      _routes(api, cart: cartBody());

      await pumpPage(tester, const CartPage(), screen: _tall);
      await settle(tester);

      expect(find.textContaining('ساعه'), findsWidgets);
      expect(find.textContaining('كوبون مطبّق'), findsNothing);
      expect(find.textContaining('خصم الكوبون'), findsNothing);
      expect(find.text('يُطبّق عند الدفع'), findsNothing);

      final checkout = await _openCheckout(tester);
      expect(checkout.couponCode, isNull);
      expect(checkout.couponDiscount, 0);
      await unmount(tester);
    });
  });

  testWidgets('applying a coupon replaces the one saved on the cart', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      _routes(
        api,
        cart: cartBody(coupon: 'SAVE10', discount: 10),
        applyCoupon: FakeReply.json(200, {
          'status': 'success',
          'data': {
            'cartTotal': 50.0,
            'discountAmount': 4.0,
            'finalTotal': 46.0,
            'appliedCoupon': 'MINE',
            'message': 'Coupon applied successfully!',
          },
        }),
      );

      await pumpPage(tester, const CartPage(), screen: _tall);
      await settle(tester);
      expect(find.text('كوبون مطبّق: SAVE10'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'MINE');
      await tester.tap(find.widgetWithText(FilledButton, 'تطبيق'));
      await settle(tester);

      expect(
        (api.lastRequestTo('api/carts/apply-coupon').data as Map)['code'],
        'MINE',
      );
      expect(find.text('كوبون مطبّق: MINE'), findsOneWidget);
      expect(find.text('خصم الكوبون (MINE)'), findsOneWidget);
      expect(find.textContaining('-4.00'), findsOneWidget);
      expect(find.textContaining('SAVE10'), findsNothing);

      final checkout = await _openCheckout(tester);
      expect(checkout.couponCode, 'MINE');
      expect(checkout.couponDiscount, 4);
      await unmount(tester);
    });
  });

  testWidgets('a long server coupon code does not overflow a small phone', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      const longCode = 'WINTER-MEGA-SALE-2026-EXTRA-LONG-COUPON-CODE';
      final api = await setUpTestApp();
      _routes(api, cart: cartBody(coupon: longCode));

      await pumpPage(tester, const CartPage(), screen: smallPhone);
      await settle(tester);

      expect(find.text('خصم الكوبون ($longCode)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('كوبون مطبّق: $longCode'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await settle(tester, frames: 4);
      expect(find.text('كوبون مطبّق: $longCode'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  });
}
