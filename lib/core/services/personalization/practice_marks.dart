import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

// «Что помогает именно мне»: after a practice the person can press one of
// three buttons (helped / a little / no). Everything here stays on the phone:
// it is kept in SharedPreferences, NOT in the Hive boxes that travel with the
// diary backup (HiveDBTags.allTagsForTransfer), Android auto-backup is off
// (allowBackup=false), and nothing is sent anywhere. That is what lets the
// app say "the marks stay only on your phone" and mean it.

/// 0 = no, 1 = a little, 2 = helped.
class PracticeVerdict {
  static const no = 0;
  static const some = 1;
  static const helped = 2;

  static double score(int v) => v == helped ? 1.0 : (v == some ? 0.5 : 0.0);
}

class PracticeKind {
  static const audio = 'audio';
  static const breath = 'breath';
  static const course = 'course';

  /// The small self-compassion / activation steps of the daily set.
  static const step = 'step';
}

/// Four parts of the day, the same everywhere in the personalization code.
class PartOfDay {
  static const morning = 'morning'; // 05:00 - 10:59
  static const day = 'day'; // 11:00 - 16:59
  static const evening = 'evening'; // 17:00 - 22:59
  static const night = 'night'; // 23:00 - 04:59

  static const all = [morning, day, evening, night];

  static String of(DateTime t) {
    final h = t.hour;
    if (h >= 5 && h < 11) return morning;
    if (h >= 11 && h < 17) return day;
    if (h >= 17 && h < 23) return evening;
    return night;
  }
}

class PracticeMark {
  /// Stable identity of the practice (audio file path without language and
  /// extension, or a fixed word such as `breath_10`).
  final String key;
  final String kind;

  /// The emotion group of an audio (its Firestore `tab`), '' for the rest.
  final String group;
  final int minutes;
  final int verdict;
  final DateTime at;

  /// The person's own word for their state at the time ("туман"), if they had
  /// built a set for one.
  final String? word;

  /// How hard it was (1..3) and how much energy (1..4) when a set was built
  /// shortly before, so what helped in one state is found again in it.
  final int? hard;
  final int? energy;

  const PracticeMark({
    this.hard,
    this.energy,
    required this.key,
    required this.kind,
    this.group = '',
    this.minutes = 0,
    required this.verdict,
    required this.at,
    this.word,
  });

  String get part => PartOfDay.of(at);

  Map<String, dynamic> toJson() => {
        'k': key,
        'd': kind,
        'g': group,
        'm': minutes,
        'v': verdict,
        't': at.millisecondsSinceEpoch,
        if (word != null) 'w': word,
        if (hard != null) 'h': hard,
        if (energy != null) 'e': energy,
      };

  static PracticeMark? fromJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      final v = (m['v'] as num).toInt();
      if (v < 0 || v > 2) return null;
      return PracticeMark(
        key: m['k'] as String,
        kind: m['d'] as String,
        group: (m['g'] as String?) ?? '',
        minutes: (m['m'] as num?)?.toInt() ?? 0,
        verdict: v,
        at: DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
        word: m['w'] as String?,
        hard: (m['h'] as num?)?.toInt(),
        energy: (m['e'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Where an audio's key and group come from: its URL, which is
/// `<base>/audio/[es|en/]<tab>/<slug>.<ext>` (or the same path under the
/// app's documents folder in local mode).
class AudioKey {
  final String key;
  final String group;
  const AudioKey(this.key, this.group);
}

class PracticeKeys {
  static const _langs = {'es', 'en'};

  /// `null` when the url is not one of the catalog audios.
  static AudioKey? fromAudioUrl(String url) {
    final i = url.indexOf('/audio/');
    if (i < 0) return null;
    var path = url.substring(i + '/audio/'.length);
    final dot = path.lastIndexOf('.');
    if (dot > 0) path = path.substring(0, dot);
    final parts = path.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty && _langs.contains(parts.first)) parts.removeAt(0);
    if (parts.length < 2) return null;
    return AudioKey(parts.join('/'), parts.first);
  }
}

class PracticeMarks {
  static const _marksKey = 'pers_practice_marks_v1';
  static const _askKey = 'pers_practice_marks_ask';
  static const maxMarks = 800;

  /// Bumped on every change so a screen showing the marks can refresh.
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  // Writes are chained so two quick taps never overwrite each other.
  static Future<void> _tail = Future.value();

  /// For tests: forgets a write chain left over from an earlier test's zone.
  static void resetWritesForTest() => _tail = Future.value();

  static Future<List<PracticeMark>> all() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_marksKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List;
      return list.map(PracticeMark.fromJson).whereType<PracticeMark>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> add(PracticeMark mark) {
    final done = _tail.then((_) async {
      final marks = await all();
      marks.add(mark);
      final keep = marks.length > maxMarks ? marks.sublist(marks.length - maxMarks) : marks;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_marksKey, jsonEncode(keep.map((m) => m.toJson()).toList()));
      changes.value++;
    });
    _tail = done.catchError((_) {});
    return done;
  }

  static Future<void> clear() {
    final done = _tail.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_marksKey);
      changes.value++;
    });
    _tail = done.catchError((_) {});
    return done;
  }

  /// Whether the app may ask "did it help?" after a practice (default yes).
  static Future<bool> askEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_askKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setAskEnabled(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askKey, v);
    changes.value++;
  }
}
