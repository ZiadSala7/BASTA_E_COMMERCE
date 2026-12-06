import 'dart:io';

import 'package:busta/core/managers/language_cubit.dart';
import 'package:busta/core/managers/language_state.dart';
import 'package:busta/core/managers/theme_cubit.dart';
import 'package:busta/core/widgets/app_bottom_navigation_shell.dart';
import 'package:busta/ionbit_e_commerce.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  test('device_preview is not a dependency of the shipped app', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final dependencies = RegExp(
      r'^dependencies:\r?\n([\s\S]*?)^\S',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1)!;
    expect(dependencies, isNot(contains('device_preview')));

    final importers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => file.readAsStringSync().contains('device_preview'));
    expect(importers.map((file) => file.path), isEmpty);
  });

  testWidgets('app locale follows the language setting inside the shell', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      await setUpTestApp(signedIn: false);
      final language = LanguageCubit(AppLanguage.english);
      addTearDown(language.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeCubit()),
            BlocProvider.value(value: language),
          ],
          child: const IonbitECommerce(),
        ),
      );
      await tester.pump();

      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app().locale, const Locale('en'));
      expect(find.byType(AppBottomNavigationShell), findsOneWidget);

      await language.switchToArabic();
      await tester.pump();
      expect(app().locale, const Locale('ar'));
      expect(find.byType(AppBottomNavigationShell), findsOneWidget);

      await unmount(tester);
    });
  });
}
