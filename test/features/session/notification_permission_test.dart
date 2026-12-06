// Notification permission is asked once, from the signed-in home, never at
// launch or during onboarding; every login still registers its FCM token.
import 'dart:io';

import 'package:busta/core/di/service_locator.dart';
import 'package:busta/features/auth/domain/repositories/auth_repository.dart';
import 'package:busta/features/main/presentation/pages/main_navigation_page.dart';
import 'package:busta/features/notifications/domain/services/notifications_controller.dart';
import 'package:busta/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

void main() {
  late FakeApi api;

  FakeMessaging messaging() => sl<FakeMessaging>();
  int tokenUploads() => api.requests
      .where((r) => r.method == 'PATCH' && r.path == 'api/users/fcm-token')
      .length;

  test('app launch no longer asks for notification permission', () {
    final source = File('lib/main.dart').readAsStringSync();

    expect(source, isNot(contains('requestPermission')));
  });

  testWidgets('onboarding (before login) does not ask', (tester) async {
    await ignoringFontErrors(() async {
      api = await setUpTestApp(signedIn: false);

      await pumpPage(tester, const OnboardingPage());
      await settle(tester);

      expect(messaging().permissionRequests, 0);
      expect(tokenUploads(), 0);
      await unmount(tester);
    });
  });

  testWidgets('first home visit asks once and sends the token; revisits '
      'do not ask again', (tester) async {
    await ignoringFontErrors(() async {
      api = await setUpTestApp();
      api.handler = (_) => FakeReply.json(200, emptyListBody());

      await pumpPage(tester, const MainNavigationPage());
      await settle(tester);

      expect(messaging().permissionRequests, 1);
      expect(tokenUploads(), 1);
      final patch = api.requests.lastWhere(
        (r) => r.path == 'api/users/fcm-token',
      );
      expect(patch.data, containsPair('fcmToken', 'fake-fcm-token'));

      await unmount(tester);
      await pumpPage(tester, const MainNavigationPage());
      await settle(tester);

      expect(messaging().permissionRequests, 1);
      expect(tokenUploads(), 1);
      await unmount(tester);
    });
  });

  group('controller', () {
    setUp(() async {
      api = await setUpTestApp();
    });

    test('logout then login on the same device sends the token again '
        'without a second prompt', () async {
      final controller = sl<NotificationsController>();

      await controller.setupAfterLogin();
      await sl<AuthRepository>().logout();
      await controller.setupAfterLogin();

      expect(messaging().deletedTokens, 1);
      expect(messaging().permissionRequests, 1);
      expect(tokenUploads(), 2);
    });

    test('denied permission sends no token and is not asked again', () async {
      messaging().status = AuthorizationStatus.denied;
      final controller = sl<NotificationsController>();

      await controller.setupAfterLogin();
      await controller.setupAfterLogin();

      expect(messaging().permissionRequests, 1);
      expect(tokenUploads(), 0);
    });

    test('a failed token upload is retried on the next home visit, '
        'without prompting again', () async {
      api.handler = (_) => FakeReply.json(500, {'message': 'down'});
      final controller = sl<NotificationsController>();

      await controller.setupAfterLogin();
      api.handler = (_) => FakeReply.json(200, {'status': 'success'});
      await controller.setupAfterLogin();

      expect(messaging().permissionRequests, 1);
      expect(tokenUploads(), 2);
    });

    test('non-customer roles are never prompted', () async {
      await sl<NotificationsController>().setupAfterLogin(role: 'VENDOR');

      expect(messaging().permissionRequests, 0);
      expect(tokenUploads(), 0);
    });
  });
}
