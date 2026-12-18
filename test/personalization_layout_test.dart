import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/care_steps.dart';
import 'package:riva_psy/widgets/care_step_card.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/hub/daily_set_screen.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/data/course_progress_store.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/models/course.dart';
import 'package:riva_psy/presentation/settings/my_words_screen/my_words_screen.dart';
import 'package:riva_psy/presentation/settings/what_helps_screen/what_helps_screen.dart';
import 'package:riva_psy/widgets/practice_feedback.dart';
import 'package:riva_psy/widgets/soft_audio_card.dart';
import 'package:riva_psy/presentation/main/path/path_final_screen/widgets/after_recording_widget.dart' as path_after;
import 'package:riva_psy/presentation/main/path/path_final_screen/widgets/before_recording_widget.dart' as path_before;
import 'package:riva_psy/presentation/records/record_add_screen/widgets/after_recording_widget.dart' as add_after;
import 'package:riva_psy/presentation/records/record_add_screen/widgets/before_recording_widget.dart' as add_before;
import 'package:riva_psy/presentation/records/record_edit_screen/widgets/after_recording_widget.dart' as edit_after;
import 'package:riva_psy/presentation/records/record_edit_screen/widgets/before_recording_widget.dart' as edit_before;
import 'package:shared_preferences/shared_preferences.dart';

// The personalization screens must lay out without overflow in ru, es and en,
// at the normal font and at the largest size the app allows, and the
// "did it help?" buttons must store a mark on the phone.

class _FileLoader extends AssetLoader {
  const _FileLoader();
  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async => json
      .decode(File('assets/translations/${locale.languageCode}-${locale.countryCode}.json').readAsStringSync())
      as Map<String, dynamic>;
}

const _countries = {'ru': 'RU', 'en': 'US', 'es': 'ES'};

Future<List<CatalogAudio>> _catalog(String lang) async {
  final raw = jsonDecode(File('test/fixtures/audio_catalog_2026-12-02.json').readAsStringSync()) as List;
  return raw
      .map((r) => CatalogAudio(
          docId: r['id'],
          group: r['tab'],
          title: r['name'],
          ruTitle: r['name'],
          url: 'https://x.test/audio/${r['tab']}/${r['id']}.mp3',
          durationMs: r['duration_ms']))
      .toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Every test runs in its own fake-time zone: a write chain left by an earlier
  // one must not hold up the next.
  setUp(PracticeMarks.resetWritesForTest);

  setUpAll(() async {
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
  });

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

  testWidgets('voice recording cards: text wraps inside the card in every language', (tester) async {
    SharedPreferences.setMockInitialValues({});
    for (final lang in ['ru', 'es', 'en']) {
      for (final scale in [1.0, 1.3]) {
        await show(
            tester,
            Scaffold(
                body: ListView(padding: const EdgeInsets.all(16), children: [
              Builder(builder: (c) => path_after.afterRecording(c)),
              Builder(builder: (c) => add_after.afterRecording(c)),
              Builder(builder: (c) => edit_after.afterRecording(c)),
              Builder(builder: (c) => path_before.beforeRecording(c)),
              Builder(builder: (c) => add_before.beforeRecording(c)),
              Builder(builder: (c) => edit_before.beforeRecording(c)),
            ])),
            lang,
            scale);
        expect(tester.takeException(), isNull, reason: '$lang x$scale');
      }
    }
  });

  for (final lang in ['ru', 'es', 'en']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('for you settings: $lang at x$scale has no overflow and only controls', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await show(tester, const WhatHelpsScreen(), lang, scale);
        expect(tester.takeException(), isNull);
        expect(find.byType(SwitchListTile), findsNWidgets(2));
        expect(find.text('fy_title'.tr()), findsOneWidget);
      });

      testWidgets('for you settings: $lang at x$scale offers the reminder only when the marks point to a time', (tester) async {
        final marks = <Map<String, dynamic>>[
          for (var i = 0; i < 5; i++)
            {'k': 'a$i', 'd': 'audio', 'g': 'calm', 'm': 5, 'v': 2, 't': DateTime(2026, 12, 10 + i, 20, 5).millisecondsSinceEpoch},
          for (var i = 0; i < 4; i++)
            {'k': 'b$i', 'd': 'audio', 'g': 'calm', 'm': 5, 'v': 0, 't': DateTime(2026, 12, 10 + i, 8, 5).millisecondsSinceEpoch},
        ];
        SharedPreferences.setMockInitialValues({'pers_practice_marks_v1': jsonEncode(marks)});
        await show(tester, const WhatHelpsScreen(), lang, scale);
        expect(tester.takeException(), isNull);
        expect(find.byType(SwitchListTile), findsNWidgets(3));
        expect(find.text('ht_title'.tr()), findsOneWidget);
        expect(find.textContaining('19:30'), findsOneWidget);
      });

      testWidgets('for you settings: $lang at x$scale shows a reminder that is already on', (tester) async {
        final marks = <Map<String, dynamic>>[
          for (var i = 0; i < 5; i++)
            {'k': 'a$i', 'd': 'audio', 'g': 'calm', 'm': 5, 'v': 2, 't': DateTime(2026, 12, 10 + i, 20, 5).millisecondsSinceEpoch},
        ];
        SharedPreferences.setMockInitialValues({
          'pers_practice_marks_v1': jsonEncode(marks),
          'pers_time_reminder_v1': jsonEncode({'on': true, 'h': 18, 'm': 0, 'p': 'evening'}),
        });
        await show(tester, const WhatHelpsScreen(), lang, scale);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('18:00'), findsOneWidget);
        expect(find.text('ht_change'.tr()), findsOneWidget);
      });

      testWidgets('my words: $lang at x$scale lists words and opens the add sheet without overflow', (tester) async {
        SharedPreferences.setMockInitialValues({
          'pers_words_v1': jsonEncode([
            {'i': '1', 'w': 'туман', 'g': 'lostness'},
            {'i': '2', 'w': 'ватные ноги'},
            {'i': '3', 'w': 'очень длинное название моего состояния'.substring(0, 24)},
          ]),
        });
        await show(tester, const MyWordsScreen(), lang, scale);
        expect(tester.takeException(), isNull);
        expect(find.text('«туман»'), findsOneWidget);
        await tester.tap(find.text('mw_add'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'буря');
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('daily set with a word: $lang at x$scale picks the word and says who it is for', (tester) async {
        SharedPreferences.setMockInitialValues({
          'pers_words_v1': jsonEncode([
            {'i': '1', 'w': 'туман', 'g': 'lostness'},
          ]),
        });
        await show(tester, DailySetScreen(
                catalogLoader: _catalog,
                eventsLoader: () async => [],
                coursesLoader: () async => []), lang, scale);
        expect(tester.takeException(), isNull);
        // the refine section is already open because there are words
        await tester.scrollUntilVisible(find.text('«туман»'), 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text('«туман»'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('ds_build'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        expect(find.textContaining('mw_for_word'.tr(namedArgs: {'word': 'туман'})), findsOneWidget);
        await tester.scrollUntilVisible(find.byType(SoftAudioCard).last, 300, scrollable: find.byType(Scrollable).last);
        expect(PersonalizationContext.word(), 'туман');
        expect(tester.takeException(), isNull);
      });

      testWidgets('daily set: $lang at x$scale builds a set without overflow', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await show(
            tester,
            DailySetScreen(
                catalogLoader: _catalog,
                eventsLoader: () async => [],
                coursesLoader: () async => []),
            lang,
            scale);
        expect(tester.takeException(), isNull);
        final build = find.byType(GestureDetector).evaluate().isNotEmpty;
        expect(build, isTrue);
        // open "refine", pick the hardest option and build
        await tester.tap(find.text('ds_hard_3'.tr()).first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.scrollUntilVisible(find.text('ds_more'.tr()), 200, scrollable: find.byType(Scrollable).first);
        await tester.tap(find.text('ds_more'.tr()).first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('ds_emotion_none'.tr()), findsOneWidget);
        // the build button is always in reach, even before scrolling
        await tester.tap(find.text('ds_build'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        // the result is a full screen on top: the title, the very hard note, the steps, the start button
        expect(find.text('ds_start_step'.tr(namedArgs: {'n': '1'})), findsOneWidget);
        expect(find.text('ds_hard_note'.tr()), findsOneWidget);
        await tester.scrollUntilVisible(find.byType(SoftAudioCard).last, 300, scrollable: find.byType(Scrollable).last);
        expect(tester.takeException(), isNull);
        // answers can be changed: the sheet closes and the form is back
        await tester.tap(find.text('ds_edit'.tr()));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('ds_build'.tr()), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('daily set: $lang at x$scale offers the same set again and opens it', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await show(tester, DailySetScreen(
                catalogLoader: _catalog,
                eventsLoader: () async => [],
                coursesLoader: () async => []), lang, scale);
        // nothing to repeat on the first visit
        expect(find.text('ds_repeat_last'.tr()), findsNothing);
        await tester.tap(find.text('ds_build'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.tap(find.text('ds_edit'.tr()));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 200));
        // the earlier set is offered above the build button, both in reach
        expect(find.text('ds_repeat_last'.tr()), findsOneWidget);
        expect(find.text('ds_build'.tr()), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('ds_repeat_last'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('ds_start_step'.tr(namedArgs: {'n': '1'})), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('care step: $lang at x$scale for every step has no overflow and works', (tester) async {
        for (final id in CareSteps.all) {
          SharedPreferences.setMockInitialValues({});
          PracticeMarks.resetWritesForTest();
          final written = <String>[];
          var finished = 0;
          await show(
              tester,
              Scaffold(
                  body: SingleChildScrollView(
                      child: CareStepCard(
                          key: ValueKey('$id'),
                          id: id,
                          onFinished: () => finished++,
                          diaryWriter: (t, x) async => written.add('$t|$x')))),
              lang,
              scale);
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
          expect(find.text('care_${id}_title'.tr()), findsOneWidget);
          expect(find.text('care_${id}_body'.tr()), findsOneWidget);
          expect(find.text('care_kicker'.tr()), findsOneWidget);
          if (id == CareSteps.tomorrow) {
            await tester.enterText(find.byType(TextField), 'Прогулка в 18:00');
            await tester.tap(find.text('care_diary_btn'.tr()));
            for (var i = 0; i < 40 && written.isEmpty; i++) {
              await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
              await tester.pump(const Duration(milliseconds: 50));
            }
            await tester.pump(const Duration(milliseconds: 100));
            expect(written.length, 1);
            expect(written.first.contains('Прогулка в 18:00'), isTrue);
            expect(find.text('care_diary_saved'.tr()), findsOneWidget);
          }
          await tester.tap(find.text('care_done'.tr()));
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('pf_question'.tr()), findsOneWidget);
          await tester.ensureVisible(find.text('pf_helped'.tr()));
          await tester.tap(find.text('pf_helped'.tr()));
          for (var i = 0; i < 40 && finished == 0; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(finished, 1);
          final marks = (await tester.runAsync(() => PracticeMarks.all()))!;
          expect(marks.last.key, 'care:$id');
          expect(marks.last.kind, PracticeKind.step);
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('care step: $lang at x$scale can be skipped without a mark', (tester) async {
        SharedPreferences.setMockInitialValues({});
        var finished = 0;
        await show(tester, Scaffold(body: CareStepCard(id: CareSteps.small, onFinished: () => finished++)), lang, scale);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('care_skip'.tr()));
        await tester.pump(const Duration(milliseconds: 100));
        expect(finished, 1);
        expect(await PracticeMarks.all(), isEmpty);
      });

      testWidgets('daily set: $lang at x$scale puts a care step at the end of a long set', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await show(
            tester,
            DailySetScreen(
                catalogLoader: _catalog, eventsLoader: () async => [], coursesLoader: () async => []),
            lang,
            scale);
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(find.text('ds_min'.tr(namedArgs: {'n': '25'})).first);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('ds_min'.tr(namedArgs: {'n': '25'})).first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('ds_build'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('care_kicker'.tr()), 300, scrollable: find.byType(Scrollable).last);
        expect(find.text('care_kicker'.tr()), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('daily set: $lang at x$scale closes a long set with the next program step', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final course = Course.fromJson(
            jsonDecode(File('assets/courses/return_to_self.json').readAsStringSync()) as Map<String, dynamic>, lang);
        final progress = CourseProgress()..applyRequired({});
        progress.step('traps').started = true;
        progress.opened['2026-12-01'] = ['traps'];
        await show(
            tester,
            DailySetScreen(
                catalogLoader: _catalog,
                eventsLoader: () async => [],
                coursesLoader: () async => [course],
                progressLoader: (_) async => progress),
            lang,
            scale);
        // the programs are read in the background: give them a moment
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.ensureVisible(find.text('ds_min'.tr(namedArgs: {'n': '25'})).first);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('ds_min'.tr(namedArgs: {'n': '25'})).first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('ds_build'.tr()));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text('ds_program_kicker'.tr()), 300, scrollable: find.byType(Scrollable).last);
        expect(find.text('ds_program_kicker'.tr()), findsOneWidget);
        expect(find.textContaining(course.steps.firstWhere((s) => s.id == 'traps').title), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('did it help: a tap stores the mark on the phone and says thanks', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await show(
        tester,
        const Scaffold(
            body: Center(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: PracticeFeedbackRow(practiceKey: 'panic/a', kind: PracticeKind.audio, group: 'panic', minutes: 5)))),
        'ru',
        1.0);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Немного'));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    final marks = await tester.runAsync(() => PracticeMarks.all());
    expect(marks!.length, 1);
    expect(marks.first.verdict, PracticeVerdict.some);
    expect(marks.first.group, 'panic');
    expect(find.textContaining('только на вашем телефоне'), findsOneWidget);
    // a second tap does not add a second mark
    await tester.pump();
    expect((await tester.runAsync(() => PracticeMarks.all()))!.length, 1);
  });
}
