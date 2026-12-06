import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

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

  /// The OS permission prompt is shown at most once per app run, even across
  /// logout/login; later checks read the current status without prompting.
  bool _permissionRequested = false;

  /// Token registration for the signed-in user; cleared on logout so the next
  /// login sends its token again. Revisiting home does not repeat it.
  Future<bool>? _pushRegistration;

  int get unreadCount => _unreadCount;
  bool get hasUnread => _unreadCount > 0;

  Future<void> refreshUnreadCount() async {
    if (_isRefreshing) return;

    _isRefreshing = true;
    try {
      final count = await _repository.getUnreadCount();
      setUnreadCount(count);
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
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _pushRegistration = null;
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

    await refreshUnreadCount();
    final registration = _pushRegistration ??= _registerFcmToken();
    if (!await registration && identical(_pushRegistration, registration)) {
      _pushRegistration = null; // Failed: retry on the next home visit.
    }
    _listenForPushEvents();
    await checkInitialMessage();
  }

  /// On Android 13+ this also asks for POST_NOTIFICATIONS, so no second
  /// request through flutter_local_notifications is needed.
  Future<NotificationSettings> _notificationSettings() {
    if (_permissionRequested) return _messaging.getNotificationSettings();
    _permissionRequested = true;
    return _messaging.requestPermission(alert: true, badge: true, sound: true);
  }

  /// Returns false only when registration failed and is worth retrying.
  Future<bool> _registerFcmToken() async {
    try {
      final settings = await _notificationSettings();

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return true;
      }

      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _repository.updateFcmToken(token);
      }

      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = _messaging.onTokenRefresh.listen((token) {
        if (token.isNotEmpty) {
          _repository.updateFcmToken(token);
        }
      });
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
