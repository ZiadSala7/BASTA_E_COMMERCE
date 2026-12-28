import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the native setup Google sign-in needs. None of it is checked by the
/// compiler: when a value is missing the app builds, and sign-in then fails on
/// the customer's phone. Run before every release build.
void main() {
  String read(String path) => File(path).readAsStringSync();

  String? plistString(String plist, String key) => RegExp(
    '<key>$key</key>\\s*<string>([^<]*)</string>',
  ).firstMatch(plist)?.group(1);

  const clientIdSuffix = '.apps.googleusercontent.com';

  final serverClientId = RegExp(
    r"serverClientId\s*=\s*'([^']+)'",
  ).firstMatch(read('lib/main.dart'))!.group(1)!;

  group('iOS', () {
    final infoPlist = read('ios/Runner/Info.plist');
    final clientId = plistString(infoPlist, 'GIDClientID');

    test('Info.plist has the iOS client ID, from the same project', () {
      expect(clientId, isNotNull, reason: 'GIDClientID is missing');
      expect(clientId, endsWith(clientIdSuffix));
      expect(clientId, isNot(serverClientId));
      expect(clientId!.split('-').first, serverClientId.split('-').first);
    });

    test('Info.plist has the server client ID used in main.dart', () {
      expect(plistString(infoPlist, 'GIDServerClientID'), serverClientId);
    });

    test('Info.plist has the URL scheme that returns to the app', () {
      expect(clientId, isNotNull, reason: 'GIDClientID is missing');
      final id = clientId!.replaceFirst(clientIdSuffix, '');
      expect(infoPlist, contains('<key>CFBundleURLTypes</key>'));
      expect(
        infoPlist,
        contains('<string>com.googleusercontent.apps.$id</string>'),
      );
    });

    test('Xcode and Firebase use the same real bundle ID', () {
      final bundleIds = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
          .allMatches(read('ios/Runner.xcodeproj/project.pbxproj'))
          .map((match) => match.group(1)!)
          .where((id) => !id.endsWith('.RunnerTests'))
          .toSet();
      final firebaseBundleId = RegExp(
        r"FirebaseOptions ios = .*?iosBundleId: '([^']+)'",
        dotAll: true,
      ).firstMatch(read('lib/firebase_options.dart'))!.group(1)!;

      expect(bundleIds, {firebaseBundleId});
      expect(firebaseBundleId, isNot(startsWith('com.example')));
    });

    test('plist files end where the plist ends', () {
      for (final path in [
        'ios/Runner/Info.plist',
        'ios/Runner/Runner.entitlements',
      ]) {
        expect(read(path).trimRight(), endsWith('</plist>'), reason: path);
      }
    });
  });

  group('Android', () {
    final applicationId = RegExp(
      r'applicationId\s*=\s*"([^"]+)"',
    ).firstMatch(read('android/app/build.gradle.kts'))!.group(1)!;
    final services =
        jsonDecode(read('android/app/google-services.json'))
            as Map<String, dynamic>;
    final client = (services['client'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere(
          (client) =>
              client['client_info']['android_client_info']['package_name'] ==
              applicationId,
        );
    final oauthClients = (client['oauth_client'] as List)
        .cast<Map<String, dynamic>>();

    test('main.dart uses the web client ID of google-services.json', () {
      expect(
        oauthClients
            .where((client) => client['client_type'] == 3)
            .map((client) => client['client_id']),
        contains(serverClientId),
      );
    });

    test('the signing certificates we build with are registered', () {
      final hashes = oauthClients
          .where((client) => client['client_type'] == 1)
          .map((client) => client['android_info']['certificate_hash'])
          .toSet();

      expect(
        hashes,
        containsAll(<String>[
          'bd97adda264d67b86ff4a697ed6a32bb30e38c9b', // upload key
          '58f1534cef50d8873af789b2598af3f0975edc45', // debug key (test APKs)
          // Google Play re-signs the store build with its own keys.
          'd9f6b2951f537a0702b526b01e743a252f076b45', // Play, current
          '75cbc68962be2474dead78199cb5fbe8f3f35ed9', // Play, post-quantum
          'ecb1c47eefcf21f2ee0e1ef937a38addf44ee183', // Play, previous
        ]),
      );
    });
  });
}
