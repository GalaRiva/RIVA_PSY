import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/for_you_actions.dart';
import 'package:riva_psy/core/services/personalization/for_you_engine.dart';
import 'package:riva_psy/core/services/personalization/for_you_samples.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/hub/sos_screen.dart';
import 'package:riva_psy/widgets/for_you_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_harness.dart';

// Every «Для вас» card and every answer path, in three languages, at the
// normal and the largest font: no overflow, no untranslated key, no unfilled
// placeholder.

class _Fake extends ForYouDelegate {
  final List<String> answers;
  const _Fake(this.answers);

  @override
  Future<void> answer(ForYouCard card, String answer) async => answers.add(answer);

  @override
  bool get free => false;

  @override
  Future<CatalogAudio?> audio(String group, String excludeKey) async => CatalogAudio(
      docId: group,
      group: group,
      title: 'Очень длинное название аудио практики, которое переносится',
      ruTitle: '',
      url: '',
      durationMs: 240000);

  @override
  Future<void> perform(BuildContext context, FyAction action, ForYouCard card, CatalogAudio? audio) async {}
}

ForYouCard _cardOf(ForYouSample s) {
  final picked = ForYouEngine.pick(s.input);
  if (picked?.type == s.expected) return picked!;
  return ForYouEngine.observations(s.input).firstWhere((c) => c.type == s.expected);
}

void _clean(WidgetTester tester, String reason) {
  expect(tester.takeException(), isNull, reason: reason);
  expect(find.textContaining('fy_'), findsNothing, reason: reason);
  expect(find.textContaining('{'), findsNothing, reason: reason);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpLayout);

  final samples = ForYouSamples.all(DateTime(2026, 12, 20, 21));

  for (final lang in ['ru', 'es', 'en']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('for you cards and answers: $lang at x$scale', (tester) async {
        SharedPreferences.setMockInitialValues({});
        for (final sample in samples) {
          final card = _cardOf(sample);
          for (final first in FyAnswer.of(card.type)) {
            if (first == FyAnswer.help || first == FyAnswer.open || first == FyAnswer.ok) continue;
            final reason = '$lang x$scale ${sample.expected.name} $first';
            final said = <String>[];
            // «Не сейчас» closes the route, so every case gets a fresh app.
            await tester.pumpWidget(const SizedBox());
            await show(
                tester,
                Scaffold(
                    body: Builder(builder: (context) {
                  final text = forYouText(card, courseTitle: 'После расставания. Вернуться к себе');
                  return ListView(key: UniqueKey(), children: [
                    ForYouCardTile(text: text, onTap: () {}),
                    ForYouSheet(key: UniqueKey(), card: card, text: text, delegate: _Fake(said)),
                  ]);
                })),
                lang,
                scale);
            _clean(tester, reason);
            final button = find.text('fy_a_$first'.tr());
            expect(button, findsOneWidget, reason: reason);
            await tester.ensureVisible(button);
            await tester.tap(button);
            await tester.pump(const Duration(milliseconds: 300));
            expect(said, [first], reason: reason);
            _clean(tester, reason);
            if (FyAnswer.asksWant(card.type, first)) {
              for (final want in FyWant.all) {
                final w = find.text('fy_want_$want'.tr());
                await tester.ensureVisible(w);
                await tester.tap(w);
                await tester.pump(const Duration(milliseconds: 300));
                _clean(tester, '$reason $want');
              }
            }
          }
        }
      });
    }
    testWidgets('"I feel bad now" shows what helped first: $lang', (tester) async {
      SharedPreferences.setMockInitialValues({
        'pers_practice_marks_v1':
            '[{"k":"panic/a","d":"audio","g":"panic","v":2,"t":${DateTime.now().millisecondsSinceEpoch}}]',
      });
      await show(
          tester,
          Scaffold(
              body: SosScreen(
                  onListen: () {},
                  catalogLoader: (l) async => const [
                        CatalogAudio(
                            docId: 'panic__a',
                            group: 'panic',
                            title: 'Дыхание при панике',
                            ruTitle: 'x',
                            url: 'https://x.test/audio/panic/a.mp3',
                            durationMs: 200000)
                      ])),
          lang,
          1.3);
      expect(tester.takeException(), isNull);
      expect(find.text('Дыхание при панике'), findsOneWidget);
      expect(find.text('FY_WHY_HELPED'), findsNothing);
    });
  }
}
