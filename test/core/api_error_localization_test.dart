// F12: backend messages from the fix round (current password, open orders,
// rate limits, per-account coupon limit, validation) reach the customer in
// the app's language, never as raw "Validation failed".
import 'package:busta/core/api/api_error.dart';
import 'package:busta/core/cache/cache_helper.dart';
import 'package:busta/core/managers/language_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DioException _reply(int status, Object body) {
  final options = RequestOptions(path: 'api/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: status, data: body),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    await CacheHelper.saveLanguage(AppLanguage.arabic);
  });

  test('open orders block account deletion (409) in Arabic', () {
    final message = apiErrorMessage(
      _reply(409, {
        'status': 'error',
        'message':
            'Please wait until your open orders are delivered or cancelled before deleting your account.',
      }),
    );
    expect(message, 'لا يمكن حذف حسابك قبل توصيل طلباتك المفتوحة أو إلغائها.');
  });

  test('current password messages are translated', () {
    expect(
      localizedServerMessage(
        'Current password is required to delete your account.',
      ),
      'أدخل كلمة المرور الحالية لحذف حسابك.',
    );
    expect(
      localizedServerMessage(
        'Current password is required to change your email.',
      ),
      'أدخل كلمة المرور الحالية لتغيير بريدك الإلكتروني.',
    );
    expect(
      localizedServerMessage('Current password is incorrect.'),
      'كلمة المرور الحالية غير صحيحة.',
    );
  });

  test('the rate-limit body (429) is readable', () {
    expect(
      apiErrorMessage(
        _reply(429, {
          'status': 'error',
          'message': 'Too many attempts. Please try again later.',
        }),
      ),
      'محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.',
    );
  });

  test('a 429 without a body still has a message', () {
    expect(
      apiErrorMessage(_reply(429, 'Too many requests')),
      'طلبات كثيرة خلال وقت قصير. انتظر قليلاً ثم حاول مجدداً.',
    );
  });

  test('"Validation failed" shows the field reason instead', () {
    expect(
      apiErrorMessage(
        _reply(400, {
          'status': 'error',
          'message': 'Validation failed',
          'errors': [
            {
              'field': 'body.token',
              'message': 'OTP code must be exactly 6 digits',
            },
          ],
        }),
      ),
      'الرمز يجب أن يتكون من 6 أرقام.',
    );
  });

  test('the per-account coupon limit is not confused with the global one', () {
    expect(
      localizedServerMessage(
        'This coupon has reached its maximum usage limit for your account.',
      ),
      'استخدمت هذا الكوبون الحد الأقصى المسموح لحسابك.',
    );
    expect(
      localizedServerMessage('This coupon has reached its maximum usage limit'),
      'وصل هذا الكوبون إلى الحد الأقصى من الاستخدام.',
    );
  });

  test('the minimum spend keeps its amount', () {
    expect(
      localizedServerMessage(
        'You must spend at least 20.00 JOD on eligible items to use this coupon.',
      ),
      contains('20.00'),
    );
  });

  test('English keeps the server text; unknown text is unchanged', () async {
    await CacheHelper.saveLanguage(AppLanguage.english);
    expect(
      localizedServerMessage('Current password is incorrect.'),
      'Current password is incorrect.',
    );
    await CacheHelper.saveLanguage(AppLanguage.arabic);
    expect(localizedServerMessage('Something new'), 'Something new');
  });
}
