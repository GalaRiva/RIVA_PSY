import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:riva_psy/core/models/desire/desire.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/k22_screen.dart';
import 'package:riva_psy/presentation/main/path/what_happened_screen/repository.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/k26_screen.dart';
import 'package:riva_psy/presentation/main/path/with_who_happened_screen/repository.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/k27_screen.dart';
import 'package:riva_psy/presentation/main/path/what_emotion_screen/repository.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/k25_screen.dart';
import 'package:riva_psy/presentation/main/path/where_happened_screen/repository.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/desires_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/cubit/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/ui/super_quest_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/happiness_in_focus_page.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_harness.dart';

// Accessibility, checked by Flutter's own guidelines on the screens made
// calm: tap targets at least 48 dp, every tappable thing named, text contrast.

Future<List<EventModel>> _places() async => K25Repo().standartEventList;
Future<List<EventModel>> _events() async => K22Repo().standartEventList;
Future<List<EventModel>> _people() async => K26Repo().standartEventList;
Future<List<EventModel>> _emotions(int n) async => List.of(K27Repo().standardEventListOne);

void main() {
  setUpAll(setUpLayout);
  tearDown(Get.reset);

  Future<void> guidelines(WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  }

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(const Duration(milliseconds: 100));

  testWidgets('desires: intro', (tester) async {
    await show(tester, DesiresPage(loader: () async => <Desire>[], saver: (_) async {}), 'ru', 1.0);
    await guidelines(tester);
  });

  testWidgets('desires: stage 1 and its hint', (tester) async {
    await show(tester, DesiresPage(loader: () async => <Desire>[], saver: (_) async {}), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    await guidelines(tester);
    // the little «Подсказка» button is a full 48 dp target
    expect(tester.getSize(find.byType(DesireChip)).height, greaterThanOrEqualTo(48));
    await tester.tap(find.byType(DesireChip));
    await settle(tester);
    await guidelines(tester);
  });

  testWidgets('quest card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final c = SuperQuestCubit();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await show(tester, Scaffold(body: SuperQuestPage(cubit: c)), 'ru', 1.0);
    await guidelines(tester);
  });

  testWidgets('path: where (blocks, capsules)', (tester) async {
    Get.put(K25Controller(loader: _places));
    await show(tester, K25Screen(), 'ru', 1.0);
    await guidelines(tester);
  });

  for (final lang in ['en', 'es']) {
    testWidgets('path: where, $lang, large text', (tester) async {
      Get.put(K25Controller(loader: _places));
      await show(tester, K25Screen(), lang, 1.3);
      await guidelines(tester);
    });
  }

  testWidgets('path: what happened', (tester) async {
    Get.put(K22Controller(loader: _events));
    await show(tester, K22Screen(), 'ru', 1.0);
    await guidelines(tester);
  });

  testWidgets('path: with whom', (tester) async {
    Get.put(K26Controller(loader: _people));
    await show(tester, K26Screen(), 'ru', 1.0);
    await guidelines(tester);
  });

  testWidgets('desires: stages 2 and 3', (tester) async {
    await show(tester, DesiresPage(loader: () async => <Desire>[], saver: (_) async {}), 'ru', 1.0);
    await tester.tap(find.text('НАЧАТЬ'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('desire_text')), 'Чай');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    await guidelines(tester);
    await tester.enterText(find.byKey(const Key('desire_details')), 'Зелёный, с мятой');
    await settle(tester);
    await tester.tap(find.text('Сохранить'));
    await settle(tester);
    await guidelines(tester);
  });

  testWidgets('path: emotion tiles and a family sheet', (tester) async {
    Get.put(K27Controller(loader: _emotions));
    await show(tester, K27Screen(), 'ru', 1.0);
    await guidelines(tester);
    await tester.tap(find.byKey(const ValueKey('fam_fam1'), skipOffstage: false).first);
    await settle(tester);
    await guidelines(tester);
  });
}
