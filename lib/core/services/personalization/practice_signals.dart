import 'practice_log.dart';
import 'practice_marks.dart';

// One answer to "what already works for this person", from two things: what
// they marked, and what they come back to on their own. A mark always weighs
// more than a habit, and a latest «Нет» removes the practice altogether.

class PracticeSignals {
  /// Latest mark is «Помогло».
  final Set<String> helped;

  /// Opened by the person and finished on at least [returnDays] different days.
  final Set<String> returns;

  /// Latest mark is «Нет»: not offered.
  final Set<String> rejected;

  /// Marked «Помогло» while the person was in the word they picked now.
  final Set<String> helpedForWord;

  const PracticeSignals(
      {this.helped = const {},
      this.returns = const {},
      this.rejected = const {},
      this.helpedForWord = const {}});

  static const none = PracticeSignals();

  static const returnDays = 3;

  /// Older marks and visits stop counting here (they fade before that).
  static const memoryDays = 60;

  static PracticeSignals from(List<PracticeMark> marks, List<PracticeEvent> log, DateTime now, {String? word}) {
    bool fresh(DateTime t) => now.difference(t).inDays <= memoryDays;
    final latest = <String, PracticeMark>{};
    for (final m in marks) {
      if (!fresh(m.at)) continue;
      final cur = latest[m.key];
      if (cur == null || m.at.isAfter(cur.at)) latest[m.key] = m;
    }
    final rejected = {for (final e in latest.entries) if (e.value.verdict == PracticeVerdict.no) e.key};
    final helped = {for (final e in latest.entries) if (e.value.verdict == PracticeVerdict.helped) e.key};

    final days = <String, Set<String>>{};
    for (final p in log) {
      // Only the person's own choice, finished: what the app suggested must
      // not become proof for suggesting it again.
      if (!p.completed || p.source != PracticeSource.self || !fresh(p.at)) continue;
      if (p.kind != PracticeKind.audio && p.kind != PracticeKind.breath) continue;
      days.putIfAbsent(p.key, () => {}).add('${p.at.year}-${p.at.month}-${p.at.day}');
    }
    final returns = {
      for (final e in days.entries)
        if (e.value.length >= returnDays && !rejected.contains(e.key)) e.key
    };
    final helpedForWord = {
      if (word != null)
        for (final m in marks)
          if (m.word == word && m.verdict == PracticeVerdict.helped && helped.contains(m.key)) m.key
    };
    return PracticeSignals(helped: helped, returns: returns, rejected: rejected, helpedForWord: helpedForWord);
  }
}
