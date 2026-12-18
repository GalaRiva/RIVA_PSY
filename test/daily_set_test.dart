import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/core/services/personalization/diary_signal.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

final _now = DateTime(2026, 12, 2, 20);

DayEventModel _day(String key, DateTime at, {int intensity = 8, EmotionInDayEvent kind = EmotionInDayEvent.NEGATIVE}) =>
    DayEventModel(
        date: at, emotionIntensity: intensity, emotionInDayEvent: kind, whatEmotion: [EventModel(key, '', key)]);

DailySet _build(SetInput i,
        {List<PracticeMark> marks = const [],
        Map<String, double> diary = const {},
        Map<String, int> recent = const {},
        bool free = false,
        Set<String> exclude = const {},
        int variant = 0}) =>
    DailySetBuilder.build(
        input: i, catalog: _catalog(), marks: marks, recent: recent, diary: diary, now: _now, writing: true, free: free, exclude: exclude, variant: variant);

PracticeMark _mark(String group, int v, {int hour = 20}) => PracticeMark(
    key: '$group/x', kind: PracticeKind.audio, group: group, minutes: 5, verdict: v, at: DateTime(2026, 12, 1, hour));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every combination gives a non-empty set that fits the minutes (one minute of slack)', () {
    for (final hard in [1, 2, 3]) {
      for (final energy in [1, 2, 3]) {
        for (final minutes in [3, 7, 15, 25]) {
          for (final emotion in [null, 'panic', 'wrath', 'depression', 'loneliness']) {
            for (final free in [false, true]) {
              final s = _build(SetInput(hard: hard, energy: energy, minutes: minutes, emotion: emotion), free: free);
              final reason = 'h$hard e$energy m$minutes $emotion free=$free';
              expect(s.items, isNotEmpty, reason: reason);
              expect(s.totalMinutes, lessThanOrEqualTo(minutes + 1), reason: reason);
              final audios = s.items.where((i) => i.type == SetItem.audio).toList();
              expect(audios.map((a) => a.audioItem!.docId).toSet().length, audios.length, reason: reason);
              if (free) expect(audios.every((a) => a.audioItem!.group == 'panic'), isTrue, reason: reason);
            }
          }
        }
      }
    }
  });

  test('very hard: breathing first, calm groups, no long audio, at most two audios', () {
    final s = _build(const SetInput(hard: 3, energy: 1, minutes: 25));
    expect(s.items.first.type, SetItem.breath);
    final audios = s.items.where((i) => i.type == SetItem.audio).toList();
    expect(audios.length, lessThanOrEqualTo(2));
    for (final a in audios) {
      expect(a.audioItem!.minutes, lessThanOrEqualTo(6));
      expect(const ['panic', 'fear2', 'meditation', 'sorrow', 'loneliness', 'lostness'], contains(a.audioItem!.group));
    }
  });

  test('3 minutes: breathing alone when it is hard, one short audio when it is bearable', () {
    final hard = _build(const SetInput(hard: 2, energy: 2, minutes: 3));
    expect(hard.items.map((i) => i.type), [SetItem.breath]);
    final ok = _build(const SetInput(hard: 1, energy: 2, minutes: 3));
    expect(ok.items.length, 1);
    expect(ok.totalMinutes, lessThanOrEqualTo(4));
  });

  test('the chosen emotion decides the group; depression only when asked for', () {
    final s = _build(const SetInput(hard: 2, energy: 2, minutes: 15, emotion: 'wrath'));
    expect(s.items.where((i) => i.type == SetItem.audio).first.audioItem!.group, 'wrath');
    for (final emotion in [null, 'wrath', 'panic']) {
      final r = _build(SetInput(hard: 1, energy: 3, minutes: 25, emotion: emotion));
      expect(r.items.where((i) => i.audioItem != null).any((i) => i.audioItem!.group == 'depression'), isFalse);
    }
    final dep = _build(const SetInput(hard: 2, energy: 2, minutes: 7, emotion: 'depression'));
    expect(dep.items.where((i) => i.type == SetItem.audio).first.audioItem!.group, 'depression');
  });

  test('never program or introduction audios', () {
    final s = _build(const SetInput(hard: 1, energy: 3, minutes: 25));
    for (final i in s.items.where((i) => i.audioItem != null)) {
      expect(i.audioItem!.group.startsWith('program_'), isFalse);
      expect(i.audioItem!.group, isNot('introduction'));
    }
  });

  test('by your marks: a group that kept helping comes first and says so', () {
    const input = SetInput(hard: 2, energy: 2, minutes: 15);
    final marks = [for (var i = 0; i < 5; i++) _mark('guilt', 2)];
    final s = _build(input, marks: marks);
    final first = s.items.firstWhere((i) => i.type == SetItem.audio);
    expect(first.audioItem!.group, 'guilt');
    expect(first.reason, 'helps');
    // a group that did not help is not pushed up
    final bad = [for (var i = 0; i < 5; i++) _mark('guilt', 0)];
    final s2 = _build(input, marks: bad);
    expect(s2.items.firstWhere((i) => i.type == SetItem.audio).audioItem!.group, isNot('guilt'));
  });

  test('what was started in the last three days is held back', () {
    const input = SetInput(hard: 2, energy: 2, minutes: 7);
    final first = _build(input).items.firstWhere((i) => i.type == SetItem.audio).audioItem!;
    final next = _build(input, recent: {first.docId: _now.millisecondsSinceEpoch - 3600000})
        .items
        .firstWhere((i) => i.type == SetItem.audio)
        .audioItem!;
    expect(next.docId, isNot(first.docId));
  });

  test('same answers on the same day give the same set; "another one" gives a different audio', () {
    const input = SetInput(hard: 2, energy: 2, minutes: 15);
    final a = _build(input);
    final b = _build(input);
    expect(a.items.map((i) => i.key), b.items.map((i) => i.key));
    final firstAudio = a.items.firstWhere((i) => i.type == SetItem.audio).audioItem!.docId;
    final c = _build(input, exclude: {firstAudio});
    expect(c.items.map((i) => i.key), isNot(contains(firstAudio)));
  });

  test('the diary: recent negative entries become group weights, old and positive ones do not', () {
    final g = DiarySignal.recentGroups([
      _day('anxiety', _now.subtract(const Duration(hours: 3))),
      _day('worry', _now.subtract(const Duration(days: 1))),
      _day('anger_rage', _now.subtract(const Duration(days: 6)), intensity: 4),
      _day('sadness', _now.subtract(const Duration(days: 20))), // too old
      _day('joy', _now.subtract(const Duration(hours: 1)), kind: EmotionInDayEvent.POSITIVE),
      _day('unknown_key', _now.subtract(const Duration(hours: 1))),
    ], _now);
    expect(g['fear2'], 1.0);
    expect(g['wrath'], lessThan(0.3));
    expect(g.containsKey('sorrow'), isFalse);
    expect(DiarySignal.recentGroups([], _now), isEmpty);
  });

  test('nothing named: the diary tilts the set towards what the person noted lately, and says so', () {
    const input = SetInput(hard: 2, energy: 2, minutes: 7);
    final s = _build(input, diary: {'loneliness': 1.0});
    final first = s.items.firstWhere((i) => i.type == SetItem.audio);
    expect(first.audioItem!.group, 'loneliness');
    expect(first.reason, 'diary');
    // a named emotion wins over the diary
    final named = _build(const SetInput(hard: 2, energy: 2, minutes: 7, emotion: 'wrath'), diary: {'loneliness': 1.0});
    expect(named.items.firstWhere((i) => i.type == SetItem.audio).audioItem!.group, 'wrath');
  });

  test('a writing practice closes a longer set: by emotion, never when very hard, tired or free', () {
    SetItem? write(DailySet s) {
      final w = s.items.where((i) => i.type == SetItem.write).toList();
      return w.isEmpty ? null : w.single;
    }

    final wrath = _build(const SetInput(hard: 2, energy: 2, minutes: 15, emotion: 'wrath'));
    expect(wrath.items.last.type, SetItem.write);
    expect([write(wrath)!.writeKind, write(wrath)!.topic], ['journal', 'anger_iceberg']);
    expect(wrath.totalMinutes, lessThanOrEqualTo(16));
    // no topic of its own: Желания / Счастье в фокусе
    expect(write(_build(const SetInput(hard: 1, energy: 3, minutes: 25)))!.writeKind, isIn(['desires', 'happiness']));
    for (final input in const [
      SetInput(hard: 3, energy: 3, minutes: 25, emotion: 'wrath'),
      SetInput(hard: 2, energy: 1, minutes: 25, emotion: 'wrath'),
      SetInput(hard: 2, energy: 2, minutes: 7, emotion: 'wrath'),
      SetInput(hard: 2, energy: 2, minutes: 15, emotion: 'panic'),
    ]) {
      expect(write(_build(input)), isNull, reason: '${input.toJson()}');
    }
    expect(write(_build(const SetInput(hard: 2, energy: 2, minutes: 15, emotion: 'wrath'), free: true)), isNull);
  });

  test('the last answers and recent starts stay on the phone and can be cleared', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await DailySetStore.last(), isNull);
    await DailySetStore.saveLast(const SetInput(hard: 3, energy: 1, minutes: 7, emotion: 'panic'));
    final l = (await DailySetStore.last())!;
    expect([l.hard, l.energy, l.minutes, l.emotion], [3, 1, 7, 'panic']);
    await DailySetStore.markStarted('panic__x', now: _now);
    await DailySetStore.markStarted('old', now: _now.subtract(const Duration(days: 9)));
    final r = await DailySetStore.recent();
    expect(r.keys, contains('panic__x'));
    await DailySetStore.clear();
    expect(await DailySetStore.last(), isNull);
    expect(await DailySetStore.recent(), isEmpty);
  });

  group('the same set again', () {
    const input = SetInput(hard: 2, energy: 3, minutes: 25);

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('a saved set comes back as it was, with the day it was made', () async {
      final set = _build(input);
      expect(set.items.any((i) => i.type == SetItem.write), isTrue);
      await DailySetStore.saveLastSet(set, input, now: _now);
      final back = (await DailySetStore.lastSet(_catalog(), now: _now.add(const Duration(days: 1))))!;
      expect(back.set.items.map((i) => i.key).toList(), set.items.map((i) => i.key).toList());
      expect(back.set.items.map((i) => i.minutes).toList(), set.items.map((i) => i.minutes).toList());
      expect(back.set.items.map((i) => i.reason).toList(), set.items.map((i) => i.reason).toList());
      expect(back.input.hard, 2);
      expect(back.input.energy, 3);
      expect(back.input.minutes, 25);
      expect(back.daysAgo(_now.add(const Duration(days: 1))), 1);
      expect(back.daysAgo(_now.add(const Duration(days: 3))), 3);
    });

    test('nothing to repeat: no set yet, or it is older than a week', () async {
      expect(await DailySetStore.lastSet(_catalog(), now: _now), isNull);
      await DailySetStore.saveLastSet(_build(input), input, now: _now);
      expect(await DailySetStore.lastSet(_catalog(), now: _now.add(const Duration(days: 7))), isNotNull);
      expect(await DailySetStore.lastSet(_catalog(), now: _now.add(const Duration(days: 8))), isNull);
    });

    test('an audio that left the catalog means nothing is offered', () async {
      final set = _build(input);
      await DailySetStore.saveLastSet(set, input, now: _now);
      final gone = set.items.firstWhere((i) => i.audioItem != null).audioItem!.docId;
      final catalog = _catalog().where((a) => a.docId != gone).toList();
      expect(await DailySetStore.lastSet(catalog, now: _now), isNull);
    });

    test('a person who is no longer on the paid plan is not offered what they cannot play', () async {
      final paid = _build(input);
      await DailySetStore.saveLastSet(paid, input, now: _now);
      expect(await DailySetStore.lastSet(_catalog(), free: true, now: _now), isNull);
      // A free set (panic audio and breathing only) can be repeated on the free plan.
      const calm = SetInput(hard: 3, energy: 1, minutes: 7);
      final free = _build(calm, free: true);
      await DailySetStore.saveLastSet(free, calm, now: _now);
      final back = await DailySetStore.lastSet(_catalog(), free: true, now: _now);
      expect(back, isNotNull);
      expect(back!.set.items.every((i) => i.audioItem == null || DailySetBuilder.freeGroups.contains(i.audioItem!.group)),
          isTrue);
    });

    test('"another one" is what gets repeated, and one button erases it', () async {
      final set = _build(input);
      final i = set.items.indexWhere((x) => x.audioItem != null);
      final other = DailySetBuilder.replacement(
          input: input,
          catalog: _catalog(),
          marks: const [],
          recent: const {},
          now: _now,
          maxMinutes: set.items[i].minutes,
          exclude: {for (final x in set.items) if (x.audioItem != null) x.audioItem!.docId})!;
      final items = List<SetItem>.from(set.items)..[i] = other;
      await DailySetStore.saveLastSet(DailySet(items), input, now: _now);
      final back = (await DailySetStore.lastSet(_catalog(), now: _now))!;
      expect(back.set.items[i].key, other.key);
      expect(back.set.items[i].key, isNot(set.items[i].key));
      await DailySetStore.clear();
      expect(await DailySetStore.lastSet(_catalog(), now: _now), isNull);
    });
  });
}
