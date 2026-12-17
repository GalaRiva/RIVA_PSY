import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/models/body_parts_model.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/presentation/main/path/additional_emotions_screen/controller.dart';
import 'package:riva_psy/presentation/main/path/what_body_parts_screen/k32_model.dart';
import 'package:riva_psy/presentation/main/path/what_body_parts_screen/repository.dart';
import 'package:riva_psy/widgets/custom_button.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';

import 'layout_harness.dart';

Map<String, dynamic> _lang(String tag) =>
    jsonDecode(File('assets/translations/$tag.json').readAsStringSync()) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpLayout);

  test('only the chosen sensation is read, in whatever language the entry was made', () {
    final all = [_lang('ru-RU'), _lang('en-US'), _lang('es-ES')];
    for (final part in K32Repo().standardEventList) {
      final keys = part.whatHurtsKeys!;
      for (final seed in all) {
        // the list as it was stored on a phone whose first language was [seed]
        final stored = BodyPartsModel(
            key: part.key,
            bodyPart: seed[part.bodyPartKey ?? part.key] as String,
            whatHurts: [for (final k in keys) seed[k] as String],
            whatHurtsKeys: keys);
        for (final shown in all) {
          for (final key in keys) {
            final word = shown[key] as String;
            final got = K32Model(stored, word).sensation(all);
            // two options may share a word in one language; then either is right
            expect(shown[got], word, reason: '${part.key} $key');
          }
        }
        expect(K32Model(stored, stored.bodyPart).sensation(all), isNull);
      }
    }
  });

  testWidgets('emotion intensity: an untouched circle saves what it shows', (tester) async {
    final saved = <int>[];
    final controller = Get.put(K31Controller());
    await show(
        tester,
        Scaffold(
            body: Builder(builder: (context) {
          return TextButton(
              onPressed: () => controller.showEmotionIntensityDialog(context, controller, 'x', DayEventModel(),
                  onSave: (e) => saved.add(e.emotionIntensity)),
              child: const Text('open'));
        })),
        'ru',
        1.0);

    Future<void> open() async {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> acceptAndClose() async {
      await tester.tap(find.byType(CustomButton));
      await tester.pump();
      Navigator.of(tester.element(find.byType(CustomButton))).pop();
      await tester.pumpAndSettle();
    }

    await open();
    expect(tester.widget<SleekCircularSlider>(find.byType(SleekCircularSlider)).initialValue, 5);
    await acceptAndClose();
    expect(saved.last, 5);

    // a chosen value is saved as chosen
    await open();
    tester.widget<SleekCircularSlider>(find.byType(SleekCircularSlider)).onChangeEnd!(8);
    await tester.pumpAndSettle();
    await acceptAndClose();
    expect(saved.last, 8);

    // and does not stick to the next entry
    await open();
    await acceptAndClose();
    expect(saved.last, 5);
    Get.delete<K31Controller>();
  });
}
