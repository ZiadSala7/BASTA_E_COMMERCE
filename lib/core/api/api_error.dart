import 'package:dio/dio.dart';

import '../cache/cache_helper.dart';
import '../managers/language_state.dart';

/// Turns any failed request into one short message a customer can act on,
/// in the app's language. Never returns Dio's internal text
/// ("RequestOptions.validateStatus ..."), an HTML error page, or a stack.
String apiErrorMessage(DioException error, {String? fallback}) {
  final status = error.response?.statusCode;

  // A server-provided reason is the most specific, except for 5xx where the
  // body is usually an internal detail or an HTML page from the proxy.
  if (status == null || status < 500) {
    final serverMessage = _serverMessage(error.response?.data);
    if (serverMessage != null) return serverMessage;
  }

  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return _t(
        ar: 'الخادم تأخر في الرد. حاول مرة أخرى.',
        en: 'The server took too long to respond. Please try again.',
      );
    case DioExceptionType.connectionError:
      return _t(
        ar: 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت.',
        en: 'Unable to reach the server. Check your internet connection.',
      );
    case DioExceptionType.badCertificate:
      return _t(
        ar: 'تعذر إنشاء اتصال آمن بالخادم.',
        en: 'A secure connection to the server could not be established.',
      );
    case DioExceptionType.cancel:
      return _t(ar: 'تم إلغاء الطلب.', en: 'The request was cancelled.');
    case DioExceptionType.badResponse:
    case DioExceptionType.unknown:
      break;
  }

  if (status != null) {
    if (status == 401) {
      return _t(
        ar: 'انتهت الجلسة. يرجى تسجيل الدخول مرة أخرى.',
        en: 'Your session has ended. Please log in again.',
      );
    }
    if (status == 403) {
      return _t(
        ar: 'ليست لديك صلاحية لتنفيذ هذا الإجراء.',
        en: 'You are not allowed to do this.',
      );
    }
    if (status == 404) {
      return _t(
        ar: 'العنصر المطلوب غير موجود.',
        en: 'The requested item was not found.',
      );
    }
    if (status == 429) {
      return _t(
        ar: 'طلبات كثيرة خلال وقت قصير. انتظر قليلاً ثم حاول مجدداً.',
        en: 'Too many requests. Please wait a moment and try again.',
      );
    }
    if (status >= 500) {
      return _t(
        ar: 'الخدمة غير متاحة حالياً. حاول مرة أخرى بعد قليل.',
        en: 'The service is temporarily unavailable. Please try again shortly.',
      );
    }
  }

  return fallback ?? unexpectedErrorMessage();
}

/// Generic message for failures that are not network errors (for example a
/// response the app could not read). Never includes the raw error text.
String unexpectedErrorMessage() => _t(
  ar: 'حدث خطأ غير متوقع. حاول مرة أخرى.',
  en: 'Something went wrong. Please try again.',
);

String? _serverMessage(Object? data) {
  if (data is! Map) return null;

  for (final key in const ['message', 'error', 'errors', 'msg']) {
    final text = _firstText(data[key]);
    if (text != null) return text;
  }
  return null;
}

String? _firstText(Object? value) {
  if (value == null) return null;
  if (value is List) {
    for (final item in value) {
      final text = _firstText(item);
      if (text != null) return text;
    }
    return null;
  }
  if (value is Map) {
    final direct = _firstText(value['message'] ?? value['msg']);
    if (direct != null) return direct;
    for (final item in value.values) {
      final text = _firstText(item);
      if (text != null) return text;
    }
    return null;
  }
  final text = value.toString().trim();
  if (text.isEmpty || text.startsWith('<')) return null;
  return text;
}

String _t({required String ar, required String en}) {
  try {
    return CacheHelper.getLanguage() == AppLanguage.english ? en : ar;
  } catch (_) {
    // Preferences not ready (very early startup or tests): Arabic is default.
    return ar;
  }
}
