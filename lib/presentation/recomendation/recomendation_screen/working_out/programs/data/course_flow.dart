import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/core/utils/audio_cover_map.dart';

import '../models/course.dart';
import 'course_progress_store.dart';

// Where the person goes after a step. Only the numbered path has an order; the
// support blocks ("Первая опора", "На трудные часы") are toolboxes with no
// "next". Pure functions, so they can be tested without any screen.

/// Index of the step to offer after [index]: the next unfinished step of the
/// same numbered block, wrapping to an earlier unfinished one; null when the
/// block is finished or the step is not part of the numbered path.
int? nextStepIndexAfter(Course c, CourseProgress p, int index) {
  if (index < 0 || index >= c.steps.length) return null;
  final here = c.steps[index];
  if (here.number == null) return null;
  bool open(int i) => c.steps[i].groupId == here.groupId && !p.step(c.steps[i].id).complete;
  for (var i = index + 1; i < c.steps.length; i++) {
    if (open(i)) return i;
  }
  for (var i = 0; i < index; i++) {
    if (open(i)) return i;
  }
  return null;
}

/// Why a NEW step cannot be opened right now.
enum StepBlock { none, pace, previousNotDone, tomorrow }

/// For courses with [Course.dailyGate] a numbered step opens on the day AFTER
/// the previous numbered step of its block was completed (audio + task).
/// Other courses keep the plain "N new steps a day" pace.
StepBlock stepBlock(Course c, CourseProgress p, CourseStep step) {
  if (step.alwaysAvailable || p.step(step.id).started) return StepBlock.none;
  if (c.dailyGate) {
    if (step.number == null) return StepBlock.none;
    if (step.number! <= 1) return StepBlock.none;
    CourseStep? prev;
    for (final s in c.steps) {
      if (s.groupId == step.groupId && s.number == step.number! - 1) prev = s;
    }
    if (prev == null) return StepBlock.none;
    final ps = p.step(prev.id);
    if (!ps.complete) return StepBlock.previousNotDone;
    // Steps finished before the date was recorded count as "an earlier day".
    final done = DateTime.tryParse(ps.completedOn ?? '');
    if (done == null) return StepBlock.none;
    final n = DateTime.now();
    final days = DateTime(n.year, n.month, n.day).difference(DateTime(done.year, done.month, done.day)).inDays;
    return days >= c.gateDays ? StepBlock.none : StepBlock.tomorrow;
  }
  return p.canOpen(step.id, alwaysAvailable: step.alwaysAvailable, maxPerDay: c.maxNewPerDay)
      ? StepBlock.none
      : StepBlock.pace;
}

/// True when [step] is a NEW step that is not allowed yet.
bool stepBlockedByPace(Course c, CourseProgress p, CourseStep step) => stepBlock(c, p, step) != StepBlock.none;

/// The picture of a step: its own `cover`, else the audio cover.
String? stepCoverAsset(CourseStep step) =>
    step.cover ?? wideStepCover(audioCoverAsset(step.coverKey));

/// The urge/contact tool: the one a person may need in the worst moment.
CourseTool? urgeTool(Course c) {
  for (final t in c.tools) {
    if (t.id == 'urge' || t.id == 'contact') return t;
  }
  return c.tools.isEmpty ? null : c.tools.first;
}

/// Tomorrow morning at 9:00, local time (the one-off "next step" reminder).
DateTime tomorrowMorning([DateTime? now]) {
  final n = now ?? DateTime.now();
  return DateTime(n.year, n.month, n.day + 1, 9);
}

/// The step of a program that a daily set may offer next.
class ProgramStepOffer {
  final Course course;
  final CourseStep step;
  final int index;
  const ProgramStepOffer(this.course, this.step, this.index);

  SetProgramStep toSetStep() => SetProgramStep(
      courseId: course.id,
      stepId: step.id,
      title: step.title,
      courseTitle: course.cardTitle.isNotEmpty ? course.cardTitle : course.title,
      minutes: step.minutes);
}

/// The step of the program the person is going through that is worth offering
/// inside today's set: a numbered, ordinary step (no night box, no toolbox
/// step) that is not finished and that the program lets them open now. A step
/// already started comes first; otherwise the first one in order. Only
/// programs they have really begun count, the one touched most recently wins.
/// Null when there is none. [progress] is each program's progress by course id.
ProgramStepOffer? programStepForSet(List<Course> courses, Map<String, CourseProgress> progress, {DateTime? now}) {
  ProgramStepOffer? best;
  String bestDay = '';
  for (final c in courses) {
    final p = progress[c.id];
    if (p == null) continue;
    final begun = p.steps.values.any((s) => s.started || s.complete);
    if (!begun) continue;
    ProgramStepOffer? pick;
    for (var i = 0; i < c.steps.length; i++) {
      final st = c.steps[i];
      if (st.number == null || st.special != null || st.night || st.alwaysAvailable) continue;
      if (p.step(st.id).complete) continue;
      if (stepBlock(c, p, st) != StepBlock.none) continue;
      if (p.step(st.id).started) {
        pick = ProgramStepOffer(c, st, i);
        break;
      }
      pick ??= ProgramStepOffer(c, st, i);
    }
    if (pick == null) continue;
    // Most recent day anything was opened or finished in this program.
    var day = '';
    for (final k in p.opened.keys) {
      if (k.compareTo(day) > 0) day = k;
    }
    for (final s in p.steps.values) {
      final d = s.completedOn;
      if (d != null && d.compareTo(day) > 0) day = d;
    }
    if (best == null || day.compareTo(bestDay) > 0) {
      best = pick;
      bestDay = day;
    }
  }
  return best;
}
