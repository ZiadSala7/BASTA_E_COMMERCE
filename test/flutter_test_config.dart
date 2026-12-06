// Runs once per test file, before its tests.
//
// The app bundles Cairo and Space Mono under assets/google_fonts and turns
// runtime fetching off. google_fonts loads those files asynchronously; if a
// load finishes after a widget test has torn its tree down, Flutter reports
// "an animation is still running" (a system-fonts relayout callback). Loading
// every weight up front means no font load can land mid-test.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  // Only the bundled weights: Cairo 400-900, Space Mono 400/700.
  await GoogleFonts.pendingFonts([
    for (final weight in FontWeight.values.where((w) => w.value >= 400))
      GoogleFonts.cairo(fontWeight: weight),
    GoogleFonts.spaceMono(),
    GoogleFonts.spaceMono(fontWeight: FontWeight.w700),
  ]);
  await testMain();
}
