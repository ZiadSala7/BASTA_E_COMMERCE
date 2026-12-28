import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/utils/app_strings.dart';

abstract final class GoogleSignInDiagnostics {
  static bool isAccountReauthFailure(GoogleSignInException error) {
    final description = (error.description ?? '').toLowerCase();
    return error.code == GoogleSignInExceptionCode.canceled &&
        description.contains('account reauth failed');
  }

  /// What the customer sees, in the app's language (APP-2). The technical
  /// reason (package name / SHA-1, Google's own description) only goes to
  /// the debug log. The message ends with a short code, so a screenshot from
  /// a released build is enough to tell which step failed.
  static String messageFor(GoogleSignInException error) {
    final strings = appStrings();
    if (error.code == GoogleSignInExceptionCode.canceled &&
        !isAccountReauthFailure(error)) {
      return strings.googleSignInCancelled;
    }
    if (isAccountReauthFailure(error)) {
      log(
        'Google could not authenticate this app. Verify the Android package '
        'name and signing SHA-1 in Firebase.',
      );
    }
    return failedMessage(
      isAccountReauthFailure(error) ? 'G-reauth' : 'G-${error.code.name}',
    );
  }

  /// Any other failure of the Google/Firebase step, in the app's language.
  static String failedMessage(String code) =>
      '${appStrings().googleSignInFailed} ($code)';

  /// The code of a failure that is not a [GoogleSignInException]. On iOS a
  /// missing client ID or URL scheme arrives as a [PlatformException].
  static String codeFor(Object error) => switch (error) {
    FirebaseException(:final code) => 'F-$code',
    PlatformException(:final code) => 'P-$code',
    _ => 'X-${error.runtimeType}',
  };

  static void log(String message, [Map<String, Object?>? data]) {
    if (!kDebugMode) return;
    debugPrint('[GoogleSignIn] $message');
    if (data != null) {
      debugPrint('[GoogleSignIn] $data');
    }
  }

  static Future<void> logInstalledAndroidSigningInfo() async {
    try {
      final signingInfo = await const MethodChannel(
        'busta/debug_signing',
      ).invokeMapMethod<String, Object?>('getSigningInfo');
      if (signingInfo == null) {
        log('Installed Android signing information was unavailable');
        return;
      }

      log('Installed Android app signing certificate', signingInfo);
    } on PlatformException catch (error) {
      log('Could not read installed Android signing certificate', {
        'code': error.code,
        'message': error.message,
      });
    } catch (error, stackTrace) {
      log('Unexpected error reading Android signing certificate', {
        'errorType': error.runtimeType.toString(),
        'error': error.toString(),
        'stackTrace': stackTrace.toString(),
      });
    }
  }
}
