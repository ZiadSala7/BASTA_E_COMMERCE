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
    if (serverMessage != null) return localizedServerMessage(serverMessage);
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

  // Validation errors say "Validation failed"; the field message says why.
  if (data['message']?.toString().trim() == 'Validation failed') {
    final detail = _firstText(data['errors']);
    if (detail != null) return detail;
  }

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

/// Backend messages the customer can see, in Arabic (the API answers in
/// English). Unknown messages are returned unchanged.
const Map<String, String> _arabicServerMessages = {
  // Account (current password, open orders, codes, rate limits).
  'current password is required to delete your account':
      'أدخل كلمة المرور الحالية لحذف حسابك.',
  'current password is required to change your email':
      'أدخل كلمة المرور الحالية لتغيير بريدك الإلكتروني.',
  'current password is incorrect': 'كلمة المرور الحالية غير صحيحة.',
  'incorrect old password': 'كلمة المرور الحالية غير صحيحة.',
  'please wait until your open orders are delivered or cancelled before deleting your account':
      'لا يمكن حذف حسابك قبل توصيل طلباتك المفتوحة أو إلغائها.',
  'please contact support to close your store before deleting your account':
      'تواصل مع الدعم لإغلاق متجرك قبل حذف حسابك.',
  'administrator accounts can only be managed by a super admin':
      'لا يمكن حذف حساب مدير من التطبيق.',
  'too many attempts. please try again later':
      'محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.',
  'invalid or expired token': 'الرمز غير صحيح أو انتهت صلاحيته.',
  'invalid or expired verification token': 'الرمز غير صحيح أو انتهت صلاحيته.',
  'otp code must be exactly 6 digits': 'الرمز يجب أن يتكون من 6 أرقام.',
  'password must be at least 8 characters':
      'كلمة المرور يجب أن تكون 8 أحرف على الأقل.',
  'new password must be at least 8 characters':
      'كلمة المرور يجب أن تكون 8 أحرف على الأقل.',
  'password must be at most 72 characters':
      'كلمة المرور يجب ألا تزيد عن 72 حرفاً.',
  'new password must be at most 72 characters':
      'كلمة المرور يجب ألا تزيد عن 72 حرفاً.',
  'invalid email format': 'صيغة البريد الإلكتروني غير صحيحة.',
  'this email is already in use by another account':
      'هذا البريد الإلكتروني مستخدم في حساب آخر.',
  'your account has been deactivated. please contact support':
      'تم إيقاف حسابك. تواصل مع الدعم.',
  'if that email exists, a reset code has been sent':
      'إذا كان البريد الإلكتروني مسجلاً لدينا، فسيصلك رمز إعادة التعيين.',
  'if that email is registered and not yet verified, a new verification code has been sent':
      'إذا كان البريد الإلكتروني مسجلاً وغير مؤكد، فسيصلك رمز تحقق جديد.',
  'password reset successfully': 'تم تغيير كلمة المرور بنجاح.',
  'password changed successfully': 'تم تغيير كلمة المرور بنجاح.',
  'email confirmed successfully. your account is now active':
      'تم تأكيد البريد الإلكتروني وتفعيل حسابك.',
  'invalid email or password': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  'profile updated successfully': 'تم تحديث الملف الشخصي بنجاح.',
  'profile updated. please check your new email to verify the address before logging in again':
      'تم تحديث الملف الشخصي. أكّد بريدك الإلكتروني الجديد قبل تسجيل الدخول مرة أخرى.',
  // Reviews.
  'you have already reviewed this product. you cannot submit multiple reviews':
      'لقد قيّمت هذا المنتج من قبل، ولا يمكن إضافة أكثر من تقييم.',
  // Orders.
  'you cannot cancel this order after it has shipped':
      'لا يمكن إلغاء الطلب بعد شحنه.',
  'this order is already cancelled': 'هذا الطلب ملغى مسبقاً.',
  'order not found': 'الطلب غير موجود.',
  // Coupons (per-account limit before the general one: exact keys).
  'this coupon has reached its maximum usage limit for your account':
      'استخدمت هذا الكوبون الحد الأقصى المسموح لحسابك.',
  'this coupon has reached its maximum usage limit':
      'وصل هذا الكوبون إلى الحد الأقصى من الاستخدام.',
  'invalid coupon code': 'كود الكوبون غير صحيح.',
  'this coupon has expired': 'انتهت صلاحية هذا الكوبون.',
  'this coupon is not active yet': 'هذا الكوبون غير مفعّل بعد.',
  'this coupon is deactivated': 'هذا الكوبون متوقف.',
  'this coupon is not available for your account':
      'هذا الكوبون غير متاح لحسابك.',
  'this coupon does not apply to any products in your cart':
      'هذا الكوبون لا ينطبق على أي منتج في سلتك.',
  'cart is empty': 'السلة فارغة.',
  'coupon applied successfully!': 'تم تطبيق الكوبون بنجاح.',
  // Addresses.
  'address not found': 'العنوان غير موجود.',
  'street address is required': 'العنوان التفصيلي مطلوب.',
  'city is required': 'المدينة مطلوبة.',
  'state/region is required': 'المنطقة مطلوبة.',
  'postal code is required': 'الرمز البريدي مطلوب.',
};

// "Shipping is not available for the selected area: Cora. Please update
// your address." (also for a governorate that is switched off).
final RegExp _shippingUnavailablePattern = RegExp(
  r'^shipping is not available for the selected area: (.+?)\. please update your address\.?$',
  caseSensitive: false,
);

final RegExp _minimumSpendPattern = RegExp(
  r'^you must spend at least ([\d.]+) jod on eligible items to use this coupon\.?$',
);

/// [message] from the API in the app's language: known backend messages
/// are translated to Arabic, anything else is returned as is.
String localizedServerMessage(String message) {
  final text = message.trim();
  if (_isEnglish()) return text;

  final key = text.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  final arabic = _arabicServerMessages[key];
  if (arabic != null) return arabic;

  final area = _shippingUnavailablePattern.firstMatch(text);
  if (area != null) {
    final name = area.group(1);
    return 'التوصيل غير متاح حالياً إلى "$name". اختر محافظة أخرى أو عدّل العنوان.';
  }

  final minimum = _minimumSpendPattern.firstMatch(text.toLowerCase());
  if (minimum != null) {
    return 'يجب أن تكون قيمة المنتجات المشمولة ${minimum.group(1)} دينار على الأقل لاستخدام هذا الكوبون.';
  }
  return text;
}

bool _isEnglish() {
  try {
    return CacheHelper.getLanguage() == AppLanguage.english;
  } catch (_) {
    return false;
  }
}

String _t({required String ar, required String en}) {
  try {
    return CacheHelper.getLanguage() == AppLanguage.english ? en : ar;
  } catch (_) {
    // Preferences not ready (very early startup or tests): Arabic is default.
    return ar;
  }
}
