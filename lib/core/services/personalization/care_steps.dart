import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'daily_set.dart';
import 'practice_marks.dart';

/// The small "care" steps that may close a longer set: two of self-compassion
/// and three of behavioural activation. Texts live in the translations
/// (`care_<id>_title`, `care_<id>_body`); this file holds only which step
/// fits which state and how they take turns. Nothing here reads or infers
/// anything about the person beyond the three answers they gave for the set
/// and their own "did it help?" marks.
class CareSteps {
  static const friend = 'friend'; // what you would say to someone close
  static const hand = 'hand'; // a hand on the chest, three breaths
  static const small = 'small'; // one small thing
  static const pleasant = 'pleasant'; // something pleasant or meaningful
  static const tomorrow = 'tomorrow'; // one thing for tomorrow (may go to the diary)

  static const all = [friend, hand, small, pleasant, tomorrow];

  static const minutes = {friend: 2, hand: 2, small: 3, pleasant: 5, tomorrow: 3};

  /// A step this many days after a "no" mark is not offered again.
  static const quietDaysAfterNo = 7;

  static bool basicFit(SetInput input) =>
      input.minutes >= 15 && !DailySetBuilder.needsCalm(input) && input.emotion != 'panic';

  /// Steps that suit the state, in the order they are tried. Bearable: only the
  /// two lightest. Hard with little energy: the smallest ones. Hard with some
  /// or plenty of energy: all five.
  static List<String> forState(SetInput input) {
    if (!basicFit(input)) return const [];
    if (input.hard == 1) return const [friend, pleasant];
    if (input.energy <= 1) return const [small, friend, hand];
    return all;
  }

  static bool fits(SetInput input, String id) => forState(input).contains(id);

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// The step for today's set, or null. Rules:
  ///  * never two days in a row (the other days the writing practice stays);
  ///  * building the set again on the same day keeps the same step;
  ///  * a step marked "no" is left alone for a week;
  ///  * a step that helped before is preferred; the rest take turns by day.
  static String? pick({
    required SetInput input,
    required List<PracticeMark> marks,
    required CareLast? last,
    required DateTime now,
  }) {
    final ids = forState(input);
    if (ids.isEmpty) return null;
    if (last != null) {
      final gap = _day(now).difference(_day(last.at)).inDays;
      if (gap == 0 && ids.contains(last.id)) return last.id;
      if (gap == 1) return null;
    }
    final blocked = <String>{};
    final helped = <String, int>{};
    for (final m in marks) {
      if (m.kind != PracticeKind.step || !m.key.startsWith('care:')) continue;
      final id = m.key.substring(5);
      if (m.verdict == PracticeVerdict.no && now.difference(m.at).inDays < quietDaysAfterNo) blocked.add(id);
      if (m.verdict == PracticeVerdict.helped) helped[id] = (helped[id] ?? 0) + 1;
    }
    final open = ids.where((i) => !blocked.contains(i)).toList();
    if (open.isEmpty) return null;
    final day = _day(now).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
    // Order by turn, then by what helped before (stable sort keeps the turn).
    final turn = [for (var i = 0; i < open.length; i++) open[(i + day) % open.length]];
    turn.sort((a, b) => (helped[b] ?? 0).compareTo(helped[a] ?? 0));
    return turn.first;
  }
}

class CareLast {
  final String id;
  final DateTime at;
  const CareLast(this.id, this.at);
}

/// The step last offered, kept on this phone only (erased with the rest).
class CareStepStore {
  static const _key = 'pers_care_last_v1';

  static Future<CareLast?> last() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map;
      final id = j['i'] as String;
      if (!CareSteps.all.contains(id)) return null;
      return CareLast(id, DateTime.fromMillisecondsSinceEpoch((j['t'] as num).toInt()));
    } catch (_) {
      return null;
    }
  }

  static Future<void> remember(String id, DateTime at) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode({'i': id, 't': at.millisecondsSinceEpoch}));
    } catch (_) {}
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
