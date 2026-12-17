import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/core/services/personalization/for_you_actions.dart';
import 'package:riva_psy/core/services/personalization/for_you_engine.dart';
import 'package:riva_psy/core/services/personalization/for_you_samples.dart';
import 'package:riva_psy/core/services/personalization/for_you_store.dart';
import 'package:riva_psy/core/services/personalization/practice_log.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/core/services/personalization/practice_signals.dart';
import 'package:riva_psy/core/services/personalization/proven_practice.dart';
import 'package:shared_preferences/shared_preferences.dart';

// «Для вас»: every rule fires on its own history, and stays quiet when the
// history does not really support it.

final now = DateTime(2026, 12, 20, 21);

DayEventModel e(int ago,
        {String emotion = 'resentment',
        int hour = 14,
        int feel = 5,
        int intensity = 5,
        bool negative = true,
        String? happened,
        String? body,
        bool workedOut = false}) =>
    ForYouSamples.entry(now, ago,
        emotion: emotion,
        hour: hour,
        feel: feel,
        intensity: intensity,
        negative: negative,
        happened: happened,
        body: body,
        workedOut: workedOut);

ForYouInput input(
        {List<DayEventModel> events = const [],
        List<PracticeEvent> log = const [],
        List<ForYouShown> history = const [],
        Map<String, DateTime> mutes = const {},
        OpenStep? step,
        bool on = true}) =>
    ForYouInput(
        now: now, events: events, log: log, history: history, mutes: mutes, openStep: step, questionsOn: on);

ForYouShown shown(String id, int ago, {String group = '', String? answer}) =>
    ForYouShown(id, now.subtract(Duration(days: ago)), group: group, answer: answer);

List<ForYouType> observed(List<DayEventModel> events) =>
    ForYouEngine.observations(input(events: events)).map((c) => c.type).toList();

CatalogAudio a(String group, String slug, {int minutes = 4}) => CatalogAudio(
    docId: '${group}__$slug',
    group: group,
    title: slug,
    ruTitle: slug,
    url: 'https://x.r2.dev/audio/$group/$slug.mp3',
    durationMs: minutes * 60000);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every review sample shows the card it is meant to', () {
    for (final s in ForYouSamples.all(now)) {
      final picked = ForYouEngine.pick(s.input);
      final types = [if (picked != null) picked.type, ...ForYouEngine.observations(s.input).map((c) => c.type)];
      expect(types, contains(s.expected), reason: s.title);
    }
  });

  group('short term', () {
    test('a practice is asked about one or two days later, not the same day or later', () {
      for (final ago in [0, 1, 2, 3]) {
        final card = ForYouEngine.pick(input(log: [ForYouSamples.audio(now, ago, 'resentment')]));
        expect(card?.type, ago == 1 || ago == 2 ? ForYouType.practiceFollow : null, reason: '$ago');
      }
    });

    test('meditations, programs and short unknown themes are not asked about', () {
      for (final g in ['meditation', 'introduction', 'program_return_slip', '']) {
        expect(ForYouEngine.pick(input(log: [ForYouSamples.audio(now, 1, g)])), isNull, reason: g);
      }
    });

    test('intensity 10 counts only for entries made after the control stopped saving it by default', () {
      // an entry from yesterday, with unknown or later cut-off: not counted
      expect(ForYouEngine.heavy(e(1, intensity: 10, feel: 5)), isFalse);
      expect(ForYouEngine.heavy(e(1, intensity: 10, feel: 5), tenCountsFrom: now), isFalse);
      // the cut-off was two days ago: yesterday's entry is a real choice
      final from = now.subtract(const Duration(days: 2));
      expect(ForYouEngine.heavy(e(1, intensity: 10, feel: 5), tenCountsFrom: from), isTrue);
      expect(ForYouEngine.heavy(e(3, intensity: 10, feel: 5), tenCountsFrom: from), isFalse);
      expect(ForYouEngine.heavy(e(1, intensity: 10, feel: 5, negative: false), tenCountsFrom: from), isFalse);
      expect(ForYouEngine.heavy(e(1, intensity: 7, feel: 5), tenCountsFrom: from), isFalse);
      expect(ForYouEngine.heavy(e(1, intensity: 8, feel: 5)), isTrue);
      expect(ForYouEngine.heavy(e(1, intensity: 5, feel: 3)), isTrue);
      expect(ForYouEngine.heavy(e(1, intensity: 9, feel: 2, negative: false)), isFalse);
    });

    test('a very hard entry comes before a practice, and not once it was worked through', () {
      final log = [ForYouSamples.audio(now, 1, 'wrath')];
      expect(ForYouEngine.pick(input(events: [e(1, feel: 2)], log: log))!.type, ForYouType.entryFollow);
      expect(ForYouEngine.pick(input(events: [e(1, feel: 2, workedOut: true)], log: log))!.type,
          ForYouType.practiceFollow);
    });

    test('a theme is not asked about again for three days, and "not about this" mutes it', () {
      final log = [ForYouSamples.audio(now, 1, 'resentment')];
      expect(
          ForYouEngine.pick(input(
              log: log, history: [shown('practiceFollow:resentment', 2, group: 'resentment', answer: 'released')])),
          isNull);
      expect(
          ForYouEngine.pick(input(
              log: log, history: [shown('practiceFollow:resentment', 3, group: 'resentment', answer: 'released')])),
          isNotNull);
      expect(ForYouEngine.pick(input(log: log, mutes: {'resentment': now.add(const Duration(days: 1))})), isNull);
    });
  });

  group('one card a day', () {
    final log = [ForYouSamples.audio(now, 1, 'resentment'), ForYouSamples.audio(now, 2, 'wrath')];

    test('answered or put off: nothing else that day', () {
      for (final answer in ['released', 'later']) {
        expect(
            ForYouEngine.pick(input(log: log, history: [shown('practiceFollow:resentment', 0, answer: answer)])), isNull);
      }
    });

    test('shown and not answered: the same card stays', () {
      final card = ForYouEngine.pick(input(log: log, history: [shown('practiceFollow:wrath', 0, group: 'wrath')]));
      expect(card!.group, 'wrath');
    });

    test('two cards left unanswered: a pause of three days', () {
      expect(ForYouEngine.pick(input(log: log, history: [shown('x:a', 3), shown('x:b', 1, answer: 'later')])), isNull);
      expect(ForYouEngine.pick(input(log: log, history: [shown('x:a', 6), shown('x:b', 3)])), isNotNull);
    });
  });

  group('medium term (from day 8, two weeks)', () {
    test('four different days with both weeks, not before', () {
      expect(observed([for (final d in [0, 4, 8, 11]) e(d)]), contains(ForYouType.obsRepeat));
      // three days
      expect(observed([for (final d in [0, 4, 8]) e(d)]), isEmpty);
      // four days but all in one week
      expect(observed([for (final d in [0, 1, 2, 3]) e(d), e(8, emotion: 'joy', negative: false)]), isEmpty);
      // four entries on two days
      expect(observed([e(1), e(1, hour: 20), e(9), e(9, hour: 20)]), isEmpty);
    });

    test('an observation uses the word the person marked, not the section name', () {
      final events = [for (final d in [0, 4, 8, 11]) e(d, emotion: 'anxiety')];
      final card = ForYouEngine.observations(input(events: events)).first;
      expect(card.group, 'fear2');
      expect(card.emotion!.identity, 'anxiety');
    });

    test('a first week of entries says nothing', () {
      expect(observed([for (var d = 0; d < 7; d++) e(d)]), isEmpty);
    });

    test('"always writes in the evening" is not a finding', () {
      final events = [
        for (final d in [1, 4, 8, 11]) e(d, emotion: 'anxiety', hour: 20),
        for (final d in [0, 2, 3, 5, 9, 10]) e(d, emotion: 'joy', negative: false, hour: 20),
      ];
      expect(observed(events), isNot(contains(ForYouType.obsPart)));
    });

    test('entries added for a past day have no time of day', () {
      final events = [
        for (final d in [1, 4, 8, 11])
          DayEventModel(
              date: DateTime(now.year, now.month, now.day - d),
              emotionInDayEvent: EmotionInDayEvent.NEGATIVE,
              whatEmotion: e(0, emotion: 'anxiety').whatEmotion),
        for (final d in [0, 2, 3]) e(d, emotion: 'joy', negative: false, hour: 9),
      ];
      expect(observed(events), isNot(contains(ForYouType.obsPart)));
    });

    test('people are never linked, the chosen sensation is', () {
      final events = [for (final d in [1, 4, 8, 11]) e(d, emotion: 'fear', body: 'lump_in_throat')];
      expect(ForYouEngine.sensationsOf(events.first), {'lump_in_throat'});
      final withPeople = [for (final d in [1, 4, 8, 11]) e(d).copyWith(whoDidItHappen: e(0).whatEmotion!.first)];
      expect(observed(withPeople), isNot(contains(ForYouType.obsContext)));
    });

    test('at most one observation a week, "no" silences it for good', () {
      final events = [for (final d in [0, 4, 8, 11]) e(d, hour: 9, feel: 5)];
      final first = ForYouEngine.pick(input(events: events))!;
      expect(first.isObservation, isTrue);
      expect(ForYouEngine.pick(input(events: events, history: [shown('obsRepeat:other', 3, answer: 'yes')])), isNull);
      expect(ForYouEngine.pick(input(events: events, history: [shown(first.id, 40, answer: 'no')])), isNull);
      expect(ForYouEngine.pick(input(events: events, history: [shown(first.id, 10, answer: 'dunno')])), isNull);
      expect(ForYouEngine.pick(input(events: events, history: [shown(first.id, 15, answer: 'dunno')])), isNotNull);
    });

    test('switched off: no questions and no observations', () {
      final events = [for (final d in [0, 4, 8, 11]) e(d)];
      expect(ForYouEngine.pick(input(events: events, on: false)), isNull);
    });
  });

  group('safety note', () {
    final heavyDays = [for (var d = 0; d < 8; d++) e(d, feel: 2)];

    test('eight heavy days of fourteen, once in two weeks, even with questions off', () {
      expect(ForYouEngine.pick(input(events: heavyDays))!.type, ForYouType.safety);
      expect(ForYouEngine.pick(input(events: heavyDays, on: false))!.type, ForYouType.safety);
      expect(ForYouEngine.pick(input(events: heavyDays.sublist(1)))?.type, isNot(ForYouType.safety));
      expect(ForYouEngine.pick(input(events: heavyDays, history: [shown('safety:long', 5, answer: 'ok')]))?.type,
          isNot(ForYouType.safety));
    });

    test('"very hard" in the daily set counts too', () {
      final log = [
        for (var d = 0; d < 8; d++)
          PracticeEvent(key: 'set', kind: 'set', hard: 3, at: now.subtract(Duration(days: d)))
      ];
      expect(ForYouEngine.pick(input(log: log))!.type, ForYouType.safety);
    });
  });

  group('what is offered', () {
    const practice = ForYouCard(ForYouType.practiceFollow, 'resentment',
        group: 'resentment', practiceKey: 'resentment/a', practiceKind: 'audio');
    List<FyActionType> types(ForYouCard c, String answer, {String want = '', bool free = false}) =>
        ForYouActions.after(c, answer, want: want, free: free).map((x) => x.type).toList();

    test('"it still holds" asks what the person wants first', () {
      expect(FyAnswer.asksWant(practice.type, FyAnswer.holds), isTrue);
      expect(types(practice, FyAnswer.holds), isEmpty);
      expect(types(practice, FyAnswer.holds, want: FyWant.work), [FyActionType.journal]);
      expect(types(practice, FyAnswer.holds, want: FyWant.distract), [FyActionType.breath, FyActionType.audio]);
    });

    test('at the peak there is calm and help, no analysis', () {
      const entry = ForYouCard(ForYouType.entryFollow, 'sorrow', group: 'sorrow');
      expect(types(entry, FyAnswer.still), [FyActionType.breath, FyActionType.audio, FyActionType.helpline]);
      expect(types(practice, FyAnswer.back).first, FyActionType.breath);
    });

    test('the free plan is offered only what it opens', () {
      for (final answer in [FyAnswer.released, FyAnswer.holds]) {
        for (final want in ['', ...FyWant.all]) {
          final acts = ForYouActions.after(practice, answer, want: want, free: true);
          expect(acts.where((x) => x.type == FyActionType.journal), isEmpty);
          expect(acts.where((x) => x.type == FyActionType.audio && x.group != 'panic'), isEmpty);
        }
      }
    });

    test('a rarer theme asks nothing more', () {
      expect(FyAnswer.asksWant(ForYouType.obsRarer, FyAnswer.yes), isFalse);
    });
  });

  group('coming back', () {
    PracticeEvent play(int ago, {String source = PracticeSource.self, bool completed = true}) => PracticeEvent(
        key: 'panic/a',
        kind: 'audio',
        group: 'panic',
        source: source,
        completed: completed,
        at: now.subtract(Duration(days: ago)));
    PracticeMark mark(int v, int ago) =>
        PracticeMark(key: 'panic/a', kind: 'audio', group: 'panic', verdict: v, at: now.subtract(Duration(days: ago)));

    test('three own days count; what the app suggested or was not finished does not', () {
      expect(PracticeSignals.from([], [play(1), play(2), play(3)], now).returns, {'panic/a'});
      expect(PracticeSignals.from([], [play(1), play(2)], now).returns, isEmpty);
      expect(PracticeSignals.from([], [play(1), play(2), play(3, source: PracticeSource.set)], now).returns, isEmpty);
      expect(PracticeSignals.from([], [play(1), play(2), play(3, completed: false)], now).returns, isEmpty);
    });

    test('a latest "no" outweighs the habit', () {
      final s = PracticeSignals.from([mark(2, 5), mark(0, 1)], [play(1), play(2), play(3)], now);
      expect(s.returns, isEmpty);
      expect(s.rejected, {'panic/a'});
      expect(s.helped, isEmpty);
    });

    test('the daily set leaves out a "no" and says why it keeps a helper', () {
      final catalog = [a('panic', 'a'), a('panic', 'b'), a('panic', 'c')];
      const q = SetInput(hard: 2, energy: 2, minutes: 15, emotion: 'panic');
      final set = DailySetBuilder.build(
          input: q,
          catalog: catalog,
          marks: const [],
          recent: const {},
          now: now,
          signals: const PracticeSignals(helped: {'panic/c'}, rejected: {'panic/a'}));
      final audios = set.items.where((i) => i.type == SetItem.audio).toList();
      expect(audios.map((i) => i.audioItem!.docId), isNot(contains('panic__a')));
      expect(audios.firstWhere((i) => i.audioItem!.docId == 'panic__c').reason, 'helped');
    });

    test('a lot of energy and cannot calm down: only calm and short', () {
      final catalog = [a('panic', 'a'), a('laziness', 'go', minutes: 12), a('meditation', 'm')];
      final set = DailySetBuilder.build(
          input: const SetInput(hard: 1, energy: 4, minutes: 25),
          catalog: catalog,
          marks: const [],
          recent: const {},
          now: now,
          writing: true);
      expect(set.items.first.type, SetItem.breath);
      expect(set.items.where((i) => i.type == SetItem.write), isEmpty);
      expect(set.items.where((i) => i.audioItem?.group == 'laziness'), isEmpty);
    });

    test('in "I feel bad now" only calm sections are offered first', () {
      final catalog = [a('wrath', 'w'), a('panic', 'a')];
      expect(ProvenPractice.pick(catalog, const PracticeSignals(helped: {'wrath/w'})), isNull);
      expect(ProvenPractice.pick(catalog, const PracticeSignals(returns: {'panic/a'}))!.helped, isFalse);
    });
  });

  group('stored on the phone', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('one sitting is one practice; finishing upgrades it', () async {
      PracticeEvent p(int minute, bool done) =>
          PracticeEvent(key: 'k', kind: 'audio', completed: done, at: DateTime(2026, 12, 20, 10, minute));
      await PracticeLog.add(p(0, false));
      await PracticeLog.add(p(8, true));
      var all = await PracticeLog.all();
      expect(all.length, 1);
      expect(all.single.completed, isTrue);
      await PracticeLog.add(p(50, true));
      all = await PracticeLog.all();
      expect(all.length, 2);
    });

    test('an answer is kept, a mute is set, a delayed answer becomes a mark', () async {
      const card = ForYouCard(ForYouType.practiceFollow, 'wrath',
          group: 'wrath', practiceKey: 'wrath/a', practiceKind: 'audio');
      await ForYouStore.markShown(card, now: now);
      await ForYouStore.markShown(card, now: now);
      expect((await ForYouStore.history()).length, 1);
      await ForYouStore.answer(card, FyAnswer.released, now: now);
      expect((await ForYouStore.history()).single.answer, 'released');
      expect((await PracticeMarks.all()).single.verdict, PracticeVerdict.helped);
      await ForYouStore.answer(card, FyAnswer.mute, now: now);
      expect((await ForYouStore.mutes())['wrath']!.isAfter(now.add(const Duration(days: 13))), isTrue);
      await ForYouStore.clear();
      expect(await ForYouStore.history(), isEmpty);
      expect(await ForYouStore.mutes(), isEmpty);
    });

    test('what the app asked to play is not counted as own choice', () {
      PracticeSource.expect('u', PracticeSource.card, now: now);
      expect(PracticeSource.of('u', now: now), PracticeSource.card);
      expect(PracticeSource.of('u', now: now.add(const Duration(hours: 3))), PracticeSource.self);
      PracticeSource.expect('breath', PracticeSource.set, now: now);
      expect(PracticeSource.take('breath', now: now), PracticeSource.set);
      expect(PracticeSource.take('breath', now: now), PracticeSource.self);
    });
  });
}
