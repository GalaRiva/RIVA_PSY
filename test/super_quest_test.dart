import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/cubit/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/ui/super_quest_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import 'layout_harness.dart';

// "Три дня без жалоб": the count works from dates, never drifts, and the card is
// calm.

void main() {
  setUpAll(setUpLayout);

  var now = DateTime(2026, 12, 18, 10);
  SuperQuestCubit make() => SuperQuestCubit(now: () => now);

  Future<void> loaded(SuperQuestCubit c) async {
    for (var i = 0; i < 20 && !c.state.loaded; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  setUp(() {
    now = DateTime(2026, 12, 18, 10);
    SharedPreferences.setMockInitialValues({});
  });

  group('the count', () {
    test('starts empty, on day 1', () async {
      final c = make();
      await loaded(c);
      expect(c.state.streak, 0);
      expect(c.state.doneToday, isFalse);
      expect(c.state.currentDay, 1);
    });

    test('marking today counts once, and is kept', () async {
      final c = make();
      await loaded(c);
      await c.markToday();
      await c.markToday();
      expect(c.state.streak, 1);
      expect(c.state.doneToday, isTrue);
      final again = make();
      await loaded(again);
      expect(again.state.streak, 1);
      expect(again.state.doneToday, isTrue);
    });

    test('three days in a row finish it', () async {
      final c = make();
      await loaded(c);
      for (var d = 18; d <= 20; d++) {
        now = DateTime(2026, 12, d, 9);
        await c.markToday();
      }
      expect(c.state.streak, 3);
      expect(c.state.completed, isTrue);
      await c.complete();
      expect(c.state.streak, 0);
    });

    test('yesterday marked, today open: the streak stays, it is day 2', () async {
      final c = make();
      await loaded(c);
      await c.markToday();
      now = DateTime(2026, 12, 19, 8);
      final next = make();
      await loaded(next);
      expect(next.state.streak, 1);
      expect(next.state.doneToday, isFalse);
      expect(next.state.currentDay, 2);
      expect(next.state.brokeOff, isFalse);
    });

    test('a missed day starts it over, once, and says so', () async {
      final c = make();
      await loaded(c);
      await c.markToday();
      now = DateTime(2026, 12, 21, 8); // two days passed
      final next = make();
      await loaded(next);
      expect(next.state.streak, 0);
      expect(next.state.brokeOff, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('superQuestDays'), isNull);
      final third = make();
      await loaded(third);
      expect(third.state.brokeOff, isFalse);
    });

    test('taking today back, and starting over', () async {
      final c = make();
      await loaded(c);
      await c.markToday();
      await c.unmarkToday();
      expect(c.state.streak, 0);
      await c.markToday();
      await c.restart();
      expect(c.state.streak, 0);
    });

    test('the end of the month does not break the count', () async {
      now = DateTime(2026, 12, 30, 9);
      final c = make();
      await loaded(c);
      await c.markToday();
      now = DateTime(2026, 12, 31, 9);
      await c.markToday();
      now = DateTime(2027, 1, 1, 9);
      await c.markToday();
      expect(c.state.completed, isTrue);
    });
  });

  group('the card', () {
    Future<SuperQuestCubit> open(WidgetTester tester, String lang, double scale) async {
      final c = make();
      await tester.runAsync(() => loaded(c));
      await show(tester, Scaffold(body: SuperQuestPage(cubit: c)), lang, scale);
      return c;
    }

    testWidgets('one button for today, rules under "Правила"', (tester) async {
      await open(tester, 'ru', 1.0);
      expect(find.text('Три дня без жалоб'), findsOneWidget);
      expect(find.byKey(const Key('dot_open_0')), findsOneWidget);
      expect(find.textContaining('Задание поистине сложное'), findsNothing);
      await tester.tap(find.text('Правила'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Задание поистине сложное'), findsOneWidget);

      await tester.tap(find.text('Сегодня без жалоб'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dot_done_0')), findsOneWidget);
      expect(find.text('На сегодня отмечено. До завтра.'), findsOneWidget);
      expect(find.text('Сегодня без жалоб'), findsNothing);

      await tester.tap(find.byKey(const Key('quest_undo')));
      await tester.pumpAndSettle();
      expect(find.text('Сегодня без жалоб'), findsOneWidget);
      expect(find.byKey(const Key('dot_done_0')), findsNothing);
    });

    testWidgets('after the third day the praise card appears and "Готово" starts a new round', (tester) async {
      final c = make();
      await tester.runAsync(() => loaded(c));
      for (var d = 16; d <= 17; d++) {
        now = DateTime(2026, 12, d, 9);
        await tester.runAsync(c.markToday);
      }
      // The next morning the card is opened afresh.
      now = DateTime(2026, 12, 18, 10);
      final fresh = make();
      await tester.runAsync(() => loaded(fresh));
      await show(tester, Scaffold(body: SuperQuestPage(cubit: fresh)), 'ru', 1.0);
      expect(find.byKey(const Key('dot_done_1')), findsOneWidget);
      await tester.tap(find.text('Сегодня без жалоб'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dot_done_2')), findsOneWidget);
      expect(find.textContaining('Лучшая похвала'), findsOneWidget);
      expect(find.text('Сегодня без жалоб'), findsNothing);
    });

    for (final lang in ['ru', 'en', 'es']) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('no overflow in every state ($lang, x$scale)', (tester) async {
          final c = await open(tester, lang, scale);
          void ok() => expect(tester.takeException(), isNull);
          ok();
          await tester.tap(find.byType(Reveal));
          await tester.pumpAndSettle();
          ok();
          await tester.tap(find.byType(CapsuleButton).first);
          await tester.pumpAndSettle();
          ok();
          for (var d = 19; d <= 20; d++) {
            now = DateTime(2026, 12, d, 9);
            await tester.runAsync(c.markToday);
            await tester.pumpAndSettle();
            ok();
          }
        });
      }
    }
  });

  group('pictures (for looking at)', () {
    Future<void> shotAll(WidgetTester tester, String name) async {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 100));
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final img = await tester.runAsync(() => layer.toImage(Offset.zero & const Size(1080, 2400), pixelRatio: 1.0 / 3));
      final bytes = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      final dir = Platform.environment['SPHERE_SHOTS'];
      if (dir != null) File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    testWidgets('the quest', (tester) async {
      final c = make();
      await tester.runAsync(() => loaded(c));
      await show(tester, Scaffold(body: SuperQuestPage(cubit: c)), 'ru', 1.0);
      await shotAll(tester, 'quest_0');
      await tester.tap(find.text('Сегодня без жалоб'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Правила'));
      await tester.pumpAndSettle();
      await shotAll(tester, 'quest_1_open');
      now = DateTime(2026, 12, 19, 9);
      await tester.runAsync(c.markToday);
      now = DateTime(2026, 12, 20, 9);
      await tester.runAsync(c.markToday);
      await tester.pumpAndSettle();
      await shotAll(tester, 'quest_done');
    }, skip: Platform.environment['SPHERE_SHOTS'] == null);
  });
}
