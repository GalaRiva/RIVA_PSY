import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'audio_catalog.dart';
import 'practice_insights.dart';
import 'practice_marks.dart';

// «Мой набор на сегодня»: the person marks, in about ten seconds, how hard it
// is, how much energy there is and how many minutes there are; the app puts
// together a short path (breathing, then one or two audios) from the catalog.
// Plain rules, no AI, no server: the same answers on the same day give the
// same set, and every item says why it is there. The answers are kept only on
// this phone (SharedPreferences, outside the diary backup).

class SetInput {
  /// 1 bearable, 2 hard, 3 very hard.
  final int hard;

  /// 1 little, 2 some, 3 plenty.
  final int energy;

  /// 3, 7, 15 or 25.
  final int minutes;

  /// An audio group the person picked ("what is closest"), or null.
  final String? emotion;

  const SetInput({required this.hard, required this.energy, required this.minutes, this.emotion});

  Map<String, dynamic> toJson() => {'h': hard, 'e': energy, 'm': minutes, if (emotion != null) 'g': emotion};

  static SetInput? fromJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      return SetInput(
          hard: (m['h'] as num).toInt().clamp(1, 3),
          energy: (m['e'] as num).toInt().clamp(1, 3),
          minutes: (m['m'] as num).toInt(),
          emotion: m['g'] as String?);
    } catch (_) {
      return null;
    }
  }
}

class SetItem {
  static const breath = 'breath';
  static const audio = 'audio';

  /// An optional short writing practice at the end of a longer set.
  static const write = 'write';

  final String type;
  final CatalogAudio? audioItem;
  final int minutes;

  /// Why it is in the set: `chosen`, `helps`, `diary`, `calm`, `short` or '' (no line).
  final String reason;

  /// For `write`: `journal` (then [topic] is a «Хлебные крошки» topic id),
  /// `desires` or `happiness`.
  final String? writeKind;
  final String? topic;
  const SetItem(this.type, this.minutes, {this.audioItem, this.reason = '', this.writeKind, this.topic});

  String get key => type == audio ? audioItem!.docId : type;
}

class DailySet {
  final List<SetItem> items;

  /// The pool was cut to what the free plan opens.
  final bool freeOnly;
  const DailySet(this.items, {this.freeOnly = false});

  int get totalMinutes => items.fold(0, (a, i) => a + i.minutes);
}

class DailySetBuilder {
  /// Groups a set may draw audio from. The depression and introduction groups
  /// are left out unless the person asks for depression: a random audio from
  /// there would be out of place.
  static const pool = [
    'wrath', 'panic', 'fear2', 'sorrow', 'resentment', 'uncertainty', 'disgust', 'guilt',
    'laziness', 'loneliness', 'lostness', 'meditation',
  ];

  /// What the free plan opens (everything else needs a subscription).
  static const freeGroups = ['panic'];

  static const breathMinutes = 2;
  static const writeMinutes = 5;

  /// Named emotion -> «Хлебные крошки» topic (the same pairs the first-launch
  /// question uses).
  static const journalTopics = {
    'fear2': 'catastrophizing',
    'resentment': 'resentment',
    'wrath': 'anger_iceberg',
    'laziness': 'apathy_burnout',
    'loneliness': 'loneliness',
    'lostness': 'relationship_patterns',
  };

  /// The writing practice for this set, or null: only with 15 minutes or more,
  /// some energy, not "very hard", and never in a panic.
  static SetItem? writingFor(SetInput input, DateTime now) {
    if (input.minutes < 15 || input.energy < 2 || input.hard == 3 || input.emotion == 'panic') return null;
    final topic = journalTopics[input.emotion];
    if (topic != null) return SetItem(SetItem.write, writeMinutes, writeKind: 'journal', topic: topic);
    // No topic of its own: «Желания» and «Счастье в фокусе» take turns by day.
    return SetItem(SetItem.write, writeMinutes, writeKind: now.day.isEven ? 'desires' : 'happiness');
  }

  static const _veryHardGroups = {
    'panic': 1.0, 'fear2': 0.8, 'meditation': 0.7, 'sorrow': 0.6, 'loneliness': 0.6, 'lostness': 0.5,
  };

  static double _affinity(SetInput input, String group, Map<String, double> diary) {
    final chosen = input.emotion;
    if (chosen != null) {
      if (group == chosen) return 1.0;
      return group == 'meditation' ? 0.35 : 0.05;
    }
    // Nothing named: the last days of the diary (on this phone) tilt the order.
    final fromDiary = 0.4 * (diary[group] ?? 0.0);
    if (input.hard == 3) return (_veryHardGroups[group] ?? 0.0) + fromDiary;
    if (group == 'meditation') return 0.6 + fromDiary;
    if (input.hard == 1 && (group == 'laziness' || group == 'uncertainty')) return 0.6 + fromDiary;
    return 0.5 + fromDiary;
  }

  /// Stable pseudo-random 0..0.1 so a set changes from day to day but not on
  /// every rebuild.
  static double _jitter(String key, DateTime now, int variant) {
    final day = now.year * 400 + now.month * 31 + now.day;
    var h = day * 31 + variant * 7919;
    for (final c in key.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return (h % 100) / 1000.0;
  }

  static double _score(CatalogAudio a, SetInput input, List<PracticeMark> marks, Map<String, int> recent,
      Map<String, double> diary, DateTime now, int variant) {
    var s = _affinity(input, a.group, diary);
    final inGroup = marks.where((m) => m.kind == PracticeKind.audio && m.group == a.group).toList();
    if (inGroup.length >= PracticeInsights.minMarks) {
      s += 0.8 * (PracticeInsights.smoothed(inGroup) - 0.5);
    }
    if (input.energy == 1) {
      s += a.minutes <= 4 ? 0.3 : (a.minutes <= 6 ? 0.1 : -0.3);
    } else if (input.energy == 2 && a.minutes <= 8) {
      s += 0.1;
    }
    final seen = recent[a.docId];
    if (seen != null && now.millisecondsSinceEpoch - seen < const Duration(days: 3).inMilliseconds) s -= 0.5;
    return s + _jitter(a.docId, now, variant);
  }

  /// Why an audio is in the set (a short reason, or '').
  static String _reason(CatalogAudio a, SetInput input, List<PracticeMark> marks, Map<String, double> diary) {
    final inGroup = marks.where((m) => m.kind == PracticeKind.audio && m.group == a.group).toList();
    if (inGroup.length >= PracticeInsights.minMarks && PracticeInsights.smoothed(inGroup) >= 0.65) return 'helps';
    if (input.emotion != null && a.group == input.emotion) return 'chosen';
    if (input.emotion == null && (diary[a.group] ?? 0) >= 0.5) return 'diary';
    if (input.hard == 3) return 'calm';
    if (input.energy == 1 && a.minutes <= 4) return 'short';
    return '';
  }

  static bool _breathHelps(List<PracticeMark> marks) {
    final b = marks.where((m) => m.kind == PracticeKind.breath).toList();
    return b.length >= PracticeInsights.minMarks && PracticeInsights.smoothed(b) >= 0.65;
  }

  static List<CatalogAudio> candidates(
    SetInput input,
    List<CatalogAudio> catalog, {
    required bool free,
  }) {
    final allowed = <String>{...pool};
    if (input.emotion == 'depression') allowed.add('depression');
    var groups = allowed;
    if (free) groups = allowed.where(freeGroups.contains).toSet();
    return catalog.where((a) => groups.contains(a.group)).toList();
  }

  /// Another audio for one slot of a set ("something else"): the best
  /// candidate not shown yet that is no longer than [maxMinutes] (plus one).
  /// Null when nothing fits.
  static SetItem? replacement({
    required SetInput input,
    required List<CatalogAudio> catalog,
    required List<PracticeMark> marks,
    required Map<String, int> recent,
    required DateTime now,
    required int maxMinutes,
    required Set<String> exclude,
    Map<String, double> diary = const {},
    bool free = false,
    int variant = 1,
  }) {
    final maxLen = (input.hard == 3 || input.energy == 1) ? 6 : 999;
    final cands = candidates(input, catalog, free: free)
        .where((a) => !exclude.contains(a.docId) && a.minutes <= maxLen && a.minutes <= maxMinutes + 1)
        .toList();
    if (cands.isEmpty) return null;
    CatalogAudio? best;
    var bestScore = -1e9;
    for (final a in cands) {
      final sc = _score(a, input, marks, recent, diary, now, variant);
      if (sc > bestScore) {
        bestScore = sc;
        best = a;
      }
    }
    return SetItem(SetItem.audio, best!.minutes, audioItem: best, reason: _reason(best, input, marks, diary));
  }

  /// Builds the set. [exclude] keeps already shown audios out (the "another
  /// one" button); [variant] shifts the day jitter.
  static DailySet build({
    required SetInput input,
    required List<CatalogAudio> catalog,
    required List<PracticeMark> marks,
    required Map<String, int> recent,
    required DateTime now,
    Map<String, double> diary = const {},
    bool free = false,
    Set<String> exclude = const {},
    int variant = 0,
    bool writing = false,
  }) {
    final cands = candidates(input, catalog, free: free).where((a) => !exclude.contains(a.docId)).toList();
    final scored = {for (final a in cands) a.docId: _score(a, input, marks, recent, diary, now, variant)};
    cands.sort((a, b) => scored[b.docId]!.compareTo(scored[a.docId]!));

    // The writing practice opens only with a subscription, so never on free.
    final write = (writing && !free) ? writingFor(input, now) : null;
    // Its minutes are set aside before the audios are chosen.
    final minutes = input.minutes - (write == null ? 0 : writeMinutes);
    final items = <SetItem>[];
    var used = 0;

    final withBreath = input.hard >= 2 || minutes <= 3 || (_breathHelps(marks) && minutes >= 7);
    if (withBreath) {
      items.add(const SetItem(SetItem.breath, breathMinutes, reason: ''));
      used += breathMinutes;
    }

    // Very hard or little energy: at most two audios, none long.
    final maxAudios = (input.hard == 3 || input.energy == 1) ? 2 : (minutes >= 25 ? 3 : (minutes >= 15 ? 2 : 1));
    final maxLen = input.hard == 3 ? 6 : (input.energy == 1 ? 6 : 999);
    final picked = <CatalogAudio>[];
    // For 3 minutes: breathing alone when it is hard; one short audio when it is bearable.
    final audioBudget = (minutes <= 3 && withBreath) ? 0 : maxAudios;
    for (var slot = 0; slot < audioBudget; slot++) {
      final remaining = minutes - used;
      CatalogAudio? best;
      for (final a in cands) {
        if (picked.contains(a)) continue;
        if (a.minutes > maxLen) continue;
        if (a.minutes > remaining + 1) continue;
        // Two audios from one group in a row are only taken when nothing else fits.
        if (slot > 0 && picked.any((p) => p.group == a.group) && cands.any((o) => !picked.contains(o) && o.group != a.group && o.minutes <= remaining + 1 && o.minutes <= maxLen)) {
          continue;
        }
        best = a;
        break;
      }
      if (best == null) break;
      picked.add(best);
      used += best.minutes;
    }
    // A closing calm audio (meditation) goes last.
    picked.sort((a, b) => (a.group == 'meditation' ? 1 : 0).compareTo(b.group == 'meditation' ? 1 : 0));
    for (final a in picked) {
      items.add(SetItem(SetItem.audio, a.minutes, audioItem: a, reason: _reason(a, input, marks, diary)));
    }
    if (items.isEmpty) items.add(const SetItem(SetItem.breath, breathMinutes));
    if (write != null) items.add(write);
    return DailySet(items, freeOnly: free);
  }
}

/// Everything the set remembers, on this phone only.
class DailySetStore {
  static const _lastKey = 'pers_set_last_v1';
  static const _recentKey = 'pers_set_recent_v1';

  static Future<SetInput?> last() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastKey);
      if (raw == null) return null;
      return SetInput.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveLast(SetInput input) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastKey, jsonEncode(input.toJson()));
  }

  /// docId -> when it was last started (kept for a week).
  static Future<Map<String, int>> recent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recentKey);
      if (raw == null) return {};
      final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return m.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> markStarted(String docId, {DateTime? now}) async {
    final t = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final cur = await recent();
    cur[docId] = t;
    cur.removeWhere((_, v) => t - v > const Duration(days: 7).inMilliseconds);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_recentKey, jsonEncode(cur));
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastKey);
    await prefs.remove(_recentKey);
  }
}
