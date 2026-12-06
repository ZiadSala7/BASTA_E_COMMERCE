import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// The app ships Cairo and Space Mono under assets/google_fonts and turns
/// runtime fetching off, so every weight the app asks for must resolve to a
/// bundled file. A missing file makes google_fonts throw instead of silently
/// falling back to another font.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  const cairoWeights = [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
    FontWeight.w800,
    FontWeight.w900,
  ];

  test('every Cairo weight the app uses loads from bundled assets', () async {
    await expectLater(
      GoogleFonts.pendingFonts([
        GoogleFonts.cairo(),
        for (final weight in cairoWeights)
          GoogleFonts.cairo(fontWeight: weight),
      ]),
      completes,
    );
  });

  test('Space Mono regular and bold load from bundled assets', () async {
    await expectLater(
      GoogleFonts.pendingFonts([
        GoogleFonts.spaceMono(),
        GoogleFonts.spaceMono(fontWeight: FontWeight.w700),
        // The referral card asks for w800, which maps to the bold file.
        GoogleFonts.spaceMono(fontWeight: FontWeight.w800),
      ]),
      completes,
    );
  });

  test('bundled files are real TrueType fonts with an OFL licence', () {
    const files = [
      'Cairo-Regular',
      'Cairo-Medium',
      'Cairo-SemiBold',
      'Cairo-Bold',
      'Cairo-ExtraBold',
      'Cairo-Black',
      'SpaceMono-Regular',
      'SpaceMono-Bold',
    ];
    for (final name in files) {
      final bytes = File('assets/google_fonts/$name.ttf').readAsBytesSync();
      expect(bytes.take(4), [0x00, 0x01, 0x00, 0x00], reason: name);
    }
    final licence = File('assets/google_fonts/OFL.txt').readAsStringSync();
    expect(licence, contains('SIL Open Font License, Version 1.1'));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- assets/google_fonts/'),
    );
  });
}
