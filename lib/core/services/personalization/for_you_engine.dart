import '../../../presentation/main/path/what_body_parts_screen/k32_model.dart';
import '../../models/day_event_model.dart';
import '../../models/event_model.dart';
import 'diary_signal.dart';
import 'practice_log.dart';

// «Для вас»: plain, readable rules over what is already on this phone. No AI,
// no server, no scores shown, and nothing here names or estimates a disorder:
// it asks about concrete events (1-7 days), notes repeats in the person's own
// entries (from day 8) and compares periods (from day 21). The review table
// of every rule is docs/recommendation_map.md; keep the two in step.

/// Every number the rules use, in one place.
class ForYouRules {
  /// A follow-up is asked about something done this many calendar days ago.
  static const followFromDays = 1;
  static const followToDays = 2;

  /// The same theme is not asked about again within this many days.
  static const themeCooldownDays = 3;

  /// «Не хочу об этом».
  static const muteDays = 14;

  static const unfinishedToDays = 7;

  /// Medium term: from day 8, inside two weeks, on 4 different days with at
  /// least one in each week.
  static const mediumFromDay = 8;
  static const mediumWindow = 14;
  static const repeatDays = 4;

  /// A link is only mentioned when most of the theme's entries share it AND
  /// clearly more than entries in general do (otherwise "you always write in
  /// the evening" would look like a discovery).
  static const linkShare = 0.6;
  static const linkLift = 0.2;

  /// Long term.
  static const weekdayFromDay = 22;
  static const weekdayWindow = 42;
  static const weekdayShare = 0.4;
  static const periodDays = 21;
  static const periodMinEntries = 10;
  static const periodMinDays = 7;
  static const periodMinShare = 0.3;

  /// At most one observation in this many days.
  static const observationEveryDays = 7;

  /// «Да» / «Не знаю» keep the same observation quiet this long; «Нет» for good.
  static const afterYesDays = 30;
  static const afterDunnoDays = 14;

  /// Two cards in a row left unanswered -> a pause.
  static const pauseAfterIgnored = 3;

  /// "Most days of the last two weeks were heavy" -> mention a specialist.
  static const safetyWindow = 14;
  static const safetyHeavyDays = 8;
  static const safetyEveryDays = 14;
}

enum ForYouType {
  safety,
  entryFollow,
  practiceFollow,
  unfinished,
  obsRarer,
  obsContext,
  obsBody,
  obsPart,
  obsWeekday,
  obsRepeat,
  obsMore,
}

class ForYouCard {
  final ForYouType type;
  final String subject;

  /// Emotion group (audio tab) the card is about, '' when none.
  final String group;
  final int daysAgo;

  /// Days that support an observation.
  final int n;

  /// morning / day / evening / night.
  final String part;

  /// 1 = Monday.
  final int weekday;
  final EventModel? context;
  final String bodyKey;
  final String courseId;
  final String practiceKey;
  final String practiceKind;

  /// For observations: the person's own most frequent emotion word of the
  /// group («Тревога» is filed under the «Страх» audios, but is said as
  /// «Тревога»).
  final EventModel? emotion;

  const ForYouCard(
    this.type,
    this.subject, {
    this.group = '',
    this.daysAgo = 0,
    this.n = 0,
    this.part = '',
    this.weekday = 0,
    this.context,
    this.bodyKey = '',
    this.courseId = '',
    this.practiceKey = '',
    this.practiceKind = '',
    this.emotion,
  });

  String get id => '${type.name}:$subject';

  bool get isObservation => type.index >= ForYouType.obsRarer.index;

  String get muteKey => group.isEmpty ? 'any' : group;
}

/// One card that was shown, and what the person answered (null = ignored).
class ForYouShown {
  final String id;
  final String group;
  final DateTime at;
  final String? answer;
  const ForYouShown(this.id, this.at, {this.group = '', this.answer});

  ForYouType? get type {
    final name = id.split(':').first;
    for (final t in ForYouType.values) {
      if (t.name == name) return t;
    }
    return null;
  }

  Map<String, dynamic> toJson() =>
      {'i': id, 'g': group, 't': at.millisecondsSinceEpoch, if (answer != null) 'a': answer};

  static ForYouShown? fromJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      return ForYouShown(m['i'] as String, DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
          group: (m['g'] as String?) ?? '', answer: m['a'] as String?);
    } catch (_) {
      return null;
    }
  }
}

/// A program step that was opened and not finished.
class OpenStep {
  final String courseId;
  final String stepId;
  final DateTime openedOn;
  const OpenStep(this.courseId, this.stepId, this.openedOn);
}

class ForYouInput {
  final DateTime now;
  final List<DayEventModel> events;
  final List<PracticeEvent> log;
  final List<ForYouShown> history;

  /// Theme -> quiet until.
  final Map<String, DateTime> mutes;
  final OpenStep? openStep;

  /// The person's switch for questions and observations (the safety note stays).
  final bool questionsOn;

  /// From this moment a saved intensity of 10 is a real choice (build 78+: an
  /// untouched circle saves 5). Before it, a 10 may be only the old default.
  /// Null: unknown, so 10 never counts.
  final DateTime? tenCountsFrom;

  const ForYouInput({
    required this.now,
    this.events = const [],
    this.log = const [],
    this.history = const [],
    this.mutes = const {},
    this.openStep,
    this.questionsOn = true,
    this.tenCountsFrom,
  });
}

class ForYouEngine {
  /// Calendar day number (UTC arithmetic so a clock change never adds a day).
  static int dayOf(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  static String partOf(DateTime t) {
    final h = t.hour;
    if (h >= 5 && h < 11) return 'morning';
    if (h >= 11 && h < 17) return 'day';
    if (h >= 17 && h < 23) return 'evening';
    return 'night';
  }

  static bool _negative(DayEventModel e) => e.emotionInDayEvent == EmotionInDayEvent.NEGATIVE;

  /// "A very hard moment", only from things the person chose on purpose: the
  /// general state at 3 or lower, or an intensity of 8-9. Intensity 10 counts
  /// only for entries made from [tenCountsFrom]: up to build 77 an untouched
  /// control saved it, and older entries cannot be told apart.
  static bool heavy(DayEventModel e, {DateTime? tenCountsFrom}) {
    if (!_negative(e)) return false;
    final feel = e.howDoYouFeel;
    if (feel != null && feel <= 3) return true;
    final i = e.emotionIntensity;
    if (i == 8 || i == 9) return true;
    final at = e.date;
    return i == 10 && tenCountsFrom != null && at != null && !at.isBefore(tenCountsFrom);
  }

  static Set<String> groupsOf(DayEventModel e) => {
        for (final em in e.whatEmotion ?? const <EventModel>[])
          if (DiarySignal.groupOf[em.identity] != null) DiarySignal.groupOf[em.identity]!
      };

  /// The sensations the person actually chose.
  static Set<String> sensationsOf(DayEventModel e) => {
        for (final p in e.whatBodyParts ?? const <K32Model>[])
          if (p.sensation() != null) p.sensation()!
      };

  static EventModel? _mostNamed(Iterable<DayEventModel> list, String group) {
    final count = <String, int>{};
    final byId = <String, EventModel>{};
    for (final e in list) {
      for (final em in e.whatEmotion ?? const <EventModel>[]) {
        if (DiarySignal.groupOf[em.identity] != group) continue;
        count[em.identity] = (count[em.identity] ?? 0) + 1;
        byId[em.identity] = em;
      }
    }
    if (count.isEmpty) return null;
    final ids = count.keys.toList()
      ..sort((a, b) {
        final c = count[b]!.compareTo(count[a]!);
        return c != 0 ? c : a.compareTo(b);
      });
    return byId[ids.first];
  }

  static Map<String, EventModel> _contexts(DayEventModel e) => {
        for (final c in [e.whatHappened, e.whereHappened])
          if (c != null && c.identity.isNotEmpty) c.identity: c
      };

  /// Today's card, or null. One card a day; the safety note may add itself.
  static ForYouCard? pick(ForYouInput input) {
    final today = dayOf(input.now);
    final before = input.history.where((h) => dayOf(h.at) < today).toList();
    final todays = input.history.where((h) => dayOf(h.at) == today).toList();

    final safety = _safety(input, before);
    if (safety != null) {
      final answered = todays.any((h) => h.id == safety.id && h.answer != null);
      if (!answered) return safety;
    }
    if (!input.questionsOn) return null;
    if (todays.any((h) => h.answer != null)) return null;

    if (todays.isEmpty && _paused(before, today)) return null;

    final candidates = _candidates(input, before);
    if (todays.isNotEmpty) {
      // The card of the day stays the same until it is answered.
      for (final c in candidates) {
        if (c.id == todays.last.id) return c;
      }
      return null;
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  static bool _paused(List<ForYouShown> before, int today) {
    if (before.length < 2) return false;
    final sorted = [...before]..sort((a, b) => a.at.compareTo(b.at));
    final lastTwo = sorted.sublist(sorted.length - 2);
    final ignored = lastTwo.every((h) => h.answer == null || h.answer == 'later');
    return ignored && today - dayOf(lastTwo.last.at) < ForYouRules.pauseAfterIgnored;
  }

  static ForYouCard? _safety(ForYouInput input, List<ForYouShown> before) {
    final today = dayOf(input.now);
    final days = <int>{};
    for (final e in input.events) {
      final at = e.date;
      if (at == null || !heavy(e, tenCountsFrom: input.tenCountsFrom)) continue;
      final ago = today - dayOf(at);
      if (ago >= 0 && ago < ForYouRules.safetyWindow) days.add(today - ago);
    }
    for (final p in input.log) {
      if (p.kind != 'set' || p.hard != 3) continue;
      final ago = today - dayOf(p.at);
      if (ago >= 0 && ago < ForYouRules.safetyWindow) days.add(today - ago);
    }
    if (days.length < ForYouRules.safetyHeavyDays) return null;
    const card = ForYouCard(ForYouType.safety, 'long');
    final recently = before.any((h) => h.id == card.id && today - dayOf(h.at) < ForYouRules.safetyEveryDays);
    return recently ? null : card;
  }

  /// All cards that would be allowed today, best first.
  static List<ForYouCard> _candidates(ForYouInput input, List<ForYouShown> before) {
    final today = dayOf(input.now);
    bool muted(ForYouCard c) {
      final until = input.mutes[c.muteKey];
      return until != null && until.isAfter(input.now);
    }

    bool themeAsked(String group) => before.any((h) =>
        (h.type == ForYouType.entryFollow || h.type == ForYouType.practiceFollow) &&
        h.group == group &&
        today - dayOf(h.at) < ForYouRules.themeCooldownDays);

    final out = <ForYouCard>[];

    // 1. A very hard entry yesterday or the day before, not worked through.
    final entries = input.events.where((e) {
      final at = e.date;
      if (at == null || e.workingOut || !heavy(e, tenCountsFrom: input.tenCountsFrom)) return false;
      final ago = today - dayOf(at);
      return ago >= ForYouRules.followFromDays && ago <= ForYouRules.followToDays;
    }).toList()
      ..sort((a, b) => b.date!.compareTo(a.date!));
    for (final e in entries) {
      final groups = groupsOf(e);
      final group = groups.isEmpty ? '' : (groups.toList()..sort()).first;
      final card = ForYouCard(ForYouType.entryFollow, group.isEmpty ? 'any' : group,
          group: group, daysAgo: today - dayOf(e.date!));
      if (muted(card) || themeAsked(group)) continue;
      out.add(card);
    }

    // 2. One observation, at most once a week.
    final observedRecently = before.any((h) =>
        (h.type?.index ?? 0) >= ForYouType.obsRarer.index &&
        today - dayOf(h.at) < ForYouRules.observationEveryDays);
    if (!observedRecently) {
      for (final card in observations(input)) {
        if (muted(card)) continue;
        final same = before.where((h) => h.id == card.id);
        if (same.any((h) => h.answer == 'no')) continue;
        if (same.any((h) => h.answer == 'yes' && today - dayOf(h.at) < ForYouRules.afterYesDays)) continue;
        if (same.any((h) => h.answer == 'dunno' && today - dayOf(h.at) < ForYouRules.afterDunnoDays)) continue;
        out.add(card);
      }
    }

    // 3. A practice with a theme, done yesterday or the day before.
    final practices = input.log.where((p) {
      if (p.kind != 'audio' && p.kind != 'journal' && p.kind != 'workout') return false;
      if (p.source == PracticeSource.program || p.group.startsWith('program_')) return false;
      if (p.group.isEmpty || p.group == 'meditation' || p.group == 'introduction') return false;
      final ago = today - dayOf(p.at);
      return ago >= ForYouRules.followFromDays && ago <= ForYouRules.followToDays;
    }).toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    for (final p in practices) {
      final card = ForYouCard(ForYouType.practiceFollow, p.group,
          group: p.group, daysAgo: today - dayOf(p.at), practiceKey: p.key, practiceKind: p.kind);
      if (muted(card) || themeAsked(p.group)) continue;
      out.add(card);
    }

    // 4. A program step left half way.
    final step = input.openStep;
    if (step != null) {
      final ago = today - dayOf(step.openedOn);
      final card = ForYouCard(ForYouType.unfinished, '${step.courseId}/${step.stepId}',
          courseId: step.courseId, daysAgo: ago);
      final asked = before
          .any((h) => h.id == card.id && today - dayOf(h.at) < ForYouRules.observationEveryDays);
      if (ago >= 1 && ago <= ForYouRules.unfinishedToDays && !asked) out.add(card);
    }
    return out;
  }

  /// Every observation the entries support right now (no history filtering),
  /// in the order they are offered. Public for the review screen and tests.
  static List<ForYouCard> observations(ForYouInput input) {
    final today = dayOf(input.now);
    final dated = [
      for (final e in input.events)
        if (e.date != null && today - dayOf(e.date!) >= 0) e
    ];
    if (dated.isEmpty) return [];
    var first = today;
    for (final e in dated) {
      final d = dayOf(e.date!);
      if (d < first) first = d;
    }
    // Day 1 is the day of the first entry.
    final dayNumber = today - first + 1;
    if (dayNumber < ForYouRules.mediumFromDay) return [];

    int ago(DayEventModel e) => today - dayOf(e.date!);
    Set<int> daysIn(Iterable<DayEventModel> list) => {for (final e in list) ago(e)};
    bool bothWeeks(Set<int> d) => d.any((x) => x < 7) && d.any((x) => x >= 7);
    bool enough(Set<int> d) => d.length >= ForYouRules.repeatDays && bothWeeks(d);
    // Entries added for a past day carry no real time of day.
    bool timed(DayEventModel e) => e.date!.hour != 0 || e.date!.minute != 0 || e.date!.second != 0;

    final window = dated.where((e) => ago(e) < ForYouRules.mediumWindow).toList();
    final byGroup = <String, List<DayEventModel>>{};
    for (final e in window.where(_negative)) {
      for (final g in groupsOf(e)) {
        byGroup.putIfAbsent(g, () => []).add(e);
      }
    }

    final found = <ForYouCard>[];
    final groups = byGroup.keys.toList()..sort();
    for (final g in groups) {
      final mine = byGroup[g]!;
      if (!enough(daysIn(mine))) continue;
      final word = _mostNamed(mine, g);
      found.add(ForYouCard(ForYouType.obsRepeat, g, group: g, emotion: word, n: daysIn(mine).length));

      // Part of the day.
      final mineTimed = mine.where(timed).toList();
      final allTimed = window.where(timed).toList();
      for (final part in const ['morning', 'day', 'evening', 'night']) {
        final hit = mineTimed.where((e) => partOf(e.date!) == part).toList();
        if (!enough(daysIn(hit))) continue;
        final share = hit.length / mineTimed.length;
        final base = allTimed.where((e) => partOf(e.date!) == part).length / allTimed.length;
        if (share >= ForYouRules.linkShare && share - base >= ForYouRules.linkLift) {
          found.add(ForYouCard(ForYouType.obsPart, '$g/$part',
              group: g, emotion: word, part: part, n: daysIn(hit).length));
        }
      }

      // What happened / where. People are deliberately left out.
      final contexts = <String, EventModel>{for (final e in mine) ..._contexts(e)};
      for (final c in contexts.keys.toList()..sort()) {
        final hit = mine.where((e) => _contexts(e).containsKey(c)).toList();
        if (!enough(daysIn(hit))) continue;
        final share = hit.length / mine.length;
        final base = window.where((e) => _contexts(e).containsKey(c)).length / window.length;
        if (share >= ForYouRules.linkShare && share - base >= ForYouRules.linkLift) {
          found.add(ForYouCard(ForYouType.obsContext, '$g/$c',
              group: g, emotion: word, context: contexts[c], n: daysIn(hit).length));
        }
      }

      // Body sensations.
      final bodies = <String>{for (final e in mine) ...sensationsOf(e)};
      for (final b in bodies.toList()..sort()) {
        final hit = mine.where((e) => sensationsOf(e).contains(b)).toList();
        if (!enough(daysIn(hit))) continue;
        final share = hit.length / mine.length;
        final base = window.where((e) => sensationsOf(e).contains(b)).length / window.length;
        if (share >= ForYouRules.linkShare && share - base >= ForYouRules.linkLift) {
          found.add(ForYouCard(ForYouType.obsBody, '$g/$b',
              group: g, emotion: word, bodyKey: b, n: daysIn(hit).length));
        }
      }
    }

    // Weekday (needs at least four different weeks).
    if (dayNumber >= ForYouRules.weekdayFromDay) {
      final long = dated.where((e) => ago(e) < ForYouRules.weekdayWindow).toList();
      final allDays = daysIn(long);
      final longByGroup = <String, List<DayEventModel>>{};
      for (final e in long.where(_negative)) {
        for (final g in groupsOf(e)) {
          longByGroup.putIfAbsent(g, () => []).add(e);
        }
      }
      for (final g in longByGroup.keys.toList()..sort()) {
        final days = daysIn(longByGroup[g]!);
        for (var wd = 1; wd <= 7; wd++) {
          bool onDay(int daysAgo) =>
              DateTime(input.now.year, input.now.month, input.now.day - daysAgo).weekday == wd;
          final hit = days.where(onDay).length;
          if (hit < ForYouRules.repeatDays) continue;
          final share = hit / days.length;
          final base = allDays.where(onDay).length / allDays.length;
          if (share >= ForYouRules.weekdayShare && share - base >= ForYouRules.linkLift) {
            found.add(ForYouCard(ForYouType.obsWeekday, '$g/$wd',
                group: g, emotion: _mostNamed(longByGroup[g]!, g), weekday: wd, n: hit));
          }
        }
      }
    }

    // Two equal periods compared.
    if (dayNumber >= ForYouRules.periodDays * 2) {
      final recent = dated.where((e) => ago(e) < ForYouRules.periodDays).toList();
      final earlier = dated
          .where((e) => ago(e) >= ForYouRules.periodDays && ago(e) < ForYouRules.periodDays * 2)
          .toList();
      bool usable(List<DayEventModel> p) =>
          p.length >= ForYouRules.periodMinEntries && daysIn(p).length >= ForYouRules.periodMinDays;
      if (usable(recent) && usable(earlier)) {
        Set<int> withGroup(List<DayEventModel> p, String g) =>
            daysIn(p.where((e) => _negative(e) && groupsOf(e).contains(g)));
        final all = <String>{
          for (final e in [...recent, ...earlier])
            if (_negative(e)) ...groupsOf(e)
        };
        for (final g in all.toList()..sort()) {
          final now = withGroup(recent, g);
          final then = withGroup(earlier, g);
          final shareNow = now.length / daysIn(recent).length;
          final shareThen = then.length / daysIn(earlier).length;
          if (then.length >= ForYouRules.repeatDays &&
              shareThen >= ForYouRules.periodMinShare &&
              shareNow <= shareThen / 2) {
            found.add(ForYouCard(ForYouType.obsRarer, g,
                group: g, emotion: _mostNamed(earlier, g), n: now.length));
          } else if (now.length >= ForYouRules.repeatDays &&
              shareNow >= ForYouRules.periodMinShare &&
              shareNow >= shareThen * 2) {
            found.add(ForYouCard(ForYouType.obsMore, g, group: g, emotion: _mostNamed(recent, g), n: now.length));
          }
        }
      }
    }

    found.sort((a, b) {
      final t = a.type.index.compareTo(b.type.index);
      if (t != 0) return t;
      final n = b.n.compareTo(a.n);
      return n != 0 ? n : a.subject.compareTo(b.subject);
    });
    return found;
  }
}
