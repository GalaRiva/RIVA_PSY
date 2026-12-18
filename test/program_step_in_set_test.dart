import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/data/course_flow.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/data/course_progress_store.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/models/course.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The next step of a program the person is going through may close a longer
// set: which step, and when it is left out.

Course _course(String id) =>
    Course.fromJson(jsonDecode(File('assets/courses/$id.json').readAsStringSync()) as Map<String, dynamic>, 'ru');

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

CourseProgress _begun(Course c, {List<String> started = const [], List<String> done = const [], String day = '2026-12-01'}) {
  final p = CourseProgress();
  p.applyRequired({});
  for (final id in started) {
    p.step(id).started = true;
    p.opened.putIfAbsent(day, () => []).add(id);
  }
  for (final id in done) {
    final s = p.step(id);
    s.started = true;
    s.audioDone = true;
    s.taskDone = true;
    s.completedOn = day;
  }
  return p;
}

final _now = DateTime(2026, 12, 2, 20);
const _prog = SetProgramStep(courseId: 'return_to_self', stepId: 'thoughts', title: 'Мысли', courseTitle: 'Вернуться к себе', minutes: 9);

DailySet _build(SetInput i, {SetProgramStep? program, bool free = false}) => DailySetBuilder.build(
    input: i, catalog: _catalog(), marks: const [], recent: const {}, now: _now, writing: true, free: free, program: program);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('which step is offered', () {
    final c = _course('return_to_self');

    test('a program that was never begun offers nothing', () {
      expect(programStepForSet([c], {c.id: CourseProgress()}), isNull);
      expect(programStepForSet([c], {}), isNull);
    });

    test('a step already started comes first, then the next one in order', () {
      final started = programStepForSet([c], {c.id: _begun(c, started: ['traps'])})!;
      expect(started.step.id, 'traps');
      // Nothing started, the first numbered step done: the next numbered one, if the pace allows.
      final after = programStepForSet([c], {c.id: _begun(c, done: ['urge'])})!;
      expect(after.step.id, 'thoughts');
      expect(after.step.number, isNotNull);
    });

    test('the pace of the program is kept: a new step is not offered after today\'s was opened', () {
      final today = CourseProgress.dayKey(DateTime.now());
      final p = _begun(c, done: ['urge'], day: today);
      p.opened[today] = ['thoughts'];
      p.step('thoughts').started = false;
      expect(programStepForSet([c], {c.id: p}), isNull);
    });

    test('the night box, toolbox steps and finished steps are never offered', () {
      final all = c.steps.where((s) => s.number != null && s.special == null && !s.night && !s.alwaysAvailable).map((s) => s.id);
      final p = _begun(c, done: all.toList());
      expect(programStepForSet([c], {c.id: p}), isNull);
      // Only the night box and a toolbox step were opened: the offer is an ordinary numbered step.
      final one = programStepForSet([c], {c.id: _begun(c, started: ['night', 'wave'])})!;
      expect(['night', 'wave', 'loss', 'slip', 'evening'].contains(one.step.id), isFalse);
      expect(one.step.number, isNotNull);
    });

    test('with two programs begun, the one touched most recently wins', () {
      final a = _course('return_to_self');
      final b = _course('depression_support');
      final first = b.steps.firstWhere((s) => s.number != null && s.special == null && !s.night && !s.alwaysAvailable);
      final pa = _begun(a, started: ['traps'], day: '2026-11-20');
      final pb = _begun(b, started: [first.id], day: '2026-12-01');
      expect(programStepForSet([a, b], {a.id: pa, b.id: pb})!.course.id, b.id);
      final pa2 = _begun(a, started: ['traps'], day: '2026-12-01');
      final pb2 = _begun(b, started: [first.id], day: '2026-11-01');
      expect(programStepForSet([a, b], {a.id: pa2, b.id: pb2})!.course.id, a.id);
    });

    test('the offer carries the step title and minutes as plain texts', () {
      final o = programStepForSet([c], {c.id: _begun(c, started: ['traps'])})!;
      final r = o.toSetStep();
      expect([r.courseId, r.stepId, r.minutes], ['return_to_self', 'traps', o.step.minutes]);
      expect(r.title, isNotEmpty);
      expect(r.courseTitle, isNotEmpty);
    });
  });

  group('when the set takes it', () {
    test('long enough, some energy, not very hard: it closes the set instead of the writing practice', () {
      final set = _build(const SetInput(hard: 2, energy: 3, minutes: 25), program: _prog);
      expect(set.items.last.type, SetItem.program);
      expect(set.items.any((i) => i.type == SetItem.write), isFalse);
      expect(set.items.last.programStep!.stepId, 'thoughts');
      // the step's minutes are set aside, so the set still fits what was asked
      expect(set.totalMinutes, lessThanOrEqualTo(25 + 1));
    });

    test('never when very hard, restless, tired, in a panic, short, on the free plan, or when it does not fit', () {
      bool has(DailySet s) => s.items.any((i) => i.type == SetItem.program);
      expect(has(_build(const SetInput(hard: 3, energy: 3, minutes: 25), program: _prog)), isFalse);
      expect(has(_build(const SetInput(hard: 2, energy: 4, minutes: 25), program: _prog)), isFalse);
      expect(has(_build(const SetInput(hard: 2, energy: 1, minutes: 25), program: _prog)), isFalse);
      expect(has(_build(const SetInput(hard: 2, energy: 3, minutes: 25, emotion: 'panic'), program: _prog)), isFalse);
      expect(has(_build(const SetInput(hard: 2, energy: 3, minutes: 7), program: _prog)), isFalse);
      expect(has(_build(const SetInput(hard: 2, energy: 3, minutes: 25), program: _prog, free: true)), isFalse);
      // 15 minutes: a 9-minute step fits (6 are left), a 10-minute one does not
      expect(has(_build(const SetInput(hard: 2, energy: 3, minutes: 15), program: _prog)), isTrue);
      const long = SetProgramStep(courseId: 'c', stepId: 's', title: 't', courseTitle: 'c', minutes: 10);
      expect(has(_build(const SetInput(hard: 2, energy: 3, minutes: 15), program: long)), isFalse);
    });

    test('without a program the set is what it was (writing practice included)', () {
      final set = _build(const SetInput(hard: 2, energy: 3, minutes: 25));
      expect(set.items.any((i) => i.type == SetItem.write), isTrue);
      expect(set.items.any((i) => i.type == SetItem.program), isFalse);
    });

    test('the program step does not hold the set open', () {
      final set = _build(const SetInput(hard: 2, energy: 3, minutes: 25), program: _prog);
      expect(set.items.last.key, 'program:return_to_self:thoughts');
    });
  });

  group('repeating a set with a program step', () {
    const input = SetInput(hard: 2, energy: 3, minutes: 25);
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('the step comes back while it is still the one offered; otherwise only that item is dropped', () async {
      final set = _build(input, program: _prog);
      await DailySetStore.saveLastSet(set, input, now: _now);
      final kept = (await DailySetStore.lastSet(_catalog(),
          now: _now, programStep: (c, s) => c == 'return_to_self' && s == 'thoughts' ? _prog : null))!;
      expect(kept.set.items.last.programStep!.title, 'Мысли');
      final dropped = (await DailySetStore.lastSet(_catalog(), now: _now, programStep: (c, s) => null))!;
      expect(dropped.set.items.any((i) => i.type == SetItem.program), isFalse);
      expect(dropped.set.items.where((i) => i.type == SetItem.audio), isNotEmpty);
      // nothing to look the step up with: dropped as well
      final none = (await DailySetStore.lastSet(_catalog(), now: _now))!;
      expect(none.set.items.any((i) => i.type == SetItem.program), isFalse);
    });
  });
}
