// F12: the app follows the backend contracts of the web/backend fix round
// (F1-F8): account deletion with the current password, email with reset and
// confirm codes, the new token after a password change, server-side saved
// addresses, customer order cancel, and the coupon saved on the cart.
import 'package:busta/core/api/dio_consumer.dart';
import 'package:busta/core/auth/session_token_store.dart';
import 'package:busta/core/cache/cache_helper.dart';
import 'package:busta/core/cache/cache_keys.dart';
import 'package:busta/core/di/service_locator.dart';
import 'package:busta/core/storage/secure_storage_service.dart';
import 'package:busta/features/account/data/datasources/saved_addresses_local_datasource.dart';
import 'package:busta/features/account/data/models/saved_address_model.dart';
import 'package:busta/features/account/data/repositories/saved_addresses_repository.dart';
import 'package:busta/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:busta/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:busta/features/auth/data/models/update_profile_request.dart';
import 'package:busta/features/auth/domain/repositories/auth_repository.dart';
import 'package:busta/features/cart/data/models/cart_data_model.dart';
import 'package:busta/features/cart/domain/repositories/cart_repository.dart';
import 'package:busta/features/orders/data/models/order_model.dart';
import 'package:busta/features/orders/domain/repositories/orders_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';
import '../helpers/test_app.dart';

const _uuid = '3f2c1d4e-5a6b-4c7d-8e9f-0a1b2c3d4e5f';
const _uuid2 = '9a8b7c6d-5e4f-4a3b-8c2d-1e0f9a8b7c6d';

Map<String, dynamic> _addressRow(
  String id, {
  String name = 'Home',
  bool isDefault = true,
}) => {
  'id': id,
  'userId': 'u1',
  'name': name,
  'streetAddress': 'Rainbow St',
  'city': 'Amman',
  'state': 'Amman',
  'postalCode': '11183',
  'country': 'Jordan',
  'isDefaultShipping': isDefault,
  'createdAt': '2026-12-01T10:00:00.000Z',
};

const _localAddress = SavedAddressModel(
  id: '1733650000000000',
  label: 'Office',
  streetAddress: 'Wasfi Al Tal St',
  city: 'Amman',
  state: 'Amman',
  postalCode: '',
  country: 'Jordan',
  phone: '0791234567',
  latitude: 31.98,
  longitude: 35.86,
  isDefault: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeApi api;

  setUp(() async {
    api = await setUpTestApp();
    api.handler = (_) => FakeReply.json(200, {'status': 'success', 'data': {}});
  });

  Map<String, dynamic> bodyOf(String pathSuffix) =>
      Map<String, dynamic>.from(api.lastRequestTo(pathSuffix).data as Map);

  group('account (F1)', () {
    final auth = AuthRemoteDataSourceImpl(dioConsumer: DioConsumer());

    test('confirm email sends the email with the code', () async {
      await auth.confirmEmail(email: ' a@b.co ', token: '123456');
      expect(bodyOf('api/users/confirm-email'), {
        'email': 'a@b.co',
        'token': '123456',
      });
    });

    test('delete account sends the current password in the body', () async {
      await auth.deleteAccount(currentPassword: 'Secret123');
      final request = api.lastRequestTo('api/users/me');
      expect(request.method, 'DELETE');
      expect(request.data, {'currentPassword': 'Secret123'});
    });

    test('delete account without a password sends an empty body', () async {
      await auth.deleteAccount(currentPassword: '');
      expect(api.lastRequestTo('api/users/me').data, isEmpty);
    });

    test('an email change carries the current password', () {
      expect(
        const UpdateProfileRequest(
          email: 'new@b.co',
          currentPassword: 'pw',
        ).toJson(),
        {'email': 'new@b.co', 'currentPassword': 'pw'},
      );
      // No email change: the password is not sent.
      expect(
        const UpdateProfileRequest(name: 'N', currentPassword: 'pw').toJson(),
        {'name': 'N'},
      );
    });

    test(
      'change password stores the new token from data.token and uses it',
      () async {
        api.handler = (_) => FakeReply.json(200, {
          'status': 'success',
          'data': {
            'message': 'Password changed successfully',
            'token': 'new-jwt',
          },
        });

        await sl<AuthRepository>().changePassword('OldPass1', 'NewPass12');

        expect(await sl<SessionTokenStore>().getToken(), 'new-jwt');
        // Remembered session: the new token is what survives a restart.
        final afterRestart = AuthLocalDataSourceImpl(
          secureStorageService: sl<SecureStorageService>(),
        );
        expect(await afterRestart.getToken(), 'new-jwt');
      },
    );

    test('change password without a token keeps the current one', () async {
      api.handler = (_) => FakeReply.json(200, {
        'status': 'success',
        'data': {'message': 'Password changed successfully'},
      });

      await sl<AuthRepository>().changePassword('OldPass1', 'NewPass12');

      expect(await sl<SessionTokenStore>().getToken(), 'test-jwt');
    });

    test('a refused deletion (open orders) keeps the session', () async {
      api.handler = (_) => FakeReply.json(409, {
        'status': 'error',
        'message':
            'Please wait until your open orders are delivered or cancelled before deleting your account.',
      });

      await expectLater(
        sl<AuthRepository>().deleteAccount(currentPassword: 'pw'),
        throwsA(
          predicate(
            (error) => error.toString().contains(
              'لا يمكن حذف حسابك قبل توصيل طلباتك المفتوحة أو إلغائها.',
            ),
          ),
        ),
      );
      expect(await sl<SessionTokenStore>().getToken(), 'test-jwt');
    });
  });

  group('orders (F2)', () {
    test('customer cancel is POST /orders/:id/cancel', () async {
      api.handler = (_) => FakeReply.json(200, {
        'status': 'success',
        'message': 'Order cancelled successfully and inventory restored.',
        'data': {
          'id': 'order-1',
          'currentStatus': 'CANCELLED',
          'paymentStatus': 'PENDING',
          'paymentMethod': 'COD',
          'totalAmount': '53.50',
        },
      });

      final order = await sl<OrdersRepository>().cancelOrder('order-1');

      final request = api.lastRequestTo('api/orders/order-1/cancel');
      expect(request.method, 'POST');
      expect(order.status, 'CANCELLED');
      expect(
        api.requests.where((r) => r.path.contains('payments/cancel')),
        isEmpty,
      );
    });

    test('a shipped order cannot be cancelled: readable 409', () async {
      api.handler = (_) => FakeReply.json(409, {
        'status': 'error',
        'message': 'You cannot cancel this order after it has shipped.',
      });

      await expectLater(
        sl<OrdersRepository>().cancelOrder('order-1'),
        throwsA(
          predicate(
            (error) =>
                error.toString().contains('لا يمكن إلغاء الطلب بعد شحنه.'),
          ),
        ),
      );
    });

    test('only PLACED and PROCESSING orders offer a cancel', () {
      OrderModel order(String status, [String payment = 'PENDING']) =>
          OrderModel.fromJson({
            'id': 'o',
            'currentStatus': status,
            'paymentStatus': payment,
            'paymentMethod': 'COD',
          });

      expect(order('PLACED').canBeCancelledByCustomer, isTrue);
      expect(order('PROCESSING').canBeCancelledByCustomer, isTrue);
      expect(order('PARTIALLY_SHIPPED').canBeCancelledByCustomer, isFalse);
      expect(order('SHIPPED').canBeCancelledByCustomer, isFalse);
      expect(order('DELIVERED').canBeCancelledByCustomer, isFalse);
      expect(order('CANCELLED').canBeCancelledByCustomer, isFalse);
      expect(order('PLACED', 'FAILED').canBeCancelledByCustomer, isFalse);
    });
  });

  group('cart coupon (F3)', () {
    test('GET /carts reports why a saved coupon no longer applies', () {
      final cart = CartDataModel.fromJson({
        'status': 'success',
        'data': {
          'cartId': 'c1',
          'cartTotal': 50,
          'items': [],
          'appliedCoupon': null,
          'discountAmount': 0,
          'finalTotal': 50,
          'couponError': 'This coupon has expired',
        },
      });
      expect(cart.appliedCouponCode, isNull);
      expect(cart.couponDiscount, 0);
      expect(cart.couponError, 'This coupon has expired');
    });

    test('remove coupon is DELETE /carts/coupon', () async {
      await sl<CartRepository>().removeCoupon();
      final request = api.lastRequestTo('api/carts/coupon');
      expect(request.method, 'DELETE');
    });

    test('the per-account coupon limit is readable', () async {
      api.handler = (_) => FakeReply.json(400, {
        'status': 'error',
        'message':
            'This coupon has reached its maximum usage limit for your account.',
      });

      await expectLater(
        sl<CartRepository>().applyCoupon('SAVE10'),
        throwsA(
          predicate(
            (error) => error.toString().contains(
              'استخدمت هذا الكوبون الحد الأقصى المسموح لحسابك.',
            ),
          ),
        ),
      );
    });
  });

  group('saved addresses (/api/addresses)', () {
    SavedAddressesRepository repository() => sl<SavedAddressesRepository>();

    test(
      'lists the server addresses and keeps the local phone and pin',
      () async {
        await SavedAddressesLocalDataSource.saveAll([
          _localAddress.copyWith(id: _uuid),
        ]);
        api.routes({
          'GET api/addresses': FakeReply.json(200, {
            'status': 'success',
            'data': [
              _addressRow(_uuid, name: 'Office'),
              _addressRow(_uuid2, name: 'Parents', isDefault: false),
            ],
          }),
        });

        final addresses = await repository().load();

        expect(addresses.map((a) => a.id), [_uuid, _uuid2]);
        expect(addresses.first.label, 'Office');
        expect(addresses.first.phone, '0791234567');
        expect(addresses.first.hasLocation, isTrue);
        expect(addresses.first.isDefault, isTrue);
        expect(addresses.last.hasLocation, isFalse);
        // Cached for screens that read synchronously and for offline use.
        expect(SavedAddressesLocalDataSource.load().length, 2);
      },
    );

    test('uploads addresses saved only on this device', () async {
      await SavedAddressesLocalDataSource.saveAll([_localAddress]);
      api.routes({
        'POST api/addresses': FakeReply.json(201, {
          'status': 'success',
          'data': _addressRow(_uuid, name: 'Office'),
        }),
        'GET api/addresses': FakeReply.json(200, {
          'status': 'success',
          'data': [_addressRow(_uuid, name: 'Office')],
        }),
      });

      final addresses = await repository().load();

      final post = api.requests.singleWhere((r) => r.method == 'POST');
      expect(post.path, 'api/addresses');
      final created = Map<String, dynamic>.from(post.data as Map);
      expect(created, {
        'name': 'Office',
        'streetAddress': 'Wasfi Al Tal St',
        'city': 'Amman',
        'state': 'Amman',
        'postalCode': SavedAddressModel.defaultPostalCode,
        'country': 'Jordan',
        'isDefaultShipping': true,
      });
      expect(addresses.single.id, _uuid);
      expect(addresses.single.phone, '0791234567');
      expect(addresses.single.latitude, 31.98);
    });

    test('edits, sets default and deletes by server id', () async {
      final saved = _localAddress.copyWith(id: _uuid);
      await SavedAddressesLocalDataSource.saveAll([saved]);
      api.routes({
        'PATCH api/addresses/$_uuid': FakeReply.json(200, {
          'status': 'success',
          'data': _addressRow(_uuid, name: 'Work'),
        }),
        'DELETE api/addresses/$_uuid': FakeReply.json(200, {
          'status': 'success',
          'message': 'Address deleted successfully',
        }),
      });

      await repository().save(saved.copyWith(label: 'Work'));
      expect(api.lastRequestTo('api/addresses/$_uuid').method, 'PATCH');
      expect(bodyOf('api/addresses/$_uuid')['name'], 'Work');

      await repository().setDefault(_uuid);
      expect(bodyOf('api/addresses/$_uuid'), {'isDefaultShipping': true});

      await repository().delete(_uuid);
      expect(api.lastRequestTo('api/addresses/$_uuid').method, 'DELETE');
      expect(SavedAddressesLocalDataSource.load(), isEmpty);
    });

    test('offline: the cached list is used and nothing is lost', () async {
      await SavedAddressesLocalDataSource.saveAll([_localAddress]);
      api.handler = (_) => FakeReply.json(503, {'message': 'down'});

      await expectLater(repository().load(), throwsA(isA<Exception>()));
      final cached = await repository().loadOrCached();

      expect(cached.single.id, _localAddress.id);
    });

    test(
      'logout clears the cached addresses (the server keeps them)',
      () async {
        await SavedAddressesLocalDataSource.saveAll([_localAddress]);
        await sl<AuthRepository>().logout();
        expect(CacheHelper.getString(CacheKeys.savedAddresses), isNull);
      },
    );

    test('checkout never sends blank address parts (min 2 chars)', () {
      final payload = _localAddress
          .copyWith(state: '', country: ' ')
          .toCheckoutPayload();
      expect(payload['postalCode'], SavedAddressModel.defaultPostalCode);
      expect(payload['state'], 'Amman');
      expect(payload['country'], 'Jordan');
    });
  });
}
