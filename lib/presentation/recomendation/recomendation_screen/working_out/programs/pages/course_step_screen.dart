import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/notifications/awesome_notification_service.dart';
import 'package:riva_psy/presentation/settings/help_now_screen/help_now_screen.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/core/utils/audio_cover_map.dart';
import 'package:riva_psy/core/user_data/user.dart';

import '../data/course_flow.dart';
import '../data/course_progress_store.dart';
import '../models/course.dart';
import '../widgets/course_sheets.dart';
import 'course_audio_player.dart';
import 'situation_tool_screen.dart';
import 'course_checkin.dart';
import 'form_task_screen.dart';
import 'night_box_screen.dart';
import 'package:riva_psy/widgets/practice_feedback.dart';
import 'package:riva_psy/widgets/fit_words_text.dart';
import '../widgets/course_ui.dart';
import '../widgets/course_basis.dart';
import '../widgets/course_page_parts.dart';
import '../widgets/daily_thought_card.dart';


// One step: audio -> task -> small practices for the next days. Opening a
// step records it for the daily pace (done by CourseScreen before pushing).
class CourseStepScreen extends StatefulWidget {
  final Course course;
  final CourseStep step;
  final int index;

  const CourseStepScreen({Key? key, required this.course, required this.step, required this.index})
      : super(key: key);

  @override
  State<CourseStepScreen> createState() => _CourseStepScreenState();
}

class _CourseStepScreenState extends State<CourseStepScreen> {
  CourseProgress? _progress;
  final _scroll = ScrollController();
  final _taskKey = GlobalKey();
  final _audioKey = GlobalKey();
  final _microKey = GlobalKey();
  final _dailyKey = GlobalKey();
  // Which part of the lesson is unfolded; null follows what is to be done now.
  String? _openPhase;
  // Bumped on every change so the floating reading sheet redraws too.
  final _tick = ValueNotifier<int>(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _tick.value++;
  }

  int _dailyCount = 0;
  // Soft glow around the task card after the audio ends.
  bool _glow = false;
  // Soft glow around the player when the big button says "listen".
  bool _audioGlow = false;

  @override
  void dispose() {
    PracticeFeedback.inCourse--;
    _tick.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // After the audio (and the "how are you now?" check) the task is brought
  // into view and glows briefly — the task is what turns listening into a
  // skill, and it is easy to miss below the fold.
  Future<void> _focusTask() async {
    if (_progress == null || _state.taskDone || widget.step.night) return;
    await _unfold('do');
    await Future.delayed(const Duration(milliseconds: 350));
    final ctx = _taskKey.currentContext;
    if (!mounted || ctx == null) return;
    await Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 550), curve: Curves.easeInOut, alignment: 0.15);
    for (var i = 0; i < 3 && mounted; i++) {
      setState(() => _glow = true);
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() => _glow = false);
      await Future.delayed(const Duration(milliseconds: 450));
    }
  }

  @override
  void initState() {
    super.initState();
    PracticeFeedback.inCourse++;
    CourseProgressStore.load(widget.course.id).then((p) {
      if (mounted) setState(() => _progress = p);
    });
  }

  // First sentence of the description: enough to know what the week is about
  // without opening it. Short descriptions are shown whole.
  String _lead(String card) {
    if (card.length <= 140) return card;
    final m = RegExp(r'^.{20,}?[.!?](?=\s)').firstMatch(card);
    final first = m?.group(0) ?? card;
    return first.length < card.length ? first : card;
  }

  CourseStepState get _state => _progress!.step(widget.step.id);

  // Reading cards the course requires before the step counts as done (the
  // "what this course is not" texts): the step cannot finish without them.
  // Reading cards (a lesson whose texts are the content) instead of daily practices.
  bool get _reads => widget.course.microRead || widget.step.microRead;

  // A reading-and-writing lesson has no audio at all.
  bool get _hasAudio => widget.step.audioDocId != null || widget.step.extraAudioDocIds.isNotEmpty;

  int get _unreadRequired => widget.step.micro.where((m) => m.required && !_state.microDone.contains(m.id)).length;

  Future<void> _focusMicro() async {
    if (_reads) {
      await _openReading();
      return;
    }
    await _unfold('keep');
    final ctx = _microKey.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 500), curve: Curves.easeInOut, alignment: 0.05);
  }

  Future<void> _unfold(String phase) async {
    if (!mounted) return;
    setState(() => _openPhase = phase);
    await Future.delayed(const Duration(milliseconds: 320));
  }

  String get _autoPhase {
    if (_hasAudio && !_state.audioOk) return 'listen';
    if (!_state.taskDone) return 'do';
    return 'keep';
  }

  bool get _isDark => widget.step.night || widget.course.glass;

  // The reading cards ("прочитать перед записью") in a floating sheet.
  Future<void> _openReading() async {
    final dark = _isDark;
    await showCourseSheet(
      context,
      image: stepCoverAsset(widget.step),
      title: (_hasAudio ? 'course_read_before_audio' : 'course_read_before').tr(),
      dark: dark,
      builder: (_) => ValueListenableBuilder<int>(
        valueListenable: _tick,
        builder: (_, __, ___) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('course_micro_hint_read'.tr(),
                style: courseCaption().copyWith(color: courseMuted(dark), height: 1.45)),
            SizedBox(height: getVerticalSize(12)),
            for (final m in widget.step.micro) _micro(m, dark),
          ],
        ),
      ),
    );
  }

  Future<void> _persist() async {
    await CourseProgressStore.save(widget.course.id, _progress!);
    if (mounted) setState(() {});
  }

  Future<void> _openTask() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => widget.step.special == 'night_box'
            ? NightBoxScreen(course: widget.course)
            : FormTaskScreen(
                courseId: widget.course.id,
                task: widget.step.task,
                round: _progress!.round,
                course: widget.course,
                stepTitle: widget.step.title,
              ),
      ),
    );
    if (saved == true) {
      _state.taskDone = true;
      await _persist();
      if (_state.complete) {
        await _showDone();
      } else if (_unreadRequired > 0 && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('course_read_required_snack'.tr())));
        await _focusMicro();
      }
    }
  }

  // "Step complete": a calm moment with the next step offered. Only when both
  // the audio and the task are done.
  Future<void> _showDone() async {
    final p = _progress;
    final c = widget.course;
    if (p == null || !mounted || !_state.complete) return;
    final i = nextStepIndexAfter(c, p, widget.index);
    final n = i == null ? null : c.steps[i];
    await showStepDoneSheet(
      context: context,
      course: c,
      next: n,
      nextBlocked: n != null && stepBlockedByPace(c, p, n) && !CurrentUser.debugUnlockPace,
      nextLocked: n != null && !n.free && !CurrentUser.tariffIsOrion(),
      onOpenNext: () {
        if (i != null && mounted) Navigator.pop(context, i);
      },
    );
  }

  // The big button says "listen": bring the player into view and let it glow.
  Future<void> _focusAudio() async {
    await _unfold('listen');
    final ctx = _audioKey.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(ctx,
        duration: const Duration(milliseconds: 450), curve: Curves.easeInOut, alignment: 0.2);
    for (var i = 0; i < 2 && mounted; i++) {
      setState(() => _audioGlow = true);
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      setState(() => _audioGlow = false);
      await Future.delayed(const Duration(milliseconds: 400));
    }
  }

  // After every play-through: a quiet "how are you now?" check (not on the
  // night audio — the person may already be asleep), and the optional
  // follow-up notification some minutes later.
  Future<void> _onAudioFinished() async {
    final step = widget.step;
    if (step.followUpMinutes != null) {
      try {
        await AwesomeNotificationService().scheduleOneOff(
          idKey: 'course_followup_${widget.course.id}_${step.id}',
          at: DateTime.now().add(Duration(minutes: step.followUpMinutes!)),
          title: step.followUpTitle.isEmpty ? widget.course.title : step.followUpTitle,
          body: step.followUpBody,
          askPermission: false,
        );
      } catch (_) {}
    }
    if (step.night || !mounted || _progress == null) return;
    await showCourseCheckin(
      context: context,
      course: widget.course,
      progress: _progress!,
      onOpenStep: _openOtherStep,
    );
    if (!mounted) return;
    setState(() {});
    // Only nudge towards the task when the person is not having a hard time.
    if (_progress!.worseStreak == 0) _focusTask();
  }

  // From the "worse" answer: the calm practice, opened in place of this step.
  void _openOtherStep(String stepId) {
    final i = widget.course.steps.indexWhere((s) => s.id == stepId);
    if (i < 0) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => CourseStepScreen(course: widget.course, step: widget.course.steps[i], index: i)),
    );
  }

  // The big button at the bottom always says the one next thing to do.
  Widget _bottomBar(bool dark) {
    final c = widget.course;
    final p = _progress!;
    final s = _state;
    final next = nextStepIndexAfter(c, p, widget.index);
    final String label;
    final IconData icon;
    final VoidCallback onTap;
    if (!s.audioOk) {
      label = 'course_cta_listen';
      icon = Icons.headphones_rounded;
      onTap = _focusAudio;
    } else if (!s.taskDone) {
      label = 'course_task_open';
      icon = Icons.edit_outlined;
      onTap = _openTask;
    } else if (_unreadRequired > 0) {
      label = 'course_cta_read';
      icon = Icons.menu_book_outlined;
      onTap = _focusMicro;
    } else if (next != null) {
      label = 'course_next_step';
      icon = Icons.arrow_forward_rounded;
      onTap = () => Navigator.pop(context, next);
    } else {
      label = 'course_cta_done';
      icon = Icons.check_rounded;
      onTap = () => Navigator.pop(context);
    }
    final urge = urgeTool(c);
    final accent = courseAccent(dark);
    return Container(
      decoration: BoxDecoration(
        color: widget.course.glass ? kNightBg.withOpacity(0.72) : (dark ? kNightBg : AppColors.background),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? 0.35 : 0.07), blurRadius: 18, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: getPadding(left: 20, right: 20, top: 12, bottom: 12),
          child: Row(
            children: [
              if (urge != null) ...[
                Semantics(
                  button: true,
                  label: urge.title,
                  excludeSemantics: true,
                  child: Tooltip(
                    message: urge.title,
                    child: Material(
                      color: Colors.transparent,
                      shape: CircleBorder(side: BorderSide(color: accent.withOpacity(0.55))),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => SituationToolScreen(course: c, tool: urge))),
                        child: SizedBox(
                          width: getVerticalSize(52),
                          height: getVerticalSize(52),
                          child: Icon(Icons.spa_outlined, color: accent, size: getSize(24)),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: getHorizontalSize(12)),
              ],
              Expanded(child: CapsuleButton(label: label.tr(), icon: icon, dark: dark, onTap: onTap)),
            ],
          ),
        ),
      ),
    );
  }

  // "Urgent help" / "I do not feel safe": quiet, but with a comfortable touch
  // target (about 48 px high), since these are the safety links.
  Widget _help(bool dark) {
    final color = courseMuted(dark);
    Widget link(String key) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpNowScreen())),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: getPadding(right: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: Text(key.tr(),
                    style: courseCaption().copyWith(color: color, decoration: TextDecoration.underline, decorationColor: color)),
              ),
            ),
          ),
        );
    return Wrap(children: [link('course_urgent_help'), link('course_unsafe')]);
  }

  // Reading/practice cards. Tapping a card marks it; a marked card folds
  // into one line "Прочитано" (tap to open it again, with a way to un-mark).
  final Set<String> _microOpen = {};

  Widget _micro(CourseMicro m, bool dark) {
    final done = _state.microDone.contains(m.id);
    final open = !done || _microOpen.contains(m.id);
    final accent = courseAccent(dark);
    final doneKey = _reads ? 'course_micro_read' : 'course_micro_marked';
    return Padding(
      padding: getPadding(bottom: 10),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
        alignment: Alignment.topCenter,
        child: SoftCard(
          dark: dark,
          padding: getPadding(left: 16, top: 14, right: 12, bottom: open ? 14 : 12),
          onTap: () {
            if (!done) {
              final was = _state.complete;
              _state.microDone.add(m.id);
              _microOpen.remove(m.id);
              _persist().then((_) {
                // The last required card read: the step is complete now.
                if (!was && _state.complete) _showDone();
              });
            } else {
              setState(() => _microOpen.contains(m.id) ? _microOpen.remove(m.id) : _microOpen.add(m.id));
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.title,
                            style: AppStyle.txtSFProDisplayLight16.copyWith(
                                color: done ? courseSoft(dark) : courseText(dark), fontWeight: FontWeight.w600)),
                        if (done) ...[
                          SizedBox(height: getVerticalSize(2)),
                          Text(doneKey.tr(), style: courseCaption().copyWith(color: accent)),
                        ] else ...[
                          if (m.required) ...[
                            SizedBox(height: getVerticalSize(2)),
                            Text('course_micro_required'.tr(),
                                style: courseCaption().copyWith(color: accent, fontWeight: FontWeight.w700)),
                          ],
                          SizedBox(height: getVerticalSize(4)),
                          Text(m.body,
                              style: courseBody().copyWith(color: courseSoft(dark), height: 1.5)),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: getHorizontalSize(10)),
                  Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      size: getSize(24), color: done ? accent : courseMuted(dark)),
                ],
              ),
              if (done && open) ...[
                SizedBox(height: getVerticalSize(8)),
                Text(m.body, style: courseBody().copyWith(color: courseSoft(dark), height: 1.5)),
                SizedBox(height: getVerticalSize(4)),
                // The reading marks of the safety texts cannot be taken back:
                // they record that the person has read what the course is not.
                if (!_reads) GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    _state.microDone.remove(m.id);
                    _microOpen.remove(m.id);
                    _persist();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: Text('course_micro_unmark'.tr(),
                          style: courseCaption().copyWith(
                              color: courseMuted(dark),
                              decoration: TextDecoration.underline,
                              decorationColor: courseMuted(dark))),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _textLink(String label, Color color, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(label, style: courseBody().copyWith(color: color, fontWeight: FontWeight.w600)),
          ),
        ),
      );

  // The way into the reading cards; says how many are read and if any is required.
  Widget _readingRow(bool dark) {
    final step = widget.step;
    final accent = courseAccent(dark);
    final done = step.micro.where((m) => _state.microDone.contains(m.id)).length;
    return SoftCard(
      dark: dark,
      padding: getPadding(left: 16, top: 12, right: 12, bottom: 12),
      onTap: _openReading,
      child: Row(
        children: [
          Icon(Icons.menu_book_outlined, size: getSize(22), color: accent),
          SizedBox(width: getHorizontalSize(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((_hasAudio ? 'course_read_before_audio' : 'course_read_before').tr(),
                    style: AppStyle.txtSFProDisplayLight16
                        .copyWith(color: courseText(dark), fontWeight: FontWeight.w600)),
                Text(
                    'course_read_count'.tr(namedArgs: {'n': '$done', 'total': '${step.micro.length}'}) +
                        (_unreadRequired > 0 ? '  ·  ' + 'course_micro_required'.tr() : ''),
                    style: courseCaption().copyWith(color: _unreadRequired > 0 ? accent : courseMuted(dark))),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: courseMuted(dark)),
        ],
      ),
    );
  }

  // "Послушать", "Сделать", "Закрепить": one is open at a time.
  List<Widget> _phases(bool dark, bool taskDone) {
    final step = widget.step;
    final c = widget.course;
    final accent = courseAccent(dark);
    final open = _openPhase ?? _autoPhase;
    final daily = c.dailyThought && step.number != null;
    final practices = step.micro.isNotEmpty && !_reads;
    var n = 0;
    void toggle(String id) => setState(() => _openPhase = open == id ? 'none' : id);
    return [
      if (_hasAudio)
        CoursePhase(
          number: '${++n}',
          title: 'course_phase_listen'.tr(),
          subtitle: (_state.audioDone ? 'course_chip_done' : 'course_chip_todo').tr(),
          open: open == 'listen',
          done: _state.audioDone,
          dark: dark,
          onToggle: () => toggle('listen'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedContainer(
                key: _audioKey,
                duration: const Duration(milliseconds: 350),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: _audioGlow
                      ? [BoxShadow(color: accent.withOpacity(0.40), blurRadius: 24, spreadRadius: 2)]
                      : const [],
                ),
                child: CourseAudioPlayer(
                  docId: step.audioDocId,
                  listened: _state.audioDone,
                  dark: dark,
                  onListened: () {
                    _state.audioDone = true;
                    _persist();
                  },
                  onFinished: _onAudioFinished,
                ),
              ),
              // More audios of the same step (not part of "listened").
              for (final id in step.extraAudioDocIds) ...[
                SizedBox(height: getVerticalSize(12)),
                CourseAudioPlayer(
                    key: ValueKey('extra_$id'),
                    docId: id,
                    listened: false,
                    dark: dark,
                    showMark: false,
                    onListened: () {}),
              ],
            ],
          ),
        ),
      CoursePhase(
        number: '${++n}',
        title: 'course_phase_do'.tr(),
        subtitle: step.task.title,
        open: open == 'do',
        done: taskDone,
        dark: dark,
        onToggle: () => toggle('do'),
        child: AnimatedContainer(
          key: _taskKey,
          duration: const Duration(milliseconds: 350),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: _glow
                ? [BoxShadow(color: accent.withOpacity(0.45), blurRadius: 26, spreadRadius: 2)]
                : const [],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (step.task.intro.isNotEmpty) ...[
                Text(step.task.intro, style: courseBody().copyWith(color: courseSoft(dark), height: 1.55)),
                SizedBox(height: getVerticalSize(14)),
              ],
              CapsuleButton(
                dark: dark,
                label: (taskDone ? 'course_task_again' : 'course_task_open').tr(),
                onTap: _openTask,
              ),
              if (taskDone)
                Padding(
                  padding: getPadding(top: 8),
                  child: Text('course_task_done'.tr(), style: courseCaption().copyWith(color: accent)),
                ),
            ],
          ),
        ),
      ),
      if (daily || practices)
        CoursePhase(
          number: '${++n}',
          title: 'course_phase_keep'.tr(),
          subtitle: daily
              ? 'course_chip_daily_n'.tr(namedArgs: {'n': '$_dailyCount'})
              : step.micro.first.title,
          open: open == 'keep',
          done: daily ? _dailyCount >= 3 : step.micro.every((m) => _state.microDone.contains(m.id)),
          dark: dark,
          onToggle: () => toggle('keep'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (daily)
                DailyThoughtCard(
                    key: _dailyKey,
                    dark: dark,
                    onChanged: (v) {
                      if (mounted && v != _dailyCount) setState(() => _dailyCount = v);
                    }),
              if (practices) ...[
                SizedBox(key: _microKey, height: daily ? getVerticalSize(14) : 0),
                Text('course_micro_hint'.tr(),
                    style: courseCaption().copyWith(color: courseMuted(dark), height: 1.45)),
                SizedBox(height: getVerticalSize(10)),
                for (final m in step.micro) _micro(m, dark),
              ],
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final glass = widget.course.glass;
    final dark = step.night || glass;
    final accent = courseAccent(dark);
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: courseSoft(dark), height: 1.55);
    final numbered = widget.course.steps.where((s) => s.number != null).length;
    final pillText = step.number != null && numbered > 0
        ? 'course_step_of'.tr(namedArgs: {'n': '${step.number}', 'total': '$numbered'})
        : widget.course.groupOf(step).title;
    final taskDone = _progress != null && _state.taskDone;
    final lead = _lead(step.card);
    final longDesc = lead.length < step.card.length;
    final page = Scaffold(
      backgroundColor: glass ? Colors.transparent : (dark ? kNightBg : AppColors.background),
      bottomNavigationBar: _progress == null ? null : _bottomBar(dark),
      body: SafeArea(top: false, bottom: false, child: _progress == null
          ? CourseSkeleton(dark: dark)
          : SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CoverHeader(
                    coverAsset: stepCoverAsset(step),
                    height: glass ? 300 : 280,
                    dark: dark,
                    leftScrim: step.cover != null || (audioCoverAsset(step.coverKey)?.contains('/program_') ?? false),
                    onBack: () => Navigator.pop(context),
                    // Text in the left ~62%, the picture stays clear on the right.
                    child: FractionallySizedBox(
                      widthFactor: 0.62,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (pillText.isNotEmpty) ...[
                            MetaPill(pillText),
                            SizedBox(height: getVerticalSize(10)),
                          ],
                          // The step number is in the pill above, not in the title.
                          WholeWords(
                              child: Text(step.title,
                              style: AppStyle.txtH1.copyWith(
                                  color: Colors.white, fontSize: getFontSize(28), fontWeight: FontWeight.w300, height: 1.15))),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: getPadding(left: 20, right: 20, top: 16, bottom: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // One sentence on what the step is; the rest floats up on request.
                        Text(lead, style: body),
                        Wrap(
                          spacing: getHorizontalSize(20),
                          children: [
                            if (longDesc)
                              _textLink(
                                  'course_read_more'.tr(),
                                  accent,
                                  () => showCourseSheet(context,
                                      image: stepCoverAsset(step),
                                      title: 'course_about_step'.tr(),
                                      dark: dark,
                                      builder: (_) => Text(step.card,
                                          style: courseBody()
                                              .copyWith(color: courseSoft(dark), height: 1.65)))),
                            if (step.basis.isNotEmpty)
                              CourseBasisRow(text: step.basis, refIds: step.basisRefs, accent: accent),
                          ],
                        ),
                        // The sleep advice belongs to the night step only, not to
                        // every dark screen.
                        if (step.night) ...[
                          SizedBox(height: getVerticalSize(6)),
                          Text('course_night_sleep_hint'.tr(),
                              style: courseCaption().copyWith(color: courseMuted(dark), height: 1.45)),
                        ],
                        SizedBox(height: getVerticalSize(18)),
                        if (_reads && step.micro.isNotEmpty) ...[
                          _readingRow(dark),
                          SizedBox(height: getVerticalSize(12)),
                        ],
                        ..._phases(dark, taskDone),
                        SizedBox(height: getVerticalSize(8)),
                        _help(dark),
                        SizedBox(height: getVerticalSize(12)),
                        Text('course_step_hint'.tr(),
                            textAlign: TextAlign.center,
                            style: courseCaption().copyWith(color: courseMuted(dark), fontSize: getFontSize(13), height: 1.45)),
                      ],
                    ),
                  ),
                ],
              ),
            )),
    );
    return CourseTextScale(
        child: glass ? CourseBackdrop(asset: stepCoverAsset(widget.step), blur: true, child: page) : page);
  }
}
