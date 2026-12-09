// Pins what each call sends: method, path, and body field names, checked
// against the Postman collection and md/ docs. Catches silent renames that
// the server would reject or ignore.
import 'package:busta/core/api/dio_consumer.dart';
import 'package:busta/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:busta/features/auth/data/models/change_password_request.dart';
import 'package:busta/features/auth/data/models/login_request.dart';
import 'package:busta/features/auth/data/models/register_request.dart';
import 'package:busta/features/auth/data/models/reset_password_request.dart';
import 'package:busta/features/auth/data/models/social_login_request.dart';
import 'package:busta/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:busta/features/cart/data/datasources/shipping_remote_datasource.dart';
import 'package:busta/features/favorites/data/datasources/favorites_remote_datasource.dart';
import 'package:busta/features/home/data/datasources/home_catalog_remote_datasource.dart';
import 'package:busta/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:busta/features/orders/data/datasources/orders_remote_datasource.dart';
import 'package:busta/features/products/data/datasources/product_reviews_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';

void main() {
  late FakeApi api;
  final dio = DioConsumer();

  setUp(() {
    api = FakeApi.install();
    api.handler = (_) => FakeReply.json(200, {'status': 'success', 'data': {}});
  });

  Map<String, dynamic> bodyOf(String pathSuffix) =>
      Map<String, dynamic>.from(api.lastRequestTo(pathSuffix).data as Map);

  group('auth', () {
    final auth = AuthRemoteDataSourceImpl(dioConsumer: dio);

    test('login posts email and password', () async {
      await auth.login(const LoginRequest(email: 'a@b.co', password: 'pw'));
      final request = api.lastRequestTo('api/users/login');
      expect(request.method, 'POST');
      expect(request.data, {'email': 'a@b.co', 'password': 'pw'});
    });

    test('register sends phone, role and both referral keys', () async {
      await auth.register(
        const RegisterRequest(
          email: 'a@b.co',
          password: 'pw',
          name: 'N',
          phone: '0790000000',
          referralCode: 'ab12',
        ),
      );
      final body = bodyOf('api/users/register');
      expect(body['phone'], '0790000000');
      expect(body['role'], 'CUSTOMER');
      expect(body['refCode'], 'AB12');
      expect(body['referralCode'], 'AB12');
    });

    test('social login sends the Firebase idToken', () async {
      await auth.socialLogin(
        const SocialLoginRequest(idToken: 'tok', role: 'CUSTOMER'),
      );
      expect(bodyOf('api/users/social-login'), {
        'idToken': 'tok',
        'role': 'CUSTOMER',
      });
    });

    test(
      'password flows use email/token/newPassword and oldPassword',
      () async {
        await auth.resetPassword(
          const ResetPasswordRequest(
            email: ' a@b.co ',
            token: '123456',
            newPassword: 'n',
          ),
        );
        expect(bodyOf('api/users/reset-password'), {
          'email': 'a@b.co',
          'token': '123456',
          'newPassword': 'n',
        });
        await auth.changePassword(
          const ChangePasswordRequest(oldPassword: 'o', newPassword: 'n'),
        );
        expect(bodyOf('api/users/change-password'), {
          'oldPassword': 'o',
          'newPassword': 'n',
        });
      },
    );

    test('delete account is DELETE /users/me and surfaces failures', () async {
      api.handler = (_) => FakeReply.json(404, {'message': 'nope'});
      await expectLater(auth.deleteAccount(), throwsA(isA<Exception>()));
      expect(api.lastRequestTo('api/users/me').method, 'DELETE');
    });
  });

  group('catalog', () {
    final catalog = HomeCatalogRemoteDataSourceImpl(dioConsumer: dio);

    test('products query uses category/store/search/page/limit', () async {
      await catalog.getProducts(
        categorySlug: 'electronics',
        storeSlug: 'eg-1',
        search: ' watch ',
        page: 2,
        limit: 10,
      );
      final query = api.lastRequestTo('api/products').queryParameters;
      expect(query, {
        'page': 2,
        'limit': 10,
        'category': 'electronics',
        'store': 'eg-1',
        'search': 'watch',
      });
    });

    test('banners come from /api/banners (not /stores/banners)', () async {
      await catalog.getBanners();
      expect(api.requests.single.path, 'api/banners');
    });
  });

  group('cart', () {
    final cart = CartRemoteDataSourceImpl(dioConsumer: dio);

    test('add prefers variantId and sends quantity', () async {
      await cart.addItem(variantId: ' v1 ', quantity: 3);
      expect(bodyOf('api/carts/items'), {'variantId': 'v1', 'quantity': 3});
    });

    test('update and remove address the variant', () async {
      await cart.updateQuantity(variantId: 'v1', quantity: 2);
      final update = api.lastRequestTo('api/carts/items/v1');
      expect(update.method, 'PATCH');
      expect(update.data, {'quantity': 2});

      await cart.removeItem('v1');
      expect(api.lastRequestTo('api/carts/items/v1').method, 'DELETE');
    });

    test('coupon posts {code}', () async {
      await cart.applyCoupon(' SAVE10 ');
      expect(bodyOf('api/carts/apply-coupon'), {'code': 'SAVE10'});
    });

    test('shipping normalizes Arabic Amman to the governorate zone name (U4)', () async {
      final shipping = ShippingRemoteDataSourceImpl(dioConsumer: dio);
      api.handler = (_) => FakeReply.json(200, {
        'status': 'success',
        'data': {'shippingFee': 3.5},
      });
      await shipping.calculateShipping(city: 'عمّان', streetAddress: 'St');
      expect(bodyOf('api/shipping/calculate'), {
        'city': 'Amman Governorate',
        'streetAddress': 'St',
      });
    });
  });

  group('orders and payments', () {
    final orders = OrdersRemoteDataSourceImpl(dioConsumer: dio);

    test('checkout sends flat address fields, method and coupon', () async {
      await orders.checkout(
        address: const {
          'streetAddress': 'Street 1',
          'city': 'Zarqa',
          'state': 'Zarqa',
          'postalCode': '11183',
          'country': 'Jordan',
          'phone': '0790000000',
        },
        paymentMethod: 'CARD',
        couponCode: ' SAVE10 ',
      );
      final body = bodyOf('api/orders/checkout');
      expect(body['streetAddress'], 'Street 1');
      expect(body['city'], 'Zarqa');
      expect(body['country'], 'Jordan');
      expect(body['paymentMethod'], 'CARD');
      expect(body['couponCode'], 'SAVE10');
      expect(body['phone'], '0790000000');
    });

    test('verify is GET and never falls back to a 404 POST route', () async {
      api.handler = (_) => FakeReply.json(404, {'message': 'Not found'});
      await expectLater(orders.verifyPayment('o1'), throwsException);
      expect(api.requests.map((r) => '${r.method} ${r.path}'), [
        'GET api/payments/verify/o1',
      ]);
    });

    test('cancel is POST /payments/cancel/:id and never throws', () async {
      api.handler = (_) => FakeReply.text(500, '<html>');
      await orders.cancelPayment('o1');
      expect(api.lastRequestTo('api/payments/cancel/o1').method, 'POST');
    });
  });

  group('engagement', () {
    test('favorites toggle posts productId', () async {
      await FavoritesRemoteDataSourceImpl(
        dioConsumer: dio,
      ).toggleFavorite('p1');
      expect(bodyOf('api/favorites/toggle'), {'productId': 'p1'});
    });

    test('review posts rating and comment', () async {
      await ProductReviewsRemoteDataSourceImpl(
        dioConsumer: dio,
      ).addProductReview(productId: 'p1', rating: 5, comment: 'great');
      expect(bodyOf('api/products/p1/reviews'), {
        'rating': 5,
        'comment': 'great',
      });
    });

    test('FCM token is sent under both documented keys', () async {
      await NotificationsRemoteDataSourceImpl(
        dioConsumer: dio,
      ).updateFcmToken('fcm');
      final request = api.lastRequestTo('api/users/fcm-token');
      expect(request.method, 'PATCH');
      expect(request.data, {'fcmToken': 'fcm', 'token': 'fcm'});
    });

    test('mark read is PATCH /notifications/:id/read', () async {
      await NotificationsRemoteDataSourceImpl(
        dioConsumer: dio,
      ).markAsRead('n1');
      expect(api.lastRequestTo('api/notifications/n1/read').method, 'PATCH');
    });
  });
}
