// Session lifecycle: expiry (401), logout, account deletion. Runs the real
// repository, interceptor, controllers and storage on a fake network.
import 'package:busta/core/api/api_interceptors.dart';
import 'package:busta/core/api/dio_helper.dart';
import 'package:busta/core/auth/session_token_store.dart';
import 'package:busta/core/cache/cache_helper.dart';
import 'package:busta/core/cache/cache_keys.dart';
import 'package:busta/core/di/service_locator.dart';
import 'package:busta/core/utils/app_router.dart';
import 'package:busta/features/auth/domain/repositories/auth_repository.dart';
import 'package:busta/features/cart/domain/services/cart_badge_controller.dart';
import 'package:busta/features/favorites/domain/services/favorites_controller.dart';
import 'package:busta/features/home/data/datasources/home_catalog_remote_datasource.dart';
import 'package:busta/features/notifications/domain/services/notifications_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeApi api;
  late ApiInterceptors interceptor;

  setUp(() async {
    api = await setUpTestApp();
    await CacheHelper.setString(CacheKeys.savedAddresses, '[{"id":"a1"}]');
    sl<CartBadgeController>().setCount(3);
    sl<NotificationsController>().setUnreadCount(4);
    interceptor = ApiInterceptors();
    DioHelper.dio.interceptors.add(interceptor);
  });

  tearDown(() => DioHelper.dio.interceptors.remove(interceptor));

  Future<String?> token() => sl<SessionTokenStore>().getToken();

  void expectUserDataWiped() {
    expect(CacheHelper.getString(CacheKeys.savedAddresses), isNull);
    expect(sl<CartBadgeController>().itemCount, 0);
    expect(sl<NotificationsController>().unreadCount, 0);
    expect(sl<FavoritesController>().favoriteProductIds, isEmpty);
    expect(sl<FakeMessaging>().deletedTokens, 1);
  }

  group('expired session (401 on an authenticated call)', () {
    test('clears token and user data, then goes to login', () async {
      api.handler = (_) => FakeReply.json(401, {'message': 'jwt expired'});

      await expectLater(
        sl<HomeCatalogRemoteDataSource>().getCategories(),
        throwsException,
      );

      expect(await token(), isNull);
      expectUserDataWiped();
      expect(
        sl<GoRouter>().routeInformationProvider.value.uri.path,
        AppRoutes.login,
      );
    });

    test('wrong password on login is not treated as expiry', () async {
      api.handler = (_) => FakeReply.json(401, {'message': 'Invalid'});

      await expectLater(
        DioHelper.dio.post('api/users/login', data: {}),
        throwsA(isA<DioException>()),
      );

      expect(await token(), 'test-jwt');
      expect(CacheHelper.getString(CacheKeys.savedAddresses), isNotNull);
    });
  });

  group('logout', () {
    test('ends the token on the server (U7) and wipes the session', () async {
      await sl<AuthRepository>().logout();

      expect(await token(), isNull);
      expectUserDataWiped();
      expect(api.requests.where((r) => r.path.contains('users/logout')), hasLength(1));
    });
  });

  group('delete account', () {
    test('success wipes the session', () async {
      api.handler = (_) => FakeReply.json(200, {'status': 'success'});

      await sl<AuthRepository>().deleteAccount();

      expect(await token(), isNull);
      expectUserDataWiped();
    });

    test('server failure keeps the user signed in and reports it', () async {
      api.handler = (_) => FakeReply.json(500, {'message': 'boom'});

      await expectLater(
        sl<AuthRepository>().deleteAccount(),
        throwsA(isA<Exception>()),
      );

      expect(await token(), 'test-jwt');
      expect(CacheHelper.getString(CacheKeys.savedAddresses), isNotNull);
    });
  });

  group('favorites controller', () {
    test('refresh never throws; keeps the error for the UI', () async {
      api.handler = (_) => FakeReply.json(500, {'message': 'down'});
      final favorites = sl<FavoritesController>();

      await favorites.refresh();

      expect(favorites.lastError, isA<Exception>());
      expect(favorites.isRefreshing, isFalse);
    });

    test('a successful refresh clears the previous error', () async {
      final favorites = sl<FavoritesController>();
      api.handler = (_) => FakeReply.json(500, {});
      await favorites.refresh();
      api.handler = (_) => FakeReply.json(200, {
        'status': 'success',
        'data': [
          {
            'productId': 'p1',
            'product': {'id': 'p1', 'name': 'X'},
          },
        ],
      });

      await favorites.refresh();

      expect(favorites.lastError, isNull);
      expect(favorites.favoriteProductIds, {'p1'});
    });
  });
}
