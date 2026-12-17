import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Shared set-up of the layout tests: real translations, real fonts, a phone-
// sized view.

class _FileLoader extends AssetLoader {
  const _FileLoader();
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async => json
      .decode(File('assets/translations/${locale.languageCode}-${locale.countryCode}.json').readAsStringSync())
      as Map<String, dynamic>;
}

const _countries = {'ru': 'RU', 'en': 'US', 'es': 'ES'};

Future<void> setUpLayout() async {
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts';
  ByteData f(String n) => ByteData.view(File('$dir/$n').readAsBytesSync().buffer);
  final icons = FontLoader('MaterialIcons')..addFont(Future.value(f('MaterialIcons-Regular.otf')));
  await icons.load();
  for (final fam in ['Manrope', 'Roboto']) {
    final l = FontLoader(fam)
      ..addFont(Future.value(f('Roboto-Regular.ttf')))
      ..addFont(Future.value(f('Roboto-Medium.ttf')))
      ..addFont(Future.value(f('Roboto-Light.ttf')));
    await l.load();
  }
}

Future<void> show(WidgetTester tester, Widget home, String lang, double scale) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  final loc = Locale(lang, _countries[lang]);
  await tester.runAsync(() async {
    await tester.pumpWidget(EasyLocalization(
      supportedLocales: [loc],
      fallbackLocale: loc,
      startLocale: loc,
      path: 'x',
      assetLoader: const _FileLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          builder: (c2, child) =>
              MediaQuery(data: MediaQuery.of(c2).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
          home: home,
        ),
      ),
    ));
    await Future.delayed(const Duration(milliseconds: 1200));
  });
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
  }
  await tester.pump(const Duration(milliseconds: 300));
}
