// T4: the checkout page picks up the cart's applied coupon when none is
// passed in ("Buy now", /checkout route), and shows no placeholder shipping
// fee before the server quotes one.
import 'package:busta/features/account/data/datasources/saved_addresses_local_datasource.dart';
import 'package:busta/features/account/data/models/saved_address_model.dart';
import 'package:busta/features/cart/data/models/cart_data_model.dart';
import 'package:busta/features/cart/presentation/pages/cart_checkout_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

/// Tall enough for the whole checkout list to be built at once.
const Size _tall = Size(400, 3000);

Map<String, dynamic> _cartWithCoupon({
  Object? coupon = 'SAVE10',
  Object? discount = 10,
}) {
  final body = cartBody();
  final data = body['data'] as Map<String, dynamic>;
  data['appliedCoupon'] = coupon;
  if (discount != null) data['discountAmount'] = discount;
  return body;
}

Future<void> _saveAmmanAddress() => SavedAddressesLocalDataSource.saveAll([
  const SavedAddressModel(
    id: 'addr-1',
    label: 'Home',
    streetAddress: 'Rainbow St',
    city: 'Amman',
    state: 'Amman',
    postalCode: '11183',
    country: 'Jordan',
    phone: '0791234567',
    latitude: 31.95,
    longitude: 35.91,
    isDefault: true,
  ),
]);

Map<String, FakeReply> _routes({
  required Map<String, dynamic> cart,
  FakeReply? shipping,
}) => {
  'GET api/carts': FakeReply.json(200, cart),
  'GET api/users/me': FakeReply.json(200, userBody()),
  'POST api/shipping/calculate':
      shipping ??
      FakeReply.json(200, {
        'status': 'success',
        'data': {'city': 'Amman', 'shippingFee': 3.5},
      }),
  'POST api/orders/checkout': FakeReply.json(201, {
    'status': 'success',
    'data': {
      'order': {
        'id': 'order-9',
        'totalAmount': 43.5,
        'status': 'PENDING',
        'paymentStatus': 'PENDING',
        'paymentMethod': 'COD',
      },
    },
  }),
};

Finder get _payButton => find.ancestor(
  of: find.byIcon(Icons.lock_outline_rounded),
  matching: find.byWidgetPredicate((widget) => widget is FilledButton),
);

bool _payEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_payButton).onPressed != null;

/// Any visible text showing exactly 5.00 (not 15.00, 50.00, ...).
Finder get _fiveDinars => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      RegExp(r'(^|[^\d.])5\.00(?!\d)').hasMatch(widget.data ?? ''),
);

void main() {
  setUpAll(loadRealFonts);

  group('CartDataModel coupon parsing', () {
    test('reads appliedCoupon and discountAmount from GET /api/carts', () {
      final cart = CartDataModel.fromJson(_cartWithCoupon());
      expect(cart.appliedCouponCode, 'SAVE10');
      expect(cart.couponDiscount, 10);
      expect(cart.items, hasLength(1));
    });

    test('accepts a coupon object with a code', () {
      final cart = CartDataModel.fromJson(
        _cartWithCoupon(
          coupon: {'code': 'OBJ5', 'discountAmount': '5.5'},
          discount: null,
        ),
      );
      expect(cart.appliedCouponCode, 'OBJ5');
      expect(cart.couponDiscount, 5.5);
    });

    test('a cart without a coupon has none and no discount', () {
      final body = cartBody();
      (body['data'] as Map<String, dynamic>)['discountAmount'] = 7;
      final cart = CartDataModel.fromJson(body);
      expect(cart.appliedCouponCode, isNull);
      expect(cart.couponDiscount, 0);
    });

    test('a blank coupon code counts as no coupon', () {
      final cart = CartDataModel.fromJson(_cartWithCoupon(coupon: '  '));
      expect(cart.appliedCouponCode, isNull);
      expect(cart.couponDiscount, 0);
    });
  });

  group('Checkout opened without a coupon', () {
    testWidgets('shows the cart coupon and sends it with the checkout', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await _saveAmmanAddress();
        api.routes(
          _routes(cart: _cartWithCoupon()),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: _tall);
        await settle(tester);

        expect(find.textContaining('SAVE10'), findsOneWidget);
        expect(find.textContaining('-10.00'), findsOneWidget);
        // 50.00 subtotal + 3.50 shipping - 10.00 coupon.
        expect(find.textContaining('43.50'), findsWidgets);

        await tester.tap(find.text('الدفع عند الاستلام'));
        await tester.pump();
        expect(_payEnabled(tester), isTrue);
        await tester.tap(_payButton);
        await settle(tester);

        final body =
            api.lastRequestTo('api/orders/checkout').data
                as Map<String, dynamic>;
        expect(body['couponCode'], 'SAVE10');
        expect(body['paymentMethod'], 'COD');
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    });

    testWidgets('a coupon passed in still wins over the cart coupon', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await _saveAmmanAddress();
        api.routes(
          _routes(cart: _cartWithCoupon()),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(
          tester,
          const CartCheckoutPage(couponCode: 'PASSED', couponDiscount: 4),
          screen: _tall,
        );
        await settle(tester);

        expect(find.textContaining('PASSED'), findsOneWidget);
        expect(find.textContaining('SAVE10'), findsNothing);

        await tester.tap(find.text('الدفع عند الاستلام'));
        await tester.pump();
        await tester.tap(_payButton);
        await settle(tester);

        final body =
            api.lastRequestTo('api/orders/checkout').data
                as Map<String, dynamic>;
        expect(body['couponCode'], 'PASSED');
        await unmount(tester);
      });
    });

    testWidgets('no coupon anywhere sends no couponCode', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await _saveAmmanAddress();
        api.routes(
          _routes(cart: cartBody()),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: _tall);
        await settle(tester);

        expect(find.textContaining('خصم الكوبون'), findsNothing);
        await tester.tap(find.text('الدفع عند الاستلام'));
        await tester.pump();
        await tester.tap(_payButton);
        await settle(tester);

        final body =
            api.lastRequestTo('api/orders/checkout').data
                as Map<String, dynamic>;
        expect(body.containsKey('couponCode'), isFalse);
        await unmount(tester);
      });
    });
  });

  group('Checkout shipping before a quote', () {
    testWidgets('shows no 5.00 fee and keeps pay disabled without an address', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes(
          _routes(cart: cartBody()),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: _tall);
        await settle(tester);

        expect(_fiveDinars, findsNothing);
        expect(find.text('يُحسب بعد اختيار العنوان'), findsOneWidget);
        expect(find.text('المجموع لا يشمل الشحن بعد.'), findsOneWidget);
        expect(find.textContaining('بدون الشحن'), findsOneWidget);
        // Total is the subtotal alone.
        expect(find.textContaining('50.00'), findsWidgets);
        expect(_payEnabled(tester), isFalse);
        expect(api.requests.where((r) => r.path.contains('shipping')), isEmpty);
        await unmount(tester);
      });
    });

    testWidgets('shows the real fee and total once quoted', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await _saveAmmanAddress();
        api.routes(
          _routes(cart: cartBody()),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: _tall);
        await settle(tester);

        expect(find.text('3.50 د.أ'), findsOneWidget);
        expect(find.textContaining('53.50'), findsWidgets);
        expect(_fiveDinars, findsNothing);
        expect(find.text('المجموع لا يشمل الشحن بعد.'), findsNothing);
        expect(find.textContaining('بدون الشحن'), findsNothing);
        expect(_payEnabled(tester), isTrue);
        await unmount(tester);
      });
    });

    testWidgets('a failed quote shows no fee and keeps pay disabled', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await _saveAmmanAddress();
        api.routes(
          _routes(
            cart: cartBody(),
            shipping: FakeReply.json(400, {
              'status': 'error',
              'message': 'Shipping is not available for this city',
            }),
          ),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: _tall);
        await settle(tester);

        expect(find.text('غير متاح'), findsOneWidget);
        expect(_fiveDinars, findsNothing);
        expect(find.textContaining(' 0.00'), findsNothing);
        expect(_payEnabled(tester), isFalse);
        await unmount(tester);
      });
    });

    testWidgets('pending shipping copy fits a small phone', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes(
          _routes(cart: _cartWithCoupon(coupon: 'A-VERY-LONG-COUPON-CODE')),
          fallback: FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const CartCheckoutPage(), screen: smallPhone);
        await settle(tester);

        final list = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(list.first).position;
        for (var i = 0; i < 6; i++) {
          position.jumpTo(position.maxScrollExtent);
          await tester.pump();
        }

        expect(find.text('يُحسب بعد اختيار العنوان'), findsOneWidget);
        expect(find.textContaining('A-VERY-LONG-COUPON-CODE'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    });
  });
}
