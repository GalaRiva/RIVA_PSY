import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riva_psy/core/models/portrait/portrait_test_definitions.dart';
import 'package:riva_psy/core/models/portrait/portrait_test_result_model.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/portrait/bloc/portrait_cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/portrait/bloc/portrait_state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/portrait/data/portrait_repo.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/portrait/pages/result/portrait_result_page.dart';

// "Проекция Я": the next test opens 8 hours after the previous one, a finished
// test opens its result (not the questions), and "take it again" appears only
// once all twelve are done.

class _FileLoader extends AssetLoader {
  const _FileLoader();
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async => json
      .decode(File('assets/translations/${locale.languageCode}-${locale.countryCode}.json').readAsStringSync())
      as Map<String, dynamic>;
}

PortraitTestResultModel _done(PortraitTestId id, Duration ago) => PortraitTestResultModel(
      testId: id.name,
      answers: List.filled(portraitTestDefinitions[id]!.questions.length, 0),
      dominantKeys: const ['A'],
      completedAt: DateTime.now().subtract(ago),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    Hive.init(Directory.systemTemp.createTempSync('hive_portrait').path);
  });

  test('the next test opens after 8 hours, not before', () {
    final first = kPortraitNumberedOrder[0];
    final second = kPortraitNumberedOrder[1];
    final early = PortraitState.library([_done(first, const Duration(hours: 7, minutes: 59))]);
    final later = PortraitState.library([_done(first, const Duration(hours: 8, minutes: 1))]);
    expect(early.isUnlocked(second), isFalse);
    expect(later.isUnlocked(second), isTrue);
    expect(early.unlockAt(second), early.results.first.completedAt.add(const Duration(hours: 8)));
  });

  Future<PortraitCubit> cubitWith(WidgetTester tester, List<PortraitTestResultModel> results) async {
    late PortraitCubit cubit;
    await tester.runAsync(() async {
      await PortraitRepo().getResults(); // opens the box
      await PortraitRepo().updateResults(results);
      await Future.delayed(const Duration(milliseconds: 300));
      cubit = PortraitCubit();
      await Future.delayed(const Duration(milliseconds: 300));
    });
    return cubit;
  }

  Future<void> showResult(WidgetTester tester, PortraitCubit cubit) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    const loc = Locale('ru', 'RU');
    await tester.runAsync(() async {
      await tester.pumpWidget(EasyLocalization(
        supportedLocales: const [loc],
        fallbackLocale: loc,
        startLocale: loc,
        path: 'x',
        assetLoader: const _FileLoader(),
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: Scaffold(body: BlocProvider.value(value: cubit, child: const PortraitResultPage())),
          ),
        ),
      ));
      await Future.delayed(const Duration(milliseconds: 800));
    });
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('a finished test opens its result, without "take it again" yet', (tester) async {
    final id = kPortraitNumberedOrder[0];
    final cubit = await cubitWith(tester, [_done(id, const Duration(hours: 1))]);
    cubit.openResult(id);
    expect(cubit.state.stage, PortraitStage.result);
    expect(cubit.state.reviewing, isTrue);
    await showResult(tester, cubit);
    expect(find.text(portraitTestDefinitions[id]!.dominants['A']!.light.tr()), findsOneWidget);
    expect(find.text('Пройти заново'), findsNothing);
  });

  testWidgets('with all twelve done a test can be taken again', (tester) async {
    final cubit = await cubitWith(
        tester, [for (final id in kPortraitNumberedOrder) _done(id, const Duration(hours: 30))]);
    final id = kPortraitNumberedOrder[0];
    cubit.openResult(id);
    await showResult(tester, cubit);
    final link = find.text('Пройти заново');
    expect(link, findsOneWidget);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();
    expect(cubit.state.stage, PortraitStage.question);
    // the old result stays until the new attempt is finished
    expect(cubit.state.hasResultFor(id), isTrue);
  });
}
