import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';

import '../auth/session_cleanup.dart';
import '../auth/session_token_store.dart';
import '../di/service_locator.dart';
import '../utils/app_router.dart';
import 'endpoints.dart';

class ApiInterceptors extends Interceptor {
  /// Auth calls answer 401 for wrong credentials; that is not an expired session.
  static const List<String> _authPaths = [
    Endpoints.login,
    Endpoints.socialLogin,
    Endpoints.register,
    Endpoints.forgotPassword,
    Endpoints.resetPassword,
    Endpoints.confirmEmail,
    Endpoints.resendConfirmation,
    Endpoints.changePassword,
    // Logging out with an already-ended token is not an expired session.
    Endpoints.logout,
  ];

  bool _isHandlingExpiredSession = false;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (sl.isRegistered<SessionTokenStore>()) {
      final token = await sl<SessionTokenStore>().getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final sentToken = err.requestOptions.headers.containsKey('Authorization');
    if (err.response?.statusCode == 401 &&
        sentToken &&
        !_isAuthRequest(err.requestOptions.path)) {
      await _handleExpiredSession();
    }

    handler.next(err);
  }

  bool _isAuthRequest(String path) =>
      _authPaths.any((authPath) => path.endsWith(authPath));

  Future<void> _handleExpiredSession() async {
    if (_isHandlingExpiredSession) return;
    _isHandlingExpiredSession = true;
    try {
      if (sl.isRegistered<SessionTokenStore>()) {
        await sl<SessionTokenStore>().clearToken();
      }
      await clearUserSessionData();
      if (sl.isRegistered<GoRouter>()) {
        sl<GoRouter>().go(AppRoutes.login);
      }
    } catch (_) {
      // Navigation is best effort; the cleared token already ends the session.
    } finally {
      _isHandlingExpiredSession = false;
    }
  }
}
