import 'package:busta/core/utils/app_strings.dart';
import 'package:busta/features/auth/data/datasources/google_sign_in_diagnostics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  group('GoogleSignInDiagnostics', () {
    test('recognizes Credential Manager account reauthentication failures', () {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
        description: '[16] Account reauth failed.',
      );

      expect(GoogleSignInDiagnostics.isAccountReauthFailure(error), isTrue);
      // APP-2: the customer sees a plain message in the app language; the SHA-1 hint is debug-log only.
      expect(
        GoogleSignInDiagnostics.messageFor(error),
        '${appStrings().googleSignInFailed} (G-reauth)',
      );
    });

    test('does not classify ordinary user cancellation as reauth failure', () {
      const error = GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
        description: 'User canceled the sign-in flow.',
      );

      expect(GoogleSignInDiagnostics.isAccountReauthFailure(error), isFalse);
      expect(
        GoogleSignInDiagnostics.messageFor(error),
        appStrings().googleSignInCancelled,
      );
    });

    test(
      'other Google sign-in failures show the general message, not the technical one',
      () {
        const error = GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description: 'serverClientId is missing.',
        );

        expect(GoogleSignInDiagnostics.isAccountReauthFailure(error), isFalse);
        expect(
          GoogleSignInDiagnostics.messageFor(error),
          '${appStrings().googleSignInFailed} (G-clientConfigurationError)',
        );
      },
    );

    test('gives every other failure a code naming the step', () {
      expect(
        GoogleSignInDiagnostics.codeFor(
          FirebaseException(plugin: 'auth', code: 'network-request-failed'),
        ),
        'F-network-request-failed',
      );
      expect(
        GoogleSignInDiagnostics.codeFor(
          PlatformException(code: 'google_sign_in'),
        ),
        'P-google_sign_in',
      );
    });
  });
}
