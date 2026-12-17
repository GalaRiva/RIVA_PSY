import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../presentation/main/path/path_final_screen/repository.dart';
import '../../../presentation/recomendation/recomendation_screen/working_out/programs/data/course_progress_store.dart';
import '../../../presentation/recomendation/recomendation_screen/working_out/programs/data/course_repository.dart';
import '../../models/day_event_model.dart';
import 'for_you_actions.dart';
import 'for_you_engine.dart';
import 'practice_log.dart';
import 'practice_marks.dart';

// What the cards remember (shown, answered, themes to leave alone) and the
// gathering of today's input. SharedPreferences only: this phone, no backup.

/// The day this phone first ran the build where an untouched intensity circle
/// saves 5 instead of 10. Entries made from then on can carry a real 10.
/// Not erased with the personalization data: it describes the entries, not the
/// person's choices.
class IntensityEra {
  static const _key = 'intensity_choice_from_v1';

  static Future<DateTime> since() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_key);
    if (saved != null) return DateTime.fromMillisecondsSinceEpoch(saved);
    final now = DateTime.now();
    await prefs.setInt(_key, now.millisecondsSinceEpoch);
    return now;
  }
}

class ForYouStore {
  static const _historyKey = 'pers_fy_history_v1';
  static const _muteKey = 'pers_fy_mutes_v1';
  static const _onKey = 'pers_fy_questions_on';
  static const maxHistory = 300;

  static Future<void> _tail = Future.value();

  static Future<T> _serial<T>(Future<T> Function() job) {
    final done = _tail.then((_) => job());
    _tail = done.then((_) {}).catchError((_) {});
    return done;
  }

  static Future<List<ForYouShown>> history() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw == null) return [];
      return (jsonDecode(raw) as List).map(ForYouShown.fromJson).whereType<ForYouShown>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _writeHistory(List<ForYouShown> list) async {
    final keep = list.length > maxHistory ? list.sublist(list.length - maxHistory) : list;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(keep.map((e) => e.toJson()).toList()));
  }

  /// Remembers that [card] was shown today (once per day).
  static Future<void> markShown(ForYouCard card, {DateTime? now}) => _serial(() async {
        final t = now ?? DateTime.now();
        final list = await history();
        if (list.any((h) => h.id == card.id && ForYouEngine.dayOf(h.at) == ForYouEngine.dayOf(t))) return;
        list.add(ForYouShown(card.id, t, group: card.group));
        await _writeHistory(list);
      });

  static Future<void> answer(ForYouCard card, String answer, {DateTime? now}) => _serial(() async {
        final t = now ?? DateTime.now();
        final list = await history();
        final i = list.lastIndexWhere((h) => h.id == card.id);
        final entry = ForYouShown(card.id, i >= 0 ? list[i].at : t, group: card.group, answer: answer);
        if (i >= 0) {
          list[i] = entry;
        } else {
          list.add(entry);
        }
        await _writeHistory(list);
        if (answer == FyAnswer.mute) {
          final m = await mutes();
          m[card.muteKey] = t.add(const Duration(days: ForYouRules.muteDays));
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_muteKey, jsonEncode(m.map((k, v) => MapEntry(k, v.millisecondsSinceEpoch))));
        }
        // A delayed "it let go" / "it still holds" about an audio says more
        // than the button pressed right after listening.
        if (card.type == ForYouType.practiceFollow &&
            card.practiceKind == PracticeKind.audio &&
            (answer == FyAnswer.released || answer == FyAnswer.holds)) {
          await PracticeMarks.add(PracticeMark(
            key: card.practiceKey,
            kind: PracticeKind.audio,
            group: card.group,
            verdict: answer == FyAnswer.released ? PracticeVerdict.helped : PracticeVerdict.some,
            at: t,
          ));
        }
      });

  static Future<Map<String, DateTime>> mutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_muteKey);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map)
          .map((k, v) => MapEntry(k as String, DateTime.fromMillisecondsSinceEpoch((v as num).toInt())));
    } catch (_) {
      return {};
    }
  }

  static Future<bool> questionsOn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_onKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setQuestionsOn(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onKey, v);
    PracticeLog.changes.value++;
  }

  static Future<void> clear() => _serial(() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_historyKey);
        await prefs.remove(_muteKey);
      });

  /// The most recently opened program step that is not finished.
  static Future<OpenStep?> openStep(DateTime now) async {
    OpenStep? best;
    try {
      for (final course in await CourseRepository().loadAll()) {
        final progress = await CourseProgressStore.load(course.id);
        for (final day in progress.opened.entries) {
          final date = DateTime.tryParse(day.key);
          if (date == null) continue;
          for (final id in day.value) {
            if (!course.steps.any((s) => s.id == id) || progress.step(id).complete) continue;
            if (best == null || date.isAfter(best.openedOn)) best = OpenStep(course.id, id, date);
          }
        }
      }
    } catch (_) {}
    return best;
  }

  static Future<ForYouInput> gather({DateTime? now}) async {
    final t = now ?? DateTime.now();
    var events = <DayEventModel>[];
    try {
      events = await K39Repo().getEvent();
    } catch (_) {}
    return ForYouInput(
      now: t,
      events: events,
      log: await PracticeLog.all(),
      history: await history(),
      mutes: await mutes(),
      openStep: await openStep(t),
      questionsOn: await questionsOn(),
      tenCountsFrom: await IntensityEra.since(),
    );
  }
}
