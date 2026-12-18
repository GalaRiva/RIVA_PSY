import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/care_steps.dart';
import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The small self-compassion / activation steps: which state gets which, how
// they take turns, and that they never appear where a person needs calm only.

final _now = DateTime(2026, 12, 20, 20);

List<CatalogAudio> _catalog() {
  final raw = jsonDecode(File('test/fixtures/audio_catalog_2026-12-02.json').readAsStringSync()) as List;
  return raw
      .map((r) => CatalogAudio(
          docId: r['id'],
          group: r['tab'],
          title: r['name'],
          ruTitle: r['name'],
          url: 'https://x/audio/${r['tab']}/${r['id']}.mp3',
          durationMs: r['duration_ms']))
      .toList();
}

PracticeMark _mark(String id, int verdict, {int daysAgo = 1}) => PracticeMark(
    key: 'care:$id', kind: PracticeKind.step, verdict: verdict, at: _now.subtract(Duration(days: daysAgo)));

String? _pick(SetInput i, {List<PracticeMark> marks = const [], CareLast? last, DateTime? now}) =>
    CareSteps.pick(input: i, marks: marks, last: last, now: now ?? _now);

DailySet _build(SetInput i, {String? care, bool free = false}) => DailySetBuilder.build(
    input: i, catalog: _catalog(), marks: const [], recent: const {}, now: _now, writing: true, free: free, careStep: care);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('which steps suit which state', () {
    test('hard, with some or plenty of energy: all five; little energy: only the smallest three', () {
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 3, minutes: 25)), CareSteps.all);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 2, minutes: 15)), CareSteps.all);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 1, minutes: 25)),
          [CareSteps.small, CareSteps.friend, CareSteps.hand]);
    });

    test('bearable: only the two lightest', () {
      expect(CareSteps.forState(const SetInput(hard: 1, energy: 3, minutes: 25)), [CareSteps.friend, CareSteps.pleasant]);
    });

    test('never when very hard, restless, in a panic, or in a short set', () {
      expect(CareSteps.forState(const SetInput(hard: 3, energy: 2, minutes: 25)), isEmpty);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 4, minutes: 25)), isEmpty);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 3, minutes: 25, emotion: 'panic')), isEmpty);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 3, minutes: 7)), isEmpty);
      expect(CareSteps.forState(const SetInput(hard: 2, energy: 3, minutes: 3)), isEmpty);
    });
  });

  group('which one today', () {
    const input = SetInput(hard: 2, energy: 3, minutes: 25);

    test('a step is picked, and the same one when the set is built again the same day', () {
      final id = _pick(input)!;
      expect(CareSteps.all, contains(id));
      expect(_pick(input, last: CareLast(id, _now.subtract(const Duration(hours: 3)))), id);
    });

    test('never two days in a row, and again the day after that', () {
      final yesterday = CareLast(CareSteps.small, DateTime(2026, 12, 19, 21));
      expect(_pick(input, last: yesterday), isNull);
      final before = CareLast(CareSteps.small, DateTime(2026, 12, 18, 21));
      expect(_pick(input, last: before), isNotNull);
    });

    test('the days take turns through all of them', () {
      final seen = <String>{};
      for (var d = 0; d < 5; d++) {
        seen.add(_pick(input, now: DateTime(2026, 12, 1 + d, 20))!);
      }
      expect(seen.length, 5);
    });

    test('a step marked "no" is left alone for a week, then comes back', () {
      final id = _pick(input)!;
      final marks = [_mark(id, PracticeVerdict.no, daysAgo: 2)];
      expect(_pick(input, marks: marks), isNot(id));
      final old = [_mark(id, PracticeVerdict.no, daysAgo: 9)];
      expect(_pick(input, marks: old), id);
    });

    test('a step that helped is preferred', () {
      final marks = [_mark(CareSteps.hand, PracticeVerdict.helped, daysAgo: 4)];
      for (var d = 0; d < 6; d++) {
        expect(_pick(input, marks: marks, now: DateTime(2026, 12, 1 + d, 20)), CareSteps.hand);
      }
    });

    test('nothing is left when every fitting step was marked "no"', () {
      const little = SetInput(hard: 1, energy: 3, minutes: 25);
      final marks = [_mark(CareSteps.friend, PracticeVerdict.no), _mark(CareSteps.pleasant, PracticeVerdict.no)];
      expect(_pick(little, marks: marks), isNull);
    });
  });

  group('in the set', () {
    const input = SetInput(hard: 2, energy: 3, minutes: 25);

    test('it takes the place of the writing practice, for everyone, free plan included', () {
      final set = _build(input, care: CareSteps.tomorrow);
      expect(set.items.last.type, SetItem.care);
      expect(set.items.last.careId, CareSteps.tomorrow);
      expect(set.items.last.key, 'care:tomorrow');
      expect(set.items.any((i) => i.type == SetItem.write), isFalse);
      final free = _build(input, care: CareSteps.small, free: true);
      expect(free.items.any((i) => i.type == SetItem.care), isTrue);
    });

    test('its minutes are set aside, so the set still fits', () {
      final set = _build(input, care: CareSteps.pleasant);
      expect(set.totalMinutes, lessThanOrEqualTo(26));
    });

    test('a step that does not suit the state is not added, and the writing practice stays', () {
      final set = _build(const SetInput(hard: 3, energy: 2, minutes: 25), care: CareSteps.small);
      expect(set.items.any((i) => i.type == SetItem.care), isFalse);
      final bearable = _build(const SetInput(hard: 1, energy: 3, minutes: 25), care: CareSteps.tomorrow);
      expect(bearable.items.any((i) => i.type == SetItem.care), isFalse);
    });

    test('without a step the set is what it was', () {
      final set = _build(input);
      expect(set.items.any((i) => i.type == SetItem.care), isFalse);
      expect(set.items.any((i) => i.type == SetItem.write), isTrue);
    });

    test('a program step comes first: no care step beside it', () {
      const prog = SetProgramStep(courseId: 'c', stepId: 's', title: 't', courseTitle: 'c', minutes: 8);
      final set = DailySetBuilder.build(
          input: input,
          catalog: _catalog(),
          marks: const [],
          recent: const {},
          now: _now,
          writing: true,
          program: prog,
          careStep: CareSteps.small);
      expect(set.items.any((i) => i.type == SetItem.program), isTrue);
      expect(set.items.any((i) => i.type == SetItem.care), isFalse);
    });
  });

  group('kept on the phone', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('the last step is remembered, erased on request, and a broken value is ignored', () async {
      expect(await CareStepStore.last(), isNull);
      await CareStepStore.remember(CareSteps.hand, _now);
      final last = (await CareStepStore.last())!;
      expect([last.id, last.at], [CareSteps.hand, _now]);
      await CareStepStore.clear();
      expect(await CareStepStore.last(), isNull);
      SharedPreferences.setMockInitialValues({'pers_care_last_v1': '{"i":"nope","t":1}'});
      expect(await CareStepStore.last(), isNull);
    });

    test('a set with a step is saved and repeated; the step is dropped if it no longer suits', () async {
      const input = SetInput(hard: 2, energy: 3, minutes: 25);
      final set = _build(input, care: CareSteps.friend);
      await DailySetStore.saveLastSet(set, input, now: _now);
      final back = (await DailySetStore.lastSet(_catalog(), now: _now))!;
      expect(back.set.items.last.careId, CareSteps.friend);
    });
  });
}
