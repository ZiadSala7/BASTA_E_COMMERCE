// Push registration belongs to one signed-in session: logging out while it
// is still running must not send the token or leave a refresh listener, and
// the OS permission prompt is remembered across app restarts.
import 'dart:async';

import 'package:busta/core/cache/cache_helper.dart';
import 'package:busta/core/cache/cache_keys.dart';
import 'package:busta/core/di/service_locator.dart';
import 'package:busta/features/auth/domain/repositories/auth_repository.dart';
import 'package:busta/features/notifications/domain/services/notifications_controller.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/test_app.dart';

void main() {
  late FakeApi api;

  FakeMessaging messaging() => sl<FakeMessaging>();
  List<Object?> uploadedTokens() => api.requests
      .where((r) => r.method == 'PATCH' && r.path == 'api/users/fcm-token')
      .map((r) => (r.data as Map)['fcmToken'])
      .toList();

  /// Starts a login whose getToken() hangs until the returned gate opens.
  Future<(Future<void>, Completer<String?>)> loginWithPendingToken(
    NotificationsController controller,
  ) async {
    final gate = messaging().tokenGate = Completer<String?>();
    final requestsBefore = messaging().tokenRequests;
    final setup = controller.setupAfterLogin();
    await pumpEventQueue();
    expect(messaging().tokenRequests, requestsBefore + 1);
    messaging().tokenGate = null;
    return (setup, gate);
  }

  setUp(() async {
    api = await setUpTestApp();
  });

  group('logout during token registration', () {
    test('logout while getToken is pending sends no token and leaves no '
        'refresh listener', () async {
      final controller = sl<NotificationsController>();

      final (setup, gate) = await loginWithPendingToken(controller);
      await sl<AuthRepository>().logout();
      gate.complete('late-token');
      await setup;
      await pumpEventQueue();

      expect(uploadedTokens(), isEmpty);
      expect(messaging().activeRefreshListeners, 0);

      messaging().emitTokenRefresh('rotated-token');
      await pumpEventQueue();
      expect(uploadedTokens(), isEmpty);
    });

    test('a stale registration finishing after the next login does not '
        'add a second listener or send the old token', () async {
      final controller = sl<NotificationsController>();

      final (firstSetup, firstGate) = await loginWithPendingToken(controller);
      await sl<AuthRepository>().logout();
      await controller.setupAfterLogin();
      firstGate.complete('stale-token');
      await firstSetup;
      await pumpEventQueue();

      expect(uploadedTokens(), ['fake-fcm-token']);
      expect(messaging().activeRefreshListeners, 1);
    });
  });

  test(
    'login / logout / login keeps exactly one refresh subscription',
    () async {
      final controller = sl<NotificationsController>();

      await controller.setupAfterLogin();
      expect(messaging().activeRefreshListeners, 1);

      await sl<AuthRepository>().logout();
      expect(messaging().activeRefreshListeners, 0);

      await controller.setupAfterLogin();
      await controller.setupAfterLogin(); // Revisiting home.
      expect(messaging().activeRefreshListeners, 1);

      messaging().emitTokenRefresh('rotated-token');
      await pumpEventQueue();
      expect(uploadedTokens(), [
        'fake-fcm-token',
        'fake-fcm-token',
        'rotated-token',
      ]);
    },
  );

  group('permission prompt across app restarts', () {
    test('a new controller (app restart) reads the status instead of '
        'prompting again', () async {
      await sl<NotificationsController>().setupAfterLogin();
      expect(messaging().permissionRequests, 1);
      expect(
        CacheHelper.getBool(CacheKeys.notificationPermissionRequested),
        isTrue,
      );

      final afterRestart = NotificationsController(
        sl(),
        messaging: messaging(),
      );
      await afterRestart.setupAfterLogin();

      expect(messaging().permissionRequests, 1);
      expect(uploadedTokens(), hasLength(2));
      afterRestart.dispose();
    });

    test('a denial is not re-prompted after a restart', () async {
      messaging().status = AuthorizationStatus.denied;
      await sl<NotificationsController>().setupAfterLogin();

      final afterRestart = NotificationsController(
        sl(),
        messaging: messaging(),
      );
      await afterRestart.setupAfterLogin();

      expect(messaging().permissionRequests, 1);
      expect(uploadedTokens(), isEmpty);
      afterRestart.dispose();
    });

    test('logout keeps the device-level "already asked" flag', () async {
      await sl<NotificationsController>().setupAfterLogin();
      await sl<AuthRepository>().logout();

      expect(
        CacheHelper.getBool(CacheKeys.notificationPermissionRequested),
        isTrue,
      );
    });
  });
}
