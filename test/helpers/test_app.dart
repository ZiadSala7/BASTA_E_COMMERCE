import 'dart:async';
import 'dart:io';

import 'package:busta/core/theme/app_theme.dart';
import 'package:busta/core/cache/cache_helper.dart';
import 'package:busta/core/di/service_locator.dart';
import 'package:busta/features/auth/data/datasources/firebase_social_auth_datasource.dart';
import 'package:busta/features/notifications/domain/services/notifications_controller.dart';
import 'package:busta/l10n/app_localizations.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

class FakeSocialAuth implements FirebaseSocialAuthDataSource {
  @override
  Future<String> getGoogleFirebaseIdToken() async => 'fake-id-token';

  @override
  Future<void> signOut() async {}
}

/// Stands in for Firebase Messaging, which needs a native Firebase app.
class FakeMessaging implements FirebaseMessaging {
  int deletedTokens = 0;

  /// How many times the OS permission prompt would have been shown.
  int permissionRequests = 0;

  /// What the user answers / the device currently allows.
  AuthorizationStatus status = AuthorizationStatus.authorized;

  NotificationSettings get _settings => NotificationSettings(
    alert: AppleNotificationSetting.enabled,
    announcement: AppleNotificationSetting.disabled,
    authorizationStatus: status,
    badge: AppleNotificationSetting.enabled,
    carPlay: AppleNotificationSetting.disabled,
    lockScreen: AppleNotificationSetting.enabled,
    notificationCenter: AppleNotificationSetting.enabled,
    showPreviews: AppleShowPreviewSetting.always,
    timeSensitive: AppleNotificationSetting.disabled,
    criticalAlert: AppleNotificationSetting.disabled,
    sound: AppleNotificationSetting.enabled,
    providesAppNotificationSettings: AppleNotificationSetting.disabled,
  );

  @override
  Future<NotificationSettings> requestPermission({
    bool alert = true,
    bool announcement = false,
    bool badge = true,
    bool carPlay = false,
    bool criticalAlert = false,
    bool provisional = false,
    bool sound = true,
    bool providesAppNotificationSettings = false,
  }) async {
    permissionRequests++;
    return _settings;
  }

  @override
  Future<NotificationSettings> getNotificationSettings() async => _settings;

  @override
  Future<void> deleteToken() async => deletedTokens++;

  /// When set, [getToken] waits for it, so a test can act (e.g. log out)
  /// while the token is still being fetched.
  Completer<String?>? tokenGate;

  /// How many times [getToken] was called.
  int tokenRequests = 0;

  @override
  Future<String?> getToken({
    String? vapidKey,
    String? serviceWorkerScriptPath,
  }) async {
    tokenRequests++;
    final gate = tokenGate;
    if (gate != null) return gate.future;
    return 'fake-fcm-token';
  }

  final List<StreamController<String>> _refreshStreams = [];

  /// `onTokenRefresh` listeners that are still subscribed.
  int activeRefreshListeners = 0;

  @override
  Stream<String> get onTokenRefresh {
    final controller = StreamController<String>(
      onListen: () => activeRefreshListeners++,
      onCancel: () => activeRefreshListeners--,
    );
    _refreshStreams.add(controller);
    return controller.stream;
  }

  /// Simulates Firebase rotating the token: every live listener gets it.
  void emitTokenRefresh(String token) {
    for (final controller in _refreshStreams) {
      if (controller.hasListener) controller.add(token);
    }
  }

  @override
  Future<RemoteMessage?> getInitialMessage() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('FakeMessaging.${invocation.memberName}');
}

/// Boots the app's real dependency graph (repositories, use cases,
/// controllers) on top of a fake network, mock storage and fake Firebase.
Future<FakeApi> setUpTestApp({bool signedIn = true}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues(
    signedIn ? {'jwt_token': 'test-jwt'} : {},
  );
  await CacheHelper.init();
  GoogleFonts.config.allowRuntimeFetching = false;

  await sl.reset();
  sl.registerLazySingleton<FirebaseSocialAuthDataSource>(FakeSocialAuth.new);
  final messaging = FakeMessaging();
  sl.registerSingleton<FakeMessaging>(messaging);
  sl.registerLazySingleton<NotificationsController>(
    () => NotificationsController(sl(), messaging: messaging),
  );
  setupServiceLocator();
  return FakeApi.install();
}

/// A common Android phone (logical pixels).
const Size phone = Size(360, 780);

/// iPhone SE (1st gen) class device, the smallest still in use.
const Size smallPhone = Size(320, 568);

/// Renders [page] inside a real GoRouter so `context.push` works; any other
/// route renders a marker text that tests can look for.
Future<GoRouter> pumpPage(
  WidgetTester tester,
  Widget page, {
  Locale locale = const Locale('ar'),
  Size screen = phone,
  // When set, the app's real light/dark theme is used (layout matrix tests).
  ThemeMode? themeMode,
  double textScale = 1.0,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = screen * 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, state) => Scaffold(body: Text('route:${state.uri.path}')),
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      locale: locale,
      theme: themeMode == null ? null : AppTheme.light(locale),
      darkTheme: themeMode == null ? null : AppTheme.dark(locale),
      themeMode: themeMode ?? ThemeMode.light,
      builder: textScale == 1.0
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  return router;
}

/// Lets futures and a few frames run without waiting for endless animations
/// (carousels, shimmer, progress spinners) to settle.
Future<void> settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Tears the tree down so carousel/autoplay timers do not outlive the test.
Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 5));
}

/// Fonts are fetched from the network at runtime by google_fonts, which is
/// disabled in tests; those load errors are expected noise, anything else
/// is a real failure and is rethrown.
Future<void> ignoringFontErrors(Future<void> Function() body) {
  final done = Completer<void>();
  runZonedGuarded(
    () => body().then(
      (_) {
        if (!done.isCompleted) done.complete();
      },
      onError: (Object error, StackTrace stack) {
        if (!done.isCompleted) done.completeError(error, stack);
      },
    ),
    (error, stack) {
      if (error.toString().contains('allowRuntimeFetching')) return;
      if (!done.isCompleted) done.completeError(error, stack);
    },
  );
  return done.future;
}

/// Tests normally draw every glyph as a full square, which makes Arabic text
/// several times wider than on a phone and invents overflows. Load the real
/// font files under the family names the app asks for, so layout checks
/// measure what users see. Cairo and Space Mono come from the same files the
/// app bundles for google_fonts (assets/google_fonts), one per weight.
Future<void> loadRealFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  const googleFonts = 'assets/google_fonts';
  const regular = '$googleFonts/Cairo-Regular.ttf';
  final bundled = <String, String>{
    // 200/300 are not bundled (the app never asks for them).
    'Cairo_200': regular,
    'Cairo_300': regular,
    'Cairo_regular': regular,
    'Cairo_500': '$googleFonts/Cairo-Medium.ttf',
    'Cairo_600': '$googleFonts/Cairo-SemiBold.ttf',
    'Cairo_700': '$googleFonts/Cairo-Bold.ttf',
    'Cairo_800': '$googleFonts/Cairo-ExtraBold.ttf',
    'Cairo_900': '$googleFonts/Cairo-Black.ttf',
    'Cairo_1000': '$googleFonts/Cairo-Black.ttf',
    'SpaceMono_regular': '$googleFonts/SpaceMono-Regular.ttf',
    'SpaceMono_700': '$googleFonts/SpaceMono-Bold.ttf',
  };
  for (final entry in bundled.entries) {
    await load(entry.key, [entry.value]);
  }
  await load('NotoSansArabic', [
    'assets/fonts/NotoSansArabic-Regular.ttf',
    'assets/fonts/NotoSansArabic-Medium.ttf',
    'assets/fonts/NotoSansArabic-Bold.ttf',
  ]);
  await load('Montserrat', [
    'assets/fonts/Montserrat-Regular.ttf',
    'assets/fonts/Montserrat-Medium.ttf',
    'assets/fonts/Montserrat-ExtraBold.ttf',
  ]);
  // Default Material text (Roboto) falls back to the Arabic font as well.
  await load('Roboto', ['assets/fonts/NotoSansArabic-Regular.ttf']);
}
