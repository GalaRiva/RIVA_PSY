import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import 'care_steps.dart';
import 'daily_set.dart';
import 'for_you_store.dart';
import 'helpful_time.dart';
import 'practice_log.dart';
import 'practice_marks.dart';

/// «Мои слова»: the person names their own states ("туман", "буря", "ватные
/// ноги") and the app uses those words in the daily set and in what it learns
/// from the marks. Words are always shown in quotes exactly as written (never
/// inflected), so they read the same in every language. They live in
/// SharedPreferences on this phone, outside the diary backup.
class MyWord {
  final String id;
  final String word;

  /// The audio group this state is closest to (Firestore `tab`), or null.
  final String? group;
  const MyWord({required this.id, required this.word, this.group});

  Map<String, dynamic> toJson() => {'i': id, 'w': word, if (group != null) 'g': group};

  static MyWord? fromJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      final w = (m['w'] as String).trim();
      if (w.isEmpty) return null;
      return MyWord(id: m['i'] as String, word: w, group: m['g'] as String?);
    } catch (_) {
      return null;
    }
  }
}

enum WordProblem { tooShort, exists, limit }

class MyWords {
  static const _key = 'pers_words_v1';
  static const maxWords = 20;
  static const minLength = 2;
  static const maxLength = 24;

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static Future<void> _tail = Future.value();

  static Future<List<MyWord>> all() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List).map(MyWord.fromJson).whereType<MyWord>().toList();
    } catch (_) {
      return [];
    }
  }

  /// One line of text, no more than [maxLength] letters.
  static String clean(String input) {
    final t = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.length > maxLength ? t.substring(0, maxLength).trim() : t;
  }

  static WordProblem? check(String word, List<MyWord> existing, {String? exceptId}) {
    final w = clean(word);
    if (w.length < minLength) return WordProblem.tooShort;
    if (existing.any((e) => e.id != exceptId && e.word.toLowerCase() == w.toLowerCase())) return WordProblem.exists;
    if (exceptId == null && existing.length >= maxWords) return WordProblem.limit;
    return null;
  }

  static Future<void> _write(List<MyWord> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(list.map((w) => w.toJson()).toList()));
    changes.value++;
  }

  /// Adds a word, or changes the one with [id]. Returns what is wrong, or null.
  static Future<WordProblem?> save(String word, {String? group, String? id}) async {
    WordProblem? problem;
    final done = _tail.then((_) async {
      final list = await all();
      problem = check(word, list, exceptId: id);
      if (problem != null) return;
      final w = clean(word);
      if (id == null) {
        list.add(MyWord(id: DateTime.now().microsecondsSinceEpoch.toString(), word: w, group: group));
      } else {
        final i = list.indexWhere((e) => e.id == id);
        if (i >= 0) list[i] = MyWord(id: id, word: w, group: group);
      }
      await _write(list);
    });
    _tail = done.catchError((_) {});
    await done;
    return problem;
  }

  static Future<void> remove(String id) {
    final done = _tail.then((_) async {
      final list = await all();
      list.removeWhere((e) => e.id == id);
      await _write(list);
    });
    _tail = done.catchError((_) {});
    return done;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    changes.value++;
  }
}

/// The word the person is "in" right now: set when they build a set for a
/// state, attached to the marks they give in the next hours, so the app can
/// later say what helps when it is «туман». Kept in memory only.
class PersonalizationContext {
  static String? _word;
  static DateTime? _at;
  static const ttl = Duration(hours: 3);

  static void setWord(String? word, {DateTime? now}) {
    _word = word;
    _at = word == null ? null : (now ?? DateTime.now());
  }

  static int? _hard;
  static int? _energy;
  static DateTime? _stateAt;

  static void setState(int hard, int energy, {DateTime? now}) {
    _hard = hard;
    _energy = energy;
    _stateAt = now ?? DateTime.now();
  }

  static bool _stateFresh(DateTime? now) {
    final at = _stateAt;
    return at != null && (now ?? DateTime.now()).difference(at) <= ttl;
  }

  static int? hard({DateTime? now}) => _stateFresh(now) ? _hard : null;
  static int? energy({DateTime? now}) => _stateFresh(now) ? _energy : null;

  static void forgetState() {
    _hard = null;
    _energy = null;
    _stateAt = null;
  }

  static String? word({DateTime? now}) {
    final w = _word;
    final at = _at;
    if (w == null || at == null) return null;
    return (now ?? DateTime.now()).difference(at) > ttl ? null : w;
  }
}

/// Everything the personalization remembers, in one place, so one button can
/// erase it all.
class PersonalizationData {
  static Future<void> eraseAll() async {
    await PracticeMarks.clear();
    await DailySetStore.clear();
    await MyWords.clear();
    PersonalizationContext.setWord(null);
    PersonalizationContext.forgetState();
    await PracticeLog.clear();
    await ForYouStore.clear();
    await HelpfulReminder.disable();
    await CareStepStore.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pers_set_use_diary');
  }
}
