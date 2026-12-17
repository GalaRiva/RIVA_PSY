import 'dart:math' as math;

import 'practice_marks.dart';

/// How much a bucket of marks says: pulled towards the middle while there are
/// few, and older marks weigh less.
class PracticeInsights {
  /// Marks needed in a bucket before it changes anything.
  static const minMarks = 3;

  /// Prior weight (in "marks") that pulls a small sample towards the middle.
  static const _prior = 2.0;

  /// An older mark weighs less: half after this many days.
  static const halfLifeDays = 30;

  /// Score 0..1; with [now], older marks count for less.
  static double smoothed(Iterable<PracticeMark> marks, {DateTime? now}) {
    var sum = 0.0;
    var n = 0.0;
    for (final m in marks) {
      final age = now == null ? 0 : now.difference(m.at).inDays;
      final w = age <= 0 ? 1.0 : math.pow(0.5, age / halfLifeDays).toDouble();
      sum += w * PracticeVerdict.score(m.verdict);
      n += w;
    }
    return (sum + 0.5 * _prior) / (n + _prior);
  }
}
