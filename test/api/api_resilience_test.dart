// Every API call the app makes is run against every way a server can
// misbehave. A call may succeed (with defaults) or throw an `Exception` with
// a readable message; it must never throw an `Error` (TypeError,
// NoSuchMethodError, ...) or leak raw Dio text to the user.
import 'dart:async';

import 'package:busta/core/api/dio_consumer.dart';
import 'package:busta/features/account/data/datasources/account_remote_datasource.dart';
import 'package:busta/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:busta/features/auth/data/models/change_password_request.dart';
import 'package:busta/features/auth/data/models/forgot_password_request.dart';
import 'package:busta/features/auth/data/models/login_request.dart';
import 'package:busta/features/auth/data/models/register_request.dart';
import 'package:busta/features/auth/data/models/reset_password_request.dart';
import 'package:busta/features/auth/data/models/social_login_request.dart';
import 'package:busta/features/auth/data/models/update_profile_request.dart';
import 'package:busta/features/cart/data/datasources/cart_remote_datasource.dart';
import 'package:busta/features/cart/data/datasources/shipping_remote_datasource.dart';
import 'package:busta/features/coupons/data/datasources/coupons_remote_datasource.dart';
import 'package:busta/features/favorites/data/datasources/favorites_remote_datasource.dart';
import 'package:busta/features/home/data/datasources/home_catalog_remote_datasource.dart';
import 'package:busta/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:busta/features/orders/data/datasources/orders_remote_datasource.dart';
import 'package:busta/features/products/data/datasources/product_details_remote_datasource.dart';
import 'package:busta/features/products/data/datasources/product_reviews_remote_datasource.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';

typedef ApiCall = Future<Object?> Function();

void main() {
  late FakeApi api;
  final dio = DioConsumer();

  setUp(() => api = FakeApi.install());

  final auth = AuthRemoteDataSourceImpl(dioConsumer: dio);
  final cart = CartRemoteDataSourceImpl(dioConsumer: dio);
  final shipping = ShippingRemoteDataSourceImpl(dioConsumer: dio);
  final coupons = CouponsRemoteDataSourceImpl(dioConsumer: dio);
  final favorites = FavoritesRemoteDataSourceImpl(dioConsumer: dio);
  final catalog = HomeCatalogRemoteDataSourceImpl(dioConsumer: dio);
  final notifications = NotificationsRemoteDataSourceImpl(dioConsumer: dio);
  final orders = OrdersRemoteDataSourceImpl(dioConsumer: dio);
  final productDetails = ProductDetailsRemoteDataSourceImpl(dioConsumer: dio);
  final reviews = ProductReviewsRemoteDataSourceImpl(dioConsumer: dio);
  final account = AccountRemoteDataSourceImpl(dioConsumer: dio);

  final calls = <String, ApiCall>{
    'POST /users/login': () =>
        auth.login(const LoginRequest(email: 'a@b.co', password: 'secret12')),
    'POST /users/social-login': () =>
        auth.socialLogin(const SocialLoginRequest(idToken: 'id-token')),
    'POST /users/register': () => auth.register(
      const RegisterRequest(
        email: 'a@b.co',
        password: 'secret12',
        name: 'Test',
        phone: '0790000000',
      ),
    ),
    'POST /users/confirm-email': () =>
        auth.confirmEmail(email: 'a@b.co', token: '123456'),
    'POST /users/resend-confirmation': () => auth.resendConfirmation('a@b.co'),
    'POST /users/forgot-password': () =>
        auth.forgotPassword(const ForgotPasswordRequest(email: 'a@b.co')),
    'POST /users/reset-password': () => auth.resetPassword(
      const ResetPasswordRequest(
        email: 'a@b.co',
        token: '123456',
        newPassword: 'secret12',
      ),
    ),
    'POST /users/change-password': () => auth.changePassword(
      const ChangePasswordRequest(oldPassword: 'a', newPassword: 'b'),
    ),
    'PATCH /users/profile': () =>
        auth.updateProfile(const UpdateProfileRequest(name: 'New')),
    'GET /users/me': auth.getCurrentUser,
    'DELETE /users/me': () => auth.deleteAccount(currentPassword: 'pw'),
    'GET /banners': catalog.getBanners,
    'GET /categories': catalog.getCategories,
    'GET /products': () => catalog.getProducts(),
    'GET /products?search': () => catalog.getProducts(search: 'x'),
    'GET /stores': () => catalog.getStores(),
    'GET /stores/:slug': () => catalog.getStoreBySlug('eg-1'),
    'GET /products/:slug': () => productDetails.getProductDetails('slug'),
    'GET /products/:id/reviews': () => reviews.getProductReviews('p1'),
    'POST /products/:id/reviews': () =>
        reviews.addProductReview(productId: 'p1', rating: 5, comment: 'ok'),
    'GET /carts': cart.getCart,
    'GET /carts (items)': cart.getItems,
    'POST /carts/items': () => cart.addItem(productId: 'p1'),
    'PATCH /carts/items/:id': () =>
        cart.updateQuantity(variantId: 'v1', quantity: 2),
    'DELETE /carts/items/:id': () => cart.removeItem('v1'),
    'POST /carts/apply-coupon': () => cart.applyCoupon('CODE'),
    'POST /shipping/calculate': () =>
        shipping.calculateShipping(city: 'Amman', streetAddress: 'St'),
    'GET /coupons/my-coupons': () => coupons.getMyCoupons(),
    'GET /favorites (ids)': favorites.getFavoriteProductIds,
    'GET /favorites (products)': favorites.getFavoriteProducts,
    'POST /favorites/toggle': () => favorites.toggleFavorite('p1'),
    'GET /notifications': () => notifications.getNotifications(),
    'GET /notifications/unread-count': notifications.getUnreadCount,
    'PATCH /notifications/:id/read': () => notifications.markAsRead('n1'),
    'PATCH /users/fcm-token': () => notifications.updateFcmToken('fcm'),
    'GET /orders/me': orders.getMyOrders,
    'GET /orders/:id': () => orders.getOrderById('o1'),
    'GET /orders/:id/invoice (link)': () => orders.getOrderInvoiceUrl('o1'),
    'GET /orders/:id/invoice (pdf)': () => orders.downloadOrderInvoice('o1'),
    'POST /orders/checkout': () => orders.checkout(
      address: const {
        'streetAddress': 'St',
        'city': 'Amman',
        'state': 'Amman',
        'postalCode': '11183',
        'country': 'Jordan',
        'phone': '0790000000',
      },
      paymentMethod: 'COD',
    ),
    'GET /payments/verify/:id': () => orders.verifyPayment('o1'),
    'POST /payments/cancel/:id': () => orders.cancelPayment('o1'),
    'account stats (3 calls)': account.getAccountStats,
  };

  final failures = <String, FakeReply>{
    '500 HTML page': FakeReply.text(500, '<html>Internal Server Error</html>'),
    '502 empty body': FakeReply.text(502, ''),
    '404 JSON': FakeReply.json(404, {'message': 'Not found'}),
    '401 expired token': FakeReply.json(401, {'message': 'Unauthorized'}),
    '429 rate limited': FakeReply.json(429, {'error': 'Too many requests'}),
    'no internet': FakeReply.failure(DioExceptionType.connectionError),
    'connect timeout': FakeReply.failure(DioExceptionType.connectionTimeout),
    'receive timeout': FakeReply.failure(DioExceptionType.receiveTimeout),
  };

  final malformed = <String, FakeReply>{
    '200 plain text': FakeReply.text(200, 'OK', type: 'text/plain'),
    '200 empty object': FakeReply.json(200, <String, dynamic>{}),
    '200 null': FakeReply.json(200, null),
    '200 bare list': FakeReply.json(200, <Object>[]),
    '200 data is a string': FakeReply.json(200, {'data': 'weird'}),
    '200 wrong field types': FakeReply.json(200, {
      'status': 'success',
      'token': 42,
      'data': [
        {
          'id': 7,
          'name': {'en': 'x'},
          'price': {'amount': 1},
          'compareAtPrice': [1],
          'discountEndDate': 99,
          'images': 'not-a-list',
          'variants': [1, 'a', null],
          'orderIndex': '0',
          'quantity': 'two',
          'createdAt': 'yesterday',
          'rating': 'five',
          'isRead': 'nope',
          'items': {'a': 1},
        },
        'stray',
        null,
      ],
      'user': 'not-a-map',
      'unreadCount': 'many',
      'totalPages': 'lots',
    }),
  };

  bool readable(Object error) {
    final text = error.toString();
    return !text.contains('DioException') &&
        !text.contains('Instance of') &&
        !text.contains('RequestOptions') &&
        !text.contains('is not a subtype') &&
        !text.contains('NoSuchMethodError') &&
        !text.contains('FormatException') &&
        !text.contains('TypeError');
  }

  Future<Object?> run(ApiCall call) async {
    try {
      await call().timeout(const Duration(seconds: 5));
      return null;
    } catch (error) {
      return error;
    }
  }

  for (final call in calls.entries) {
    group(call.key, () {
      for (final scenario in failures.entries) {
        test('fails cleanly on ${scenario.key}', () async {
          api.handler = (_) => scenario.value;
          final error = await run(call.value);
          expect(error, isNot(isA<TimeoutException>()), reason: 'hung');
          if (error == null) return; // tolerated: call degrades to a default
          expect(error, isA<Exception>(), reason: '$error');
          expect(readable(error), isTrue, reason: 'raw message: $error');
        });
      }
      for (final scenario in malformed.entries) {
        test('survives ${scenario.key}', () async {
          api.handler = (_) => scenario.value;
          final error = await run(call.value);
          expect(error, isNot(isA<TimeoutException>()), reason: 'hung');
          if (error == null) return;
          expect(error, isA<Exception>(), reason: '$error');
          expect(readable(error), isTrue, reason: 'raw message: $error');
        });
      }
    });
  }
}
