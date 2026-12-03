import 'practice_marks.dart';

/// One plain-language observation from the person's own marks. Nothing is
/// shown before there are enough marks, and it is always phrased as "by your
/// marks" (a selection by what you noted), never as a diagnosis or advice.
class PracticeInsight {
  /// `kind_in_part`, `group_overall`, `word_group` or `word_kind`.
  final String type;
  final String part;

  /// A [PracticeKind] for `kind_in_part` and `word_kind`, a group id (audio
  /// tab) for `group_overall` and `word_group`.
  final String what;
  final int n;
  final double score;

  /// The person's own word, for the `word_*` types.
  final String? word;
  const PracticeInsight(this.type, this.part, this.what, this.n, this.score, {this.word});
}

class PracticeInsights {
  /// Marks needed in a bucket before it is allowed to say anything.
  static const minMarks = 3;

  /// How much better one kind must be than the other in the same part of the
  /// day (0..1 scale) to be mentioned.
  static const minGap = 0.25;

  /// Prior weight (in "marks") that pulls a small sample towards the middle.
  static const _prior = 2.0;

  /// Score of a bucket pulled towards 0.5 so two marks never look like a trend.
  static double smoothed(Iterable<PracticeMark> marks) {
    var sum = 0.0;
    var n = 0;
    for (final m in marks) {
      sum += PracticeVerdict.score(m.verdict);
      n++;
    }
    return (sum + 0.5 * _prior) / (n + _prior);
  }

  static double _mean(List<PracticeMark> marks) =>
      marks.fold<double>(0, (a, m) => a + PracticeVerdict.score(m.verdict)) / marks.length;

  static List<PracticeInsight> build(List<PracticeMark> marks, {DateTime? now}) {
    final out = <PracticeInsight>[];

    // 1. In a part of the day, one kind of practice helps clearly more than another.
    for (final part in PartOfDay.all) {
      final inPart = marks.where((m) => m.part == part).toList();
      final byKind = <String, List<PracticeMark>>{};
      for (final m in inPart) {
        byKind.putIfAbsent(m.kind, () => []).add(m);
      }
      final ready = byKind.entries.where((e) => e.value.length >= minMarks).toList();
      if (ready.length < 2) continue;
      ready.sort((a, b) => _mean(b.value).compareTo(_mean(a.value)));
      final best = ready.first;
      final next = ready[1];
      if (_mean(best.value) - _mean(next.value) >= minGap) {
        out.add(PracticeInsight('kind_in_part', part, best.key, best.value.length, _mean(best.value)));
      }
    }

    // 2. Audio groups that helped most often overall.
    final byGroup = <String, List<PracticeMark>>{};
    for (final m in marks) {
      if (m.kind == PracticeKind.audio && m.group.isNotEmpty) {
        byGroup.putIfAbsent(m.group, () => []).add(m);
      }
    }
    final groups = byGroup.entries
        .where((e) => e.value.length >= minMarks && smoothed(e.value) >= 0.7)
        .toList()
      ..sort((a, b) => smoothed(b.value).compareTo(smoothed(a.value)));
    for (final g in groups.take(2)) {
      out.add(PracticeInsight('group_overall', '', g.key, g.value.length, smoothed(g.value)));
    }

    // 3. What helps when it is one of the person's own words ("туман").
    final byWord = <String, List<PracticeMark>>{};
    for (final m in marks) {
      final w = m.word;
      if (w != null && w.isNotEmpty) byWord.putIfAbsent(w, () => []).add(m);
    }
    for (final e in byWord.entries) {
      final word = e.key;
      final inWord = e.value;
      final g = <String, List<PracticeMark>>{};
      for (final m in inWord) {
        if (m.kind == PracticeKind.audio && m.group.isNotEmpty) g.putIfAbsent(m.group, () => []).add(m);
      }
      final bestGroup = g.entries.where((x) => x.value.length >= minMarks && smoothed(x.value) >= 0.7).toList()
        ..sort((a, b) => smoothed(b.value).compareTo(smoothed(a.value)));
      if (bestGroup.isNotEmpty) {
        out.add(PracticeInsight('word_group', '', bestGroup.first.key, bestGroup.first.value.length,
            smoothed(bestGroup.first.value),
            word: word));
        continue;
      }
      final k = <String, List<PracticeMark>>{};
      for (final m in inWord) {
        k.putIfAbsent(m.kind, () => []).add(m);
      }
      final ready = k.entries.where((x) => x.value.length >= minMarks).toList()
        ..sort((a, b) => _mean(b.value).compareTo(_mean(a.value)));
      if (ready.length >= 2 && _mean(ready.first.value) - _mean(ready[1].value) >= minGap) {
        out.add(PracticeInsight('word_kind', '', ready.first.key, ready.first.value.length,
            _mean(ready.first.value),
            word: word));
      }
    }
    return out;
  }
}
