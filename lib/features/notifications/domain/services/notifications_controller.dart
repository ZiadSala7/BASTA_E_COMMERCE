import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/cache/cache_helper.dart';
import '../../../../core/cache/cache_keys.dart';
import '../../../../core/notifications/notification_navigator.dart';
import '../repositories/notifications_repository.dart';

class NotificationsController extends ChangeNotifier {
  final NotificationsRepository _repository;
  final FirebaseMessaging _messaging;

  NotificationsController(this._repository, {FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  int _unreadCount = 0;
  bool _isRefreshing = false;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  /// The OS permission prompt is shown at most once per install, even across
  /// logout/login and app restarts (persisted under
  /// [CacheKeys.notificationPermissionRequested]); later checks read the
  /// current status without prompting.
  bool _permissionRequested = false;

  /// Bumped on every logout. Async work started for an earlier session checks
  /// it after each await and stops, so nothing is sent or subscribed on behalf
  /// of a user who already signed out.
  int _session = 0;

  /// Token registration for the signed-in user; cleared on logout so the next
  /// login sends its token again. Revisiting home does not repeat it.
  Future<bool>? _pushRegistration;

  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  Future<void> refreshUnreadCount() async {
    if (_isRefreshing) return;

    _isRefreshing = true;
    final session = _session;
    try {
      final count = await _repository.getUnreadCount();
      if (session == _session) setUnreadCount(count);
    } catch (_) {
      // Keep the previous badge value when the refresh fails.
    } finally {
      _isRefreshing = false;
    }
  }

  void setUnreadCount(int count) {
    final safeCount = count < 0 ? 0 : count;
    if (_unreadCount == safeCount) return;

    _unreadCount = safeCount;
    notifyListeners();
  }

  void decrementUnread() {
    setUnreadCount(_unreadCount - 1);
  }

  /// Unbinds this device from the signed-out user: stops re-registering the
  /// push token and deletes it, so their notifications stop arriving here.
  Future<void> resetForLogout() async {
    _session++;
    final refreshSubscription = _tokenRefreshSubscription;
    _tokenRefreshSubscription = null;
    _pushRegistration = null;
    await refreshSubscription?.cancel();
    setUnreadCount(0);
    try {
      await _messaging.deleteToken();
    } catch (_) {
      // Logout must complete even when Firebase is unreachable.
    }
  }

  /// Called when the signed-in home opens. This is the only place the app
  /// asks for notification permission: never at launch or during onboarding.
  Future<void> setupAfterLogin({String? role}) async {
    if (role != null && role.toUpperCase() != 'CUSTOMER') return;

    final session = _session;
    await refreshUnreadCount();
    if (session != _session) return; // Signed out meanwhile.

    final registration = _pushRegistration ??= _registerFcmToken();
    if (!await registration && identical(_pushRegistration, registration)) {
      _pushRegistration = null; // Failed: retry on the next home visit.
    }
    if (session != _session) return;
    _listenForPushEvents();
    await checkInitialMessage();
  }

  /// On Android 13+ this also asks for POST_NOTIFICATIONS, so no second
  /// request through flutter_local_notifications is needed.
  Future<NotificationSettings> _notificationSettings() async {
    if (_permissionRequested ||
        CacheHelper.getBool(CacheKeys.notificationPermissionRequested) ==
            true) {
      _permissionRequested = true;
      return _messaging.getNotificationSettings();
    }
    _permissionRequested = true;
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    try {
      await CacheHelper.setBool(
        CacheKeys.notificationPermissionRequested,
        true,
      );
    } catch (_) {
      // Storage unavailable: still asked only once for this run.
    }
    return settings;
  }

  /// Returns false only when registration failed and is worth retrying.
  /// A registration overtaken by logout returns true without sending the
  /// token or subscribing; the next login starts a fresh one.
  Future<bool> _registerFcmToken() async {
    final session = _session;
    bool stale() => session != _session;

    try {
      final settings = await _notificationSettings();
      if (stale()) return true;

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return true;
      }

      final token = await _messaging.getToken();
      if (stale()) return true;
      if (token != null && token.isNotEmpty) {
        await _repository.updateFcmToken(token);
        if (stale()) return true;
      }

      // Swap synchronously so concurrent sessions never leave two listeners.
      final previous = _tokenRefreshSubscription;
      _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((token) {
        if (token.isNotEmpty && !stale()) {
          _repository.updateFcmToken(token).catchError((_) {});
        }
      });
      if (previous != null) unawaited(previous.cancel());
      return true;
    } catch (_) {
      // Push registration should not block login.
      return false;
    }
  }

  void _listenForPushEvents() {
    _foregroundSubscription ??= FirebaseMessaging.onMessage.listen((_) {
      refreshUnreadCount();
    });

    _openedAppSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      refreshUnreadCount();
      _navigateFromMessage(message);
    });
  }

  /// Handles a notification that launched the app from a terminated state.
  Future<void> checkInitialMessage() async {
    try {
      final message = await _messaging.getInitialMessage();
      if (message != null) {
        _navigateFromMessage(message);
      }
    } catch (_) {}
  }

  void _navigateFromMessage(RemoteMessage message) {
    if (message.data.isEmpty) return;
    NotificationNavigator.handleNotificationTap(message.data);
  }

  @override
  void dispose() {
    _tokenRefreshSubscription?.cancel();
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    super.dispose();
  }
}
