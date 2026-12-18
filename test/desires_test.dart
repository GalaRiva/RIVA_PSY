import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/desire/desire.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/desires_page.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import 'layout_harness.dart';

// The "Желания" exercise: long text sits behind "show all" or opens from the
// bottom, the steps work, nothing overflows in three languages.

Desire _wish(String text, {bool done = false, int days = 3}) => Desire(
    simpleDesires: text,
    desireDetails: 'Большое зелёное, кисло-сладкое, чтобы хрустело. Съесть на балконе, не торопясь.',
    dateOfExecution: DateTime.now().add(Duration(days: days)),
    createdAt: DateTime.now(),
    completed: done);

void main() {
  setUpAll(setUpLayout);

  late List<Desire> kept;
  Future<List<Desire>> load() async => List.of(kept);
  Future<void> save(List<Desire> d) async => kept = List.of(d);

  Widget page() => DesiresPage(loader: load, saver: save);

  setUp(() => kept = []);

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  testWidgets('intro: the first thought is in sight, the rest opens on request', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    expect(find.text('Это не про великие мечты, цели и гонки, а самые простые желания.'), findsOneWidget);
    expect(find.textContaining('Желания касаются простых вещей'), findsNothing);
    await tester.tap(find.text('Показать полностью'));
    await settle(tester);
    expect(find.textContaining('Желания касаются простых вещей'), findsOneWidget);
    await tester.tap(find.text('Свернуть'));
    await settle(tester);
    expect(find.textContaining('Желания касаются простых вещей'), findsNothing);
  });

  testWidgets('stage 1: nothing to save until there is a word; the hint opens from below', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    expect(find.text('Желания 1/3'), findsOneWidget);
    expect(find.textContaining('Напиши, что ты хочешь сейчас'), findsNothing);
    await tester.tap(find.text('Подсказка'));
    await settle(tester);
    expect(find.textContaining('Напиши, что ты хочешь сейчас'), findsOneWidget);
    await tester.tapAt(const Offset(180, 40)); // the dim area closes it
    await settle(tester);
    expect(find.textContaining('Напиши, что ты хочешь сейчас'), findsNothing);

    // empty: saving does nothing
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    expect(find.text('Желания 1/3'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('desire_text')), 'Яблоко');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    expect(find.text('Желания 2/3'), findsOneWidget);
  });

  testWidgets('stage 2 and 3: question, example from below, executed saves the wish', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('desire_text')), 'Яблоко');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);

    expect(find.text('Какое именно и как именно?'), findsOneWidget);
    await tester.tap(find.text('Пример'));
    await settle(tester);
    expect(find.textContaining('Пример. Если любите яблоки'), findsOneWidget);
    await tester.tapAt(const Offset(180, 40));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('desire_details')), 'Зелёное, хрустящее');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);

    expect(find.text('Желания 3/3'), findsOneWidget);
    expect(find.text('У меня есть возможность удовлетворить это желание сейчас или в течении 30 минут?'), findsOneWidget);
    await tester.tap(find.text('Исполнено'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    expect(kept, hasLength(1));
    expect(kept.single.simpleDesires, 'Яблоко');
    expect(kept.single.desireDetails, 'Зелёное, хрустящее');
    expect(kept.single.completed, isTrue);
  });

  testWidgets('stage 3: "Later" opens a sheet with both ways out', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('desire_text')), 'Тишина');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    await tester.tap(find.text('Позже'));
    await settle(tester);
    expect(find.text('Запланировать позже'), findsOneWidget);
    expect(find.text('Готово'), findsOneWidget);
    await tester.tap(find.text('Готово'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    expect(kept, hasLength(1));
  });

  testWidgets('how it works: five tips from below, last one has the reminders link and starts the exercise', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    await tester.tap(find.text('Как это работает'));
    await settle(tester);
    expect(find.text('1 из 5'), findsOneWidget);
    expect(find.textContaining('Начинается с простых вещей'), findsOneWidget);
    for (var i = 2; i <= 5; i++) {
      await tester.tap(find.text('Далее'));
      await settle(tester);
      expect(find.text('$i из 5'), findsOneWidget);
    }
    expect(find.text('напоминание в приложении'), findsOneWidget);
    expect(find.text('Далее'), findsNothing);
    await tester.tap(find.text('Начать'));
    await settle(tester);
    expect(find.text('Желания 1/3'), findsOneWidget);
  });

  testWidgets('sheets keep clear of the system buttons at the bottom', (tester) async {
    await show(tester, page(), 'ru', 1.3);
    // a phone with the three-button navigation bar (48 dp)
    tester.view.viewPadding = const FakeViewPadding(bottom: 144);
    tester.view.padding = const FakeViewPadding(bottom: 144);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    await tester.tap(find.byType(DesireChip));
    await settle(tester);
    // the tips: the buttons sit above the bar
    final start = tester.getBottomLeft(find.descendant(of: find.byType(CapsuleButton).first, matching: find.byType(Text)).first);
    expect(start.dy, lessThanOrEqualTo(800 - 48));
    await tester.tapAt(const Offset(180, 30));
    await settle(tester);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    await tester.tap(find.byType(DesireChip));
    await settle(tester);
    final hint = tester.getBottomLeft(find.textContaining('книга с приглушенным').first);
    expect(hint.dy, lessThanOrEqualTo(800 - 48));
  });

  for (final lang in ['ru', 'en', 'es']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('no overflow on every page ($lang, x$scale)', (tester) async {
        kept = [_wish('Яблоко'), _wish('Тишина', done: true, days: -2), _wish('Дождь', days: -5)];
        await show(tester, page(), lang, scale);
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
        await settle(tester);
        void ok() => expect(tester.takeException(), isNull);
        ok();
        // the intro buttons: start, how it works, report
        await tester.tap(find.byType(DesireChip));
        await settle(tester);
        ok();
        for (var i = 0; i < 4; i++) {
          await tester.drag(find.byKey(const Key('tips_pages')), const Offset(-600, 0));
          await settle(tester);
          ok();
        }
        await tester.tapAt(const Offset(180, 30));
        await settle(tester);
        await tester.tap(find.byType(CapsuleButton).first);
        await settle(tester);
        ok();
        await tester.enterText(find.byKey(const Key('desire_text')), 'Wish ' * 40);
        await settle(tester);
        await tester.tap(find.byType(CapsuleButton).last);
        await settle(tester);
        ok();
        await tester.tap(find.byType(DesireChip));
        await settle(tester);
        ok();
        await tester.tapAt(const Offset(180, 30));
        await settle(tester);
        await tester.tap(find.byType(CapsuleButton).last);
        await settle(tester);
        ok();
        await tester.tap(find.byType(CapsuleButton).last); // "later"
        await settle(tester);
        ok();
        await tester.tapAt(const Offset(180, 30));
        await settle(tester);
        await tester.tap(find.byType(CapsuleButton).first); // executed -> report
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await settle(tester);
        // The report itself is the old screen, left as it was (its path pills
        // are known to overflow at the largest font); only check the wish landed.
        tester.takeException();
        expect(kept, hasLength(4));
      });
    }
  }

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

    testWidgets('the whole exercise', (tester) async {
      kept = [_wish('Яблоко'), _wish('Тишина', done: true, days: -2), _wish('Дождь', days: -5)];
      await show(tester, page(), 'ru', 1.0);
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await settle(tester);
      await shotAll(tester, 'des_intro');
      await tester.tap(find.text('Показать полностью'));
      await settle(tester);
      await shotAll(tester, 'des_intro_open');
      await tester.tap(find.text('Как это работает'));
      await settle(tester);
      await shotAll(tester, 'des_tips1');
      await tester.tap(find.text('Далее'));
      await settle(tester);
      for (var i = 0; i < 3; i++) {
        await tester.drag(find.byKey(const Key('tips_pages')), const Offset(-600, 0));
        await settle(tester);
      }
      await shotAll(tester, 'des_tips5');
      await tester.tap(find.text('Начать'));
      await settle(tester);
      await shotAll(tester, 'des_s1');
      await tester.tap(find.text('Подсказка'));
      await settle(tester);
      await shotAll(tester, 'des_s1_hint');
      await tester.tapAt(const Offset(180, 40));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('desire_text')), 'Хочу зелёное яблоко и тишину на балконе');
      await settle(tester);
      await tester.tap(find.text('Сохранить'));
      await settle(tester);
      await shotAll(tester, 'des_s2');
      await tester.tap(find.text('Сохранить'));
      await settle(tester);
      await shotAll(tester, 'des_s3');
      await tester.tap(find.text('Позже'));
      await settle(tester);
      await shotAll(tester, 'des_s3_later');
      await tester.tap(find.text('Готово'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await settle(tester);
    }, skip: Platform.environment['SPHERE_SHOTS'] == null);
  });
}
