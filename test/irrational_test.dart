import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/data/repository.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/models/spent_record_model.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/working_out_irrational_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_harness.dart';

// «Проработать иррациональное»: long text folds, the way through the exercise
// (thought and action) still saves what it should, nothing overflows.

class _Repo extends WorkingOutRepo {
  final events = <DayEventModel>[];
  final records = <SpentRecordModel>[];
  @override
  Future<List<DayEventModel>> getDayEvent() async => List.of(events);
  @override
  Future<void> updateDayEventEvent(List<DayEventModel> e) async {
    events
      ..clear()
      ..addAll(e);
  }

  @override
  Future<List<SpentRecordModel>> getEvent() async => List.of(records);
  @override
  Future<void> updateEvent(List<SpentRecordModel> e) async {
    records
      ..clear()
      ..addAll(e);
  }
}

DayEventModel _event() => DayEventModel(
      date: DateTime.now(),
      emotionInDayEvent: EmotionInDayEvent.NEGATIVE,
      emotionIntensity: 7,
      workingOut: false,
      firstThoughts: 'Я всё делаю не так, у меня никогда ничего не получается, и все это видят. '
          'Наверное, меня скоро уволят, и тогда всё рухнет окончательно. Лучше бы я вообще не начинала.',
      whatIDo: 'Закрылась в комнате и до вечера листала ленту, не отвечая на сообщения.',
    );

void main() {
  setUpAll(setUpLayout);

  late _Repo repo;
  late WorkingOutIrrationalCubit cubit;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _Repo()..events.add(_event());
    cubit = WorkingOutIrrationalCubit(repo: repo)..init();
  });

  Widget tab() => BlocProvider<WorkingOutIrrationalCubit>.value(value: cubit, child: WorkingOutIrrationalTab());

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final f = find.text(text);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle(tester);
  }

  testWidgets('intro: one thought in sight, the advice folded, start leads to the thought', (tester) async {
    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    expect(find.text('ПРОРАБОТАТЬ ИРРАЦИОНАЛЬНОЕ'), findsOneWidget);
    expect(find.textContaining('это видишь только ты'), findsOneWidget);
    expect(find.textContaining('Рекомендуется проходить'), findsNothing);
    await tester.tap(find.text('Показать полностью'));
    await settle(tester);
    expect(find.textContaining('Рекомендуется проходить'), findsOneWidget);
    await tapText(tester, 'НАЧАТЬ');
    expect(find.text('АВТОМАТИЧЕСКАЯ МЫСЛЬ'), findsOneWidget);
    expect(find.textContaining('Я всё делаю не так'), findsOneWidget);
  });

  testWidgets('distortions: names only, meaning and example open on request', (tester) async {
    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    await tapText(tester, 'НАЧАТЬ');
    await tapText(tester, 'ОСПОРИТЬ МЫСЛЬ');
    expect(find.text('Какой паттерн здесь может присутствовать?'), findsOneWidget);
    expect(find.textContaining('Один случай воспринимается'), findsNothing); // definitions are folded
    // two patterns chosen, the first one opened
    for (final k in ['overgeneralization', 'catastrophizing']) {
      final f = find.byKey(Key('distortion_$k'));
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }
    await settle(tester);
    expect(find.textContaining('очень распространённый паттерн'), findsOneWidget);
    final more = find.byKey(const Key('distortion_more_overgeneralization'));
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await settle(tester);
    expect(find.textContaining('Один случай воспринимается'), findsOneWidget);
    await tester.tap(find.byKey(const Key('distortions_continue')));
    await settle(tester);
    expect(cubit.state.stage, WorkingOutIrrationalStage.recordThought);
    expect(cubit.state.spendRecordModel!.cognitiveDistortions, containsAll(['overgeneralization', 'catastrophizing']));
  });

  testWidgets('skipping the pattern step records none', (tester) async {
    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    await tapText(tester, 'НАЧАТЬ');
    await tapText(tester, 'ОСПОРИТЬ МЫСЛЬ');
    await tester.tap(find.byKey(const Key('distortions_skip')));
    await settle(tester);
    expect(cubit.state.stage, WorkingOutIrrationalStage.recordThought);
    expect(cubit.state.spendRecordModel!.cognitiveDistortions, isEmpty);
  });

  testWidgets('the whole way: thought, then action, saved, then thanks', (tester) async {
    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    await tapText(tester, 'НАЧАТЬ');
    await tapText(tester, 'ОСПОРИТЬ МЫСЛЬ');
    await tester.tap(find.byKey(const Key('distortions_skip')));
    await settle(tester);

    // the thought: why do I think so, and what would I rather think
    expect(find.text('Почему я так подумал?'), findsOneWidget);
    expect(find.text('Показать полностью'), findsWidgets); // the follow-up questions are folded
    await tester.enterText(find.byKey(const Key('why_text')), 'Так говорила мама');
    await tester.enterText(find.byKey(const Key('alt_text')), 'Я учусь, это нормально');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('record_done')));
    await tester.tap(find.byKey(const Key('record_done')));
    await settle(tester);
    expect(find.text('АЛЬТЕРНАТИВНАЯ МЫСЛЬ'), findsOneWidget);
    expect(find.textContaining('Я учусь, это нормально'), findsOneWidget);
    expect(repo.records, hasLength(1));
    expect(repo.records.single.whyThisThoughts, 'Так говорила мама');

    // on to the action
    await tapText(tester, 'ДАЛЕЕ');
    expect(find.text('АВТОМАТИЧЕСКОЕ ДЕЙСТВИЕ'), findsOneWidget);
    await tapText(tester, 'ОСПОРИТЬ ДЕЙСТВИЕ');
    await tester.enterText(find.byKey(const Key('why_text')), 'Хотелось спрятаться');
    await tester.enterText(find.byKey(const Key('alt_text')), 'Написать подруге');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('record_done')));
    await tester.tap(find.byKey(const Key('record_done')));
    await settle(tester);
    expect(find.text('АЛЬТЕРНАТИВНОЕ ДЕЙСТВИЕ'), findsOneWidget);
    await tapText(tester, 'ДАЛЕЕ');
    await settle(tester);

    // saved, marked as worked through, and the thanks page
    expect(repo.records.single.alternativeDo, 'Написать подруге');
    expect(repo.records.single.whyThisDo, 'Хотелось спрятаться');
    expect(repo.events.single.workingOut, isTrue);
    expect(find.text('СПАСИБО ТЕБЕ!'), findsOneWidget);
    expect(find.textContaining('Однако не останавливайся'), findsOneWidget);
  });

  testWidgets('a long thought folds and opens', (tester) async {
    await show(tester, tab(), 'ru', 1.3);
    await settle(tester);
    await tapText(tester, 'НАЧАТЬ');
    expect(find.text('Показать полностью'), findsOneWidget);
    await tester.tap(find.text('Показать полностью'));
    await settle(tester);
    expect(find.text('Свернуть'), findsOneWidget);
  });

  for (final lang in ['ru', 'en', 'es']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('no overflow on every page ($lang, x$scale)', (tester) async {
        await show(tester, tab(), lang, scale);
        await settle(tester);
        void ok() => expect(tester.takeException(), isNull);
        ok();
        cubit.fillSpendRecordModel(
            whyThisThoughts: 'Потому что так сказали',
            alternativeThoughts: 'Я могу ошибаться и учиться',
            whyThisDo: 'Хотелось спрятаться',
            alternativeDo: 'Позвонить подруге');
        for (final stage in [
          WorkingOutIrrationalStage.challengeThought,
          WorkingOutIrrationalStage.cognitiveDistortions,
          WorkingOutIrrationalStage.recordThought,
          WorkingOutIrrationalStage.alternativeThought,
          WorkingOutIrrationalStage.challengeDo,
          WorkingOutIrrationalStage.recordDo,
          WorkingOutIrrationalStage.alternativeDo,
          WorkingOutIrrationalStage.gratitude,
          WorkingOutIrrationalStage.alternative,
          WorkingOutIrrationalStage.initialStage,
        ]) {
          cubit.goToNextState(stage);
          await settle(tester);
          ok();
        }
      });
    }
  }

  testWidgets('accessibility on every page: targets, names, contrast', (tester) async {
    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    final handle = tester.ensureSemantics();
    Future<void> check() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }

    await check();
    cubit.fillSpendRecordModel(
        whyThisThoughts: 'Потому что так сказали',
        alternativeThoughts: 'Я могу ошибаться и учиться',
        whyThisDo: 'Хотелось спрятаться',
        alternativeDo: 'Позвонить подруге');
    for (final stage in [
      WorkingOutIrrationalStage.challengeThought,
      WorkingOutIrrationalStage.cognitiveDistortions,
      WorkingOutIrrationalStage.recordThought,
      WorkingOutIrrationalStage.alternativeThought,
      WorkingOutIrrationalStage.challengeDo,
      WorkingOutIrrationalStage.recordDo,
      WorkingOutIrrationalStage.alternativeDo,
      WorkingOutIrrationalStage.gratitude,
      WorkingOutIrrationalStage.alternative,
    ]) {
      cubit.goToNextState(stage);
      await settle(tester);
      await check();
    }
    handle.dispose();
  });

  testWidgets('pictures (set SPHERE_SHOTS to write them)', (tester) async {
    final dir = Platform.environment['SPHERE_SHOTS'];
    if (dir == null) return;
    Future<void> shot(String name) async {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
      await tester.pump(const Duration(milliseconds: 100));
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final img = await tester.runAsync(() => layer.toImage(Offset.zero & const Size(1080, 2400), pixelRatio: 1.0 / 3));
      final bytes = await tester.runAsync(() => img!.toByteData(format: ui.ImageByteFormat.png));
      File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    await show(tester, tab(), 'ru', 1.0);
    await settle(tester);
    await shot('irr_intro');
    cubit.fillSpendRecordModel(
        whyThisThoughts: 'Так говорила мама, и я привыкла так думать о себе.',
        alternativeThoughts: 'Я учусь, и ошибки часть этого. Это не делает меня плохой.',
        whyThisDo: 'Хотелось спрятаться',
        alternativeDo: 'Написать подруге');
    for (final e in {
      'irr_challenge': WorkingOutIrrationalStage.challengeThought,
      'irr_distortions': WorkingOutIrrationalStage.cognitiveDistortions,
      'irr_record': WorkingOutIrrationalStage.recordThought,
      'irr_alternative': WorkingOutIrrationalStage.alternativeThought,
      'irr_gratitude': WorkingOutIrrationalStage.gratitude,
    }.entries) {
      cubit.goToNextState(e.value);
      await settle(tester);
      await shot(e.key);
    }
  });
}
