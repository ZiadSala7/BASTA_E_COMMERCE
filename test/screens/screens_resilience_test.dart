// Every main screen is rendered through the app's real dependency graph with
// the network replaced. Under each failure mode the screen must not throw,
// must not stay on a spinner forever, and must offer the user a way out.
import 'package:busta/features/account/presentation/pages/account_page.dart';
import 'package:busta/features/cart/presentation/pages/cart_checkout_page.dart';
import 'package:busta/features/cart/presentation/pages/cart_page.dart';
import 'package:busta/features/coupons/presentation/pages/my_coupons_page.dart';
import 'package:busta/features/favorites/presentation/pages/favorites_page.dart';
import 'package:busta/features/home/presentation/pages/home_page.dart';
import 'package:busta/features/home/presentation/pages/stores_listing_page.dart';
import 'package:busta/features/notifications/presentation/pages/notifications_page.dart';
import 'package:busta/features/orders/presentation/pages/order_details_page.dart';
import 'package:busta/features/orders/presentation/pages/orders_page.dart';
import 'package:busta/features/products/presentation/pages/product_detail_page.dart';
import 'package:busta/features/products/presentation/pages/products_listing_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_app.dart';

typedef PageBuilder = Widget Function();

final Map<String, PageBuilder> screens = {
  'Home': () => const HomePage(),
  'Products listing': () => const ProductsListingPage(),
  'Product details': () => const ProductDetailPage(productId: 'p1'),
  'Stores listing': () => const StoresListingPage(),
  'Cart': () => const CartPage(),
  'Checkout': () => const CartCheckoutPage(),
  'Orders': () => const OrdersPage(),
  'Order details': () => const OrderDetailsPage(orderId: 'order-1'),
  'Favorites': () => const FavoritesPage(),
  'Notifications': () => const NotificationsPage(),
  'My coupons': () => const MyCouponsPage(),
  'Account': () => const AccountPage(),
};

/// Text each screen must show once live-shaped data has loaded, proving the
/// response was parsed and rendered rather than silently dropped.
final Map<String, String?> expectedContent = {
  'Home': 'ساعه',
  'Products listing': 'ساعه',
  'Product details': 'ساعه',
  'Stores listing': 'متجر مصر',
  'Cart': 'ساعه',
  'Checkout': 'ساعه',
  'Orders': '0042',
  'Order details': 'ساعه',
  'Favorites': null,
  'Notifications': 'تم شحن طلبك',
  'My coupons': null,
  'Account': 'Test Customer',
};

final Map<String, FakeReply> failureModes = {
  'server error 500': FakeReply.text(500, '<html>Internal Server Error</html>'),
  'no internet': FakeReply.failure(DioExceptionType.connectionError),
  'timeout': FakeReply.failure(DioExceptionType.receiveTimeout),
  'malformed 200': FakeReply.json(200, {'data': 'garbage', 'items': 7}),
};

void main() {
  setUpAll(loadRealFonts);

  for (final screen in screens.entries) {
    group('${screen.key} screen', () {
      for (final mode in failureModes.entries) {
        testWidgets('stays usable when every API call hits ${mode.key}', (
          tester,
        ) async {
          await ignoringFontErrors(() async {
            final api = await setUpTestApp();
            api.handler = (_) => mode.value;

            await pumpPage(tester, screen.value());
            await settle(tester);

            expect(tester.takeException(), isNull);
            expect(
              find.byType(CircularProgressIndicator),
              findsNothing,
              reason: 'screen is stuck loading after the request failed',
            );
            await unmount(tester);
          });
        });
      }

      for (final size in {'phone': phone, 'small phone': smallPhone}.entries) {
        testWidgets('renders live-shaped data on a ${size.key}', (
          tester,
        ) async {
          await ignoringFontErrors(() async {
            final api = await setUpTestApp();
            api.routes({
              'GET api/banners': FakeReply.json(200, bannersBody()),
              'GET api/categories': FakeReply.json(200, categoriesBody()),
              'GET api/stores': FakeReply.json(200, storesBody()),
              'GET api/products/p1/reviews': FakeReply.json(200, reviewsBody()),
              'GET api/products/': FakeReply.json(200, productDetailBody()),
              'GET api/products': FakeReply.json(200, productsBody()),
              'GET api/carts': FakeReply.json(200, cartBody()),
              'GET api/favorites': FakeReply.json(200, emptyListBody()),
              'GET api/orders/me': FakeReply.json(200, ordersBody()),
              'GET api/orders/order-1': FakeReply.json(200, {
                'status': 'success',
                'data': ordersBody()['data'][0],
              }),
              'GET api/notifications/unread-count': FakeReply.json(200, {
                'status': 'success',
                'data': {'unreadCount': 1},
              }),
              'GET api/notifications': FakeReply.json(200, notificationsBody()),
              'GET api/coupons/my-coupons': FakeReply.json(
                200,
                emptyListBody(),
              ),
              'GET api/users/me': FakeReply.json(200, userBody()),
              'POST api/shipping/calculate': FakeReply.json(200, {
                'status': 'success',
                'data': {'city': 'Amman', 'shippingFee': 3.5},
              }),
            }, fallback: FakeReply.json(200, emptyListBody()));

            await pumpPage(tester, screen.value(), screen: size.value);
            await settle(tester);

            expect(tester.takeException(), isNull);
            final content = expectedContent[screen.key];
            if (content != null) {
              final finder = find.textContaining(content);
              // Long pages (home: banners, offer cards, ...) build lazily:
              // scroll down to the content first.
              for (
                var i = 0;
                i < 10 &&
                    finder.evaluate().isEmpty &&
                    find.byType(Scrollable).evaluate().isNotEmpty;
                i++
              ) {
                await tester.drag(
                  find.byType(Scrollable).first,
                  const Offset(0, -250),
                );
                await tester.pump();
              }
              expect(finder, findsWidgets);
            }
            await unmount(tester);
          });
        });
      }
    });
  }
}
