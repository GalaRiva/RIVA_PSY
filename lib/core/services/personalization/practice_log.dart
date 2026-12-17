import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

// What was actually done: the memory behind «Для вас». Like the marks, it is
// kept only in SharedPreferences on this phone (not in the diary backup, not
// on any server) and one button erases it.

/// Who started a practice. Only [self] counts as "the person comes back to
/// this": what the app itself suggested must not prove itself.
class PracticeSource {
  static const self = 'self';
  static const set = 'set';
  static const program = 'program';
  static const card = 'card';

  /// Url (or `breath`) the app is about to start on its own initiative ->
  /// who asked for it and when.
  static final Map<String, MapEntry<String, DateTime>> _pending = {};
  static const _pendingFor = Duration(hours: 2);

  static void expect(String url, String source, {DateTime? now}) =>
      _pending[url] = MapEntry(source, now ?? DateTime.now());

  static String of(String url, {DateTime? now}) {
    final p = _pending[url];
    if (p == null) return self;
    if ((now ?? DateTime.now()).difference(p.value) > _pendingFor) {
      _pending.remove(url);
      return self;
    }
    return p.key;
  }

  /// Like [of], but forgets the expectation (for things that start only once).
  static String take(String url, {DateTime? now}) {
    final source = of(url, now: now);
    _pending.remove(url);
    return source;
  }

  static void forget() => _pending.clear();
}

class PracticeEvent {
  /// The same identity as [PracticeMark.key]: audio path, `breath_4_6`,
  /// `journal/<topic>`, `workout`.
  final String key;

  /// `audio`, `breath`, `journal`, `workout` or `set` (a daily set was built).
  final String kind;

  /// Emotion group when known, '' otherwise.
  final String group;
  final String source;
  final bool completed;
  final DateTime at;

  /// For `set`: how hard it was (1..3).
  final int? hard;

  const PracticeEvent({
    required this.key,
    required this.kind,
    this.group = '',
    this.source = PracticeSource.self,
    this.completed = false,
    required this.at,
    this.hard,
  });

  PracticeEvent done() =>
      PracticeEvent(key: key, kind: kind, group: group, source: source, completed: true, at: at, hard: hard);

  Map<String, dynamic> toJson() => {
        'k': key,
        'd': kind,
        'g': group,
        's': source,
        'c': completed,
        't': at.millisecondsSinceEpoch,
        if (hard != null) 'h': hard,
      };

  static PracticeEvent? fromJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      return PracticeEvent(
        key: m['k'] as String,
        kind: m['d'] as String,
        group: (m['g'] as String?) ?? '',
        source: (m['s'] as String?) ?? PracticeSource.self,
        completed: m['c'] == true,
        at: DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
        hard: (m['h'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }
}

class PracticeLog {
  static const _key = 'pers_practice_log_v1';
  static const maxEvents = 800;

  /// Playing for less than this is a preview, not a practice.
  static const minListened = Duration(seconds: 60);

  /// The same practice again within this time is the same sitting.
  static const sameSitting = Duration(minutes: 30);

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static Future<void> _tail = Future.value();

  static Future<List<PracticeEvent>> all() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List).map(PracticeEvent.fromJson).whereType<PracticeEvent>().toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _write(List<PracticeEvent> list) async {
    final keep = list.length > maxEvents ? list.sublist(list.length - maxEvents) : list;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(keep.map((e) => e.toJson()).toList()));
    changes.value++;
  }

  /// Adds a practice; within one sitting it only upgrades "started" to
  /// "completed".
  static Future<void> add(PracticeEvent event) {
    final done = _tail.then((_) async {
      final list = await all();
      final i = list.lastIndexWhere((e) => e.key == event.key && e.kind == event.kind);
      if (i >= 0 && event.kind != 'set' && event.at.difference(list[i].at).abs() < sameSitting) {
        if (event.completed && !list[i].completed) {
          list[i] = list[i].done();
          await _write(list);
        }
        return;
      }
      list.add(event);
      await _write(list);
    });
    _tail = done.catchError((_) {});
    return done;
  }

  static Future<void> clear() {
    final done = _tail.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      PracticeSource.forget();
      changes.value++;
    });
    _tail = done.catchError((_) {});
    return done;
  }
}
