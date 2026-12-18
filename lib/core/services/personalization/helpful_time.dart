import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../notifications/awesome_notification_service.dart';
import 'practice_insights.dart';
import 'practice_marks.dart';

/// A time of day that the person's own marks point to, and the time offered
/// for a reminder in it.
class HelpfulTime {
  final String part;
  final int hour;
  final int minute;
  const HelpfulTime(this.part, this.hour, this.minute);

  /// Where the reminder starts in each part of the day. Never the night: a
  /// reminder must not wake anyone.
  static const _defaults = {
    PartOfDay.morning: [8, 30],
    PartOfDay.day: [13, 30],
    PartOfDay.evening: [19, 30],
  };

  /// Marks needed in the best part AND in at least one other part, so that
  /// "this time works better" is a comparison and not a single streak.
  static const minMarksEach = PracticeInsights.minMarks;

  /// The best part must be clearly good and clearly ahead of every other part
  /// that has enough marks.
  static const minScore = 0.6;
  static const minLead = 0.15;

  /// The part of the day in which practices help the person most, or null when
  /// the marks do not say so yet. Only a plain comparison of marks: nothing is
  /// inferred about the person.
  static HelpfulTime? find(List<PracticeMark> marks, {DateTime? now}) {
    final byPart = <String, List<PracticeMark>>{};
    for (final m in marks) {
      (byPart[m.part] ??= []).add(m);
    }
    final enough = <String, double>{
      for (final e in byPart.entries)
        if (e.value.length >= minMarksEach) e.key: PracticeInsights.smoothed(e.value, now: now)
    };
    if (enough.length < 2) return null;
    String? best;
    for (final e in enough.entries) {
      if (!_defaults.containsKey(e.key)) continue; // never the night
      if (best == null || e.value > enough[best]!) best = e.key;
    }
    if (best == null) return null;
    final top = enough[best]!;
    if (top < minScore) return null;
    for (final e in enough.entries) {
      if (e.key != best && top - e.value < minLead) return null;
    }
    final t = _defaults[best]!;
    return HelpfulTime(best, t[0], t[1]);
  }
}

/// The one daily reminder the person may switch on. Kept on this phone only,
/// scheduled as a local notification, never started without their tap.
class HelpfulReminder {
  final bool on;
  final int hour;
  final int minute;
  final String part;
  const HelpfulReminder({this.on = false, this.hour = 19, this.minute = 30, this.part = PartOfDay.evening});

  static const _key = 'pers_time_reminder_v1';
  static const notificationKey = 'pers_time_reminder';

  Map<String, dynamic> toJson() => {'on': on, 'h': hour, 'm': minute, 'p': part};

  static HelpfulReminder? _from(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw) as Map;
      final h = (j['h'] as num).toInt();
      final m = (j['m'] as num).toInt();
      if (h < 0 || h > 23 || m < 0 || m > 59) return null;
      return HelpfulReminder(on: j['on'] == true, hour: h, minute: m, part: (j['p'] as String?) ?? PartOfDay.evening);
    } catch (_) {
      return null;
    }
  }

  /// The saved reminder; "off" when there is none.
  static Future<HelpfulReminder> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _from(prefs.getString(_key)) ?? const HelpfulReminder();
    } catch (_) {
      return const HelpfulReminder();
    }
  }

  /// True when the person has this reminder on (read from [prefs] directly, for
  /// code that already holds them).
  static bool isOnIn(SharedPreferences prefs) => _from(prefs.getString(_key))?.on == true;

  /// Switches the reminder on and schedules it every day at [hour]:[minute].
  /// Returns false when the phone does not allow notifications; nothing is
  /// saved then.
  static Future<bool> enable({
    required int hour,
    required int minute,
    required String part,
    required String title,
    required String body,
    Future<bool> Function(int hour, int minute, String title, String body)? scheduler,
  }) async {
    final ok = await (scheduler ??
        (h, m, t, b) => AwesomeNotificationService().scheduleDaily(idKey: notificationKey, hour: h, minute: m, title: t, body: b))(
        hour, minute, title, body);
    if (!ok) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(HelpfulReminder(on: true, hour: hour, minute: minute, part: part).toJson()));
    return true;
  }

  /// Switches it off and cancels the notification.
  static Future<void> disable({Future<void> Function()? canceller}) async {
    try {
      await (canceller ?? () => AwesomeNotificationService().cancelOneOff(notificationKey))();
    } catch (_) {
      // No notification plugin (tests) or already gone.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
