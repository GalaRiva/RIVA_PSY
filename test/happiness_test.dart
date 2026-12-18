import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/main.dart';
import 'package:riva_psy/presentation/main/path/first_thougths_screen/repository.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/happiness_in_focus_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/thoughts_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/after_working_out_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import 'layout_harness.dart';

// "Счастье в фокусе": long text sits behind "show all" or opens from below, and,
// the point of this file, the way back after the path works.

class _Repo extends K38Repo {
  final saved = <DayEventModel>[];
  @override
  Future<List<DayEventModel>> getEvent() async => List.of(saved);
  @override
  Future<void> updateEvent(List<DayEventModel> events) async {
    saved
      ..clear()
      ..addAll(events);
  }
}

void main() {
  setUpAll(setUpLayout);

  late _Repo repo;
  late HappinessInFocusCubit cubit;

  Widget page() => Scaffold(body: BlocProvider<HappinessInFocusCubit>.value(value: cubit, child: HappinessInFocusPage()));

  setUp(() {
    repo = _Repo();
    cubit = HappinessInFocusCubit(repo: repo);
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  testWidgets('intro: the first thought is in sight, the rest opens on request', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    expect(find.textContaining('Вернуть свою жизнь себе'), findsOneWidget);
    expect(find.textContaining('Изучение себя'), findsNothing);
    await tester.tap(find.text('Показать полностью'));
    await settle(tester);
    expect(find.textContaining('Изучение себя'), findsOneWidget);
  });

  testWidgets('start -> thoughts: the examples open from below', (tester) async {
    await show(tester, page(), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    expect(find.textContaining('Сейчас последовательно'), findsOneWidget);
    await tester.tap(find.text('ДАЛЕЕ'));
    await settle(tester);
    expect(find.textContaining('Напишите, что сегодня доставило'), findsOneWidget);
    expect(find.textContaining('я наконец почувствовал'), findsNothing);
    await tester.tap(find.byType(DesireChip));
    await settle(tester);
    expect(find.textContaining('я наконец почувствовал'), findsOneWidget);
  });

  testWidgets('the way back after the path: every step closes, the thanks card works', (tester) async {
    // A stand-in for the path: the exercise page, and three unnamed routes on
    // top of it, like K22 .. K37.
    final nav = MyApp.navigatorKey;
    final home = MaterialPageRoute<void>(builder: (_) => page());
    await show(
        tester,
        Navigator(
          key: nav,
          onGenerateRoute: (_) => home,
        ),
        'ru',
        1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    expect(find.textContaining('Сейчас последовательно'), findsOneWidget);

    final navigator = nav.currentState!;
    for (var i = 1; i <= 3; i++) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: Text('step $i'))));
    }
    await settle(tester);
    expect(find.text('step 3'), findsOneWidget);

    HappinessInFocusThoughtsPage.finishPath(navigator, home, cubit, DayEventModel.defaultModel);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await settle(tester);

    expect(find.text('step 3'), findsNothing);
    expect(find.text('step 1'), findsNothing);
    expect(repo.saved, hasLength(1));
    expect(find.text('Здорово!'), findsOneWidget); // the thanks card
    await tester.tap(find.descendant(of: find.byType(HappinessInFocusAfterWorkingOutPage), matching: find.text('ДАЛЕЕ')));
    await settle(tester);
    expect(find.text('Здорово!'), findsNothing);
    // back on the exercise page, and it answers
    expect(find.textContaining('Сейчас последовательно'), findsOneWidget);
    await tester.tap(find.text('ДАЛЕЕ'));
    await settle(tester);
    expect(find.textContaining('Напишите, что сегодня доставило'), findsOneWidget);
  });

  testWidgets('the thanks card: "continue later" goes to the intro', (tester) async {
    final nav = MyApp.navigatorKey;
    final home = MaterialPageRoute<void>(builder: (_) => page());
    await show(tester, Navigator(key: nav, onGenerateRoute: (_) => home), 'ru', 1.0);
    HappinessInFocusThoughtsPage.finishPath(nav.currentState!, home, cubit, DayEventModel.defaultModel);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    await tester.tap(find.text('ПРОДОЛЖИТЬ ПОЗЖЕ'));
    await settle(tester);
    expect(find.text('СЧАСТЬЕ В ФОКУСЕ'), findsOneWidget);
    expect(find.text('НАЧАТЬ'), findsOneWidget);
  });

  for (final lang in ['ru', 'en', 'es']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('no overflow on every page ($lang, x$scale)', (tester) async {
        final nav = MyApp.navigatorKey;
        final home = MaterialPageRoute<void>(builder: (_) => page());
        await show(tester, Navigator(key: nav, onGenerateRoute: (_) => home), lang, scale);
        void ok() => expect(tester.takeException(), isNull);
        ok();
        await tester.tap(find.byType(CapsuleButton).first);
        await settle(tester);
        ok();
        await tester.tap(find.byType(CapsuleButton).first);
        await settle(tester);
        ok();
        await tester.tap(find.byType(DesireChip));
        await settle(tester);
        ok();
        await tester.tapAt(const Offset(180, 30));
        await settle(tester);
        await tester.enterText(find.byKey(const Key('happy_text')), 'Word ' * 60);
        await settle(tester);
        ok();
        for (var done = 1; done <= 5; done++) {
          cubit.setDayEventModel = DayEventModel.defaultModel;
          await cubit.saveDayEventModel(whenSave: () {
            showDialog(
                context: nav.currentContext!, builder: (_) => HappinessInFocusAfterWorkingOutPage(cubit: cubit));
          });
          await settle(tester);
          ok();
          await tester.tap(find.descendant(
              of: find.byType(HappinessInFocusAfterWorkingOutPage), matching: find.byType(CapsuleButton)).first);
          await settle(tester);
        }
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
      final nav = MyApp.navigatorKey;
      final home = MaterialPageRoute<void>(builder: (_) => page());
      await show(tester, Navigator(key: nav, onGenerateRoute: (_) => home), 'ru', 1.0);
      await shotAll(tester, 'hap_intro');
      await tester.tap(find.text('Показать полностью'));
      await settle(tester);
      await shotAll(tester, 'hap_intro_open');
      await tester.tap(find.text('НАЧАТЬ'));
      await settle(tester);
      await shotAll(tester, 'hap_start');
      await tester.tap(find.text('ДАЛЕЕ'));
      await settle(tester);
      await shotAll(tester, 'hap_thoughts');
      await tester.tap(find.byType(DesireChip));
      await settle(tester);
      await shotAll(tester, 'hap_examples');
      await tester.tapAt(const Offset(180, 30));
      await settle(tester);
      HappinessInFocusThoughtsPage.finishPath(nav.currentState!, home, cubit, DayEventModel.defaultModel);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
      await settle(tester);
      await shotAll(tester, 'hap_thanks');
    }, skip: Platform.environment['SPHERE_SHOTS'] == null);
  });
}
