import 'package:riva_psy/widgets/fit_words_text.dart';
import 'dart:io' show Platform;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/user_data/user.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/custom_bottom_bar.dart';
import 'package:riva_psy/widgets/medical_disclaimer.dart';
import 'package:riva_psy/widgets/pressable_scale.dart';

import 'package:riva_psy/presentation/initial_setup/onboarding/onboarding_concern.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/course_progress_store.dart';
import '../data/course_flow.dart';
import '../models/course.dart';
import '../widgets/course_sheets.dart';
import '../widgets/course_ui.dart';
import '../widgets/course_basis.dart';
import '../widgets/course_about.dart';
import '../widgets/course_page_parts.dart';
import '../widgets/daily_thought_card.dart';
import 'course_audio_player.dart';
import 'course_insights_screen.dart';
import 'course_library_screen.dart';
import 'course_paywall_page.dart';
import 'course_step_screen.dart';
import 'course_welcome_screen.dart';
import 'screening_screen.dart';
import 'situation_tool_screen.dart';

// The course home: one clear "today" card, the steps, the always-open tools
// and the personal library. No percentages, no streaks — a skipped day is
// not a failure. New steps are paced (max 2 a day); repeats, the tools and
// help are never limited.
class CourseScreen extends StatefulWidget {
  final Course course;
  const CourseScreen({Key? key, required this.course}) : super(key: key);

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  // A dark glass course (see CourseBackdrop) swaps the light palette.
  bool get _g => widget.course.glass;
  Color get _ink => _g ? Colors.white : AppColors.textPrimary;
  Color get _accent => _g ? kNightAccent : AppColors.primary;
  Color get _tint => _g ? Colors.white.withOpacity(0.10) : AppColors.primaryLight;
  Color get _line => _g ? Colors.white.withOpacity(0.14) : AppColors.divider;
  Color get _surface => _g ? Colors.white.withOpacity(0.08) : AppColors.surface;

  CourseProgress? _progress;
  // Android-only tip about the app-icon shortcut, dismissible for good.
  bool _showShortcutHint = false;
  // The onboarding answer, used to choose which block "today" starts in.
  String? _concernKey;
  // Support blocks start folded; the ones the person opened stay open.
  final Set<String> _openModules = {};
  bool _modulesInit = false;
  final Set<String> _openGroups = {};
  // A one-time "start here" hint on the Today card.
  bool _hintSeen = true;
  final _scroll = ScrollController();
  // The floating "urge" button appears once the person scrolls past the Today
  // card; at the top the main button must not be covered.
  bool _urgeVisible = false;

  Course get _c => widget.course;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final v = _scroll.hasClients && _scroll.offset > getVerticalSize(280);
      if (v != _urgeVisible && mounted) setState(() => _urgeVisible = v);
    });
    _init();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _concernKey = (await OnboardingPrefs.concern())?.key;
    final hintPrefs = await SharedPreferences.getInstance();
    if (!(hintPrefs.getBool('course_today_hint_seen_${_c.id}') ?? false) && mounted) {
      setState(() => _hintSeen = false);
    }
    if (Platform.isAndroid) {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('shortcut_hint_dismissed_v1') ?? false) && mounted) {
        setState(() => _showShortcutHint = true);
      }
    }
    final p = await CourseProgressStore.load(_c.id);
    if (!mounted) return;
    setState(() => _progress = p);
    if (!p.screened && _c.screening.isNotEmpty) {
      final ok = await Navigator.push<bool>(
          context, MaterialPageRoute(builder: (_) => ScreeningScreen(course: _c)));
      if (!mounted) return;
      if (ok == true) {
        p.screened = true;
        await CourseProgressStore.save(_c.id, p);
        if (mounted) setState(() {});
      } else {
        // Closes this course page (the screening already closed itself).
        if (Navigator.canPop(context)) Navigator.pop(context);
        return;
      }
    }
    await _maybeWelcome();
  }

  // The short "how it works" pages, once per program.
  Future<void> _maybeWelcome() async {
    if (_c.welcome.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'course_welcome_seen_${_c.id}';
    if (prefs.getBool(key) ?? false) return;
    await prefs.setBool(key, true);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CourseWelcomeScreen(course: _c)));
  }

  Future<void> _reload() async {
    final p = await CourseProgressStore.load(_c.id);
    if (mounted) setState(() => _progress = p);
  }

  bool get _isOrion => CurrentUser.tariffIsOrion();

  Future<void> _openStep(int index) async {
    final step = _c.steps[index];
    final p = _progress!;
    if (!step.free && !_isOrion) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => CoursePaywallPage(freeNote: _c.freeNote)));
      return;
    }
    if (stepBlockedByPace(_c, p, step) && !CurrentUser.debugUnlockPace) {
      // Not a refusal: why, when it opens, and one reminder.
      await showTomorrowSheet(
          context: context,
          course: _c,
          step: step,
          previousFirst: stepBlock(_c, p, step) == StepBlock.previousNotDone);
      return;
    }
    p.markOpened(step.id, alwaysAvailable: step.alwaysAvailable);
    await CourseProgressStore.save(_c.id, p);
    if (!_hintSeen) {
      _hintSeen = true;
      SharedPreferences.getInstance().then((x) => x.setBool('course_today_hint_seen_${_c.id}', true));
    }
    if (!mounted) return;
    // The step page answers with the index of the next step when the person
    // taps "Next step" there.
    final next = await Navigator.push<int>(
        context, MaterialPageRoute(builder: (_) => CourseStepScreen(course: _c, step: step, index: index)));
    await _reload();
    if (next != null && mounted) _openStep(next);
  }

  // The block "today" works in: where the person last started something,
  // otherwise the block that matches their onboarding answer, otherwise the
  // first suggested block. Blocks that are finished are skipped.
  int? _nextIndex() {
    final p = _progress!;
    bool blockDone(String id) => _c.steps
        .where((s) => s.groupId == id)
        .every((s) => p.step(s.id).complete);
    final suggested = _c.groups.where((g) => g.suggest && _c.steps.any((s) => s.groupId == g.id)).toList();
    if (suggested.isEmpty) return null;
    String? lastStartedBlock;
    for (final s in _c.steps) {
      if (_c.groupOf(s).suggest && p.step(s.id).started) lastStartedBlock = s.groupId;
    }
    CourseGroup? first;
    if (lastStartedBlock != null && !blockDone(lastStartedBlock)) {
      first = suggested.firstWhere((g) => g.id == lastStartedBlock);
    } else {
      final byConcern = suggested.where((g) => g.startConcerns.contains(_concernKey) && !blockDone(g.id));
      first = byConcern.isNotEmpty ? byConcern.first : null;
    }
    final order = [if (first != null) first, ...suggested.where((g) => g != first)];
    for (final g in order) {
      for (var i = 0; i < _c.steps.length; i++) {
        if (_c.steps[i].groupId == g.id && !p.step(_c.steps[i].id).complete) return i;
      }
    }
    return null;
  }

  int? _lastStartedIndex() {
    final p = _progress!;
    int? last;
    for (var i = 0; i < _c.steps.length; i++) {
      if (!_c.groupOf(_c.steps[i]).suggest) continue;
      if (p.step(_c.steps[i].id).started) last = i;
    }
    return last;
  }

  Future<void> _newRound() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Text('course_new_round_confirm'.tr()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('cancel'.tr())),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('yes'.tr())),
        ],
      ),
    );
    if (ok != true) return;
    final fresh = await CourseProgressStore.newRound(_c.id, _progress!);
    if (mounted) setState(() => _progress = fresh);
  }

  IconData _toolIcon(String id) {
    switch (id) {
      case 'contact':
      case 'urge':
        return Icons.spa_outlined;
      case 'after_contact':
        return Icons.refresh_rounded;
      case 'evening_plan':
      case 'evening':
        return Icons.nights_stay_outlined;
      case 'meeting':
        return Icons.people_outline_rounded;
      case 'direct_result':
        return Icons.chat_bubble_outline_rounded;
      default:
        return Icons.self_improvement_rounded;
    }
  }

  String _label(CourseStep step) => step.number == null ? step.title : '${step.number}. ${step.title}';

  @override
  Widget build(BuildContext context) => CourseTextScale(
      child: _g
          ? CourseBackdrop(
              asset: widget.course.cover, blur: widget.course.softBackdrop, child: Builder(builder: _buildBody))
          : _buildBody(context));

  Widget _buildBody(BuildContext context) {
    final p = _progress;
    if (p == null || (!p.screened && _c.screening.isNotEmpty)) {
      return Scaffold(
        backgroundColor: _g ? Colors.transparent : AppColors.background,
        body: CourseSkeleton(dark: _g),
      );
    }
    final small = courseCaption().copyWith(color: courseMuted(_g), height: 1.45);
    final nextIdx = _nextIndex();
    final urge = urgeTool(_c);
    return Scaffold(
      backgroundColor: _g ? Colors.transparent : AppColors.background,
      // The program lives inside Рекомендации, but the course is a pushed
      // page: the app's bottom menu is shown here so there is always a way
      // to another section or the home screen.
      bottomNavigationBar: CustomBottomBar(),
      body: Stack(children: [
        Positioned.fill(child: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CoverHeader(
              coverAsset: _c.cover,
              plain: _c.softBackdrop,
              height: 214,
              leftScrim: true,
              onBack: () => Navigator.pop(context),
              actions: [
                RoundIconButton(
                    icon: Icons.info_outline_rounded, onTap: _openInfo, tooltip: 'course_important'.tr()),
                PopupMenuButton<String>(
                  tooltip: 'course_more'.tr(),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  icon: Container(
                    width: getSize(40),
                    height: getSize(40),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withOpacity(0.28)),
                    child: Icon(Icons.more_horiz_rounded, color: Colors.white, size: getSize(22)),
                  ),
                  onSelected: (v) async {
                    if (v == 'round') {
                      _newRound();
                    } else {
                      final ok = await Navigator.push<bool>(
                          context, MaterialPageRoute(builder: (_) => ScreeningScreen(course: _c)));
                      if (ok == true) _reload();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'round', child: Text('course_new_round'.tr())),
                    PopupMenuItem(value: 'screen', child: Text('course_rescreen'.tr())),
                  ],
                ),
              ],
              // Text stays in the left ~60%: the bubble on the right is never covered.
              child: FractionallySizedBox(
                widthFactor: 0.72,
                alignment: Alignment.centerLeft,
                // Just the (short) name, larger but still light (not bolder).
                // The full name is at the top of the "about" panel.
                child: WholeWords(child: Text(_c.cardTitle,
                    style: AppStyle.txtH1.copyWith(
                        color: Colors.white,
                        fontSize: getFontSize(30),
                        fontWeight: FontWeight.w300,
                        height: 1.14))),
              ),
            ),
            Padding(
              padding: getPadding(left: 20, right: 20, top: 2, bottom: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_c.introAudioDocId != null) ...[
                    CourseAudioPlayer(
                        docId: _c.introAudioDocId, listened: false, onListened: () {}, showMark: false),
                    SizedBox(height: getVerticalSize(14)),
                  ],
                  _todayCard(p),
                  SizedBox(height: getVerticalSize(14)),
                  _capsules(urge),
                  // The numbered path first, then the support blocks as pictures.
                  for (final g in [..._c.groups.where((g) => g.numbered), ..._c.groups.where((g) => !g.numbered)])
                    ..._groupSection(g, p, small, nextIdx),
                  SizedBox(height: getVerticalSize(28)),
                  _row(
                    icon: Icons.show_chart_rounded,
                    title: 'course_dynamics'.tr(),
                    subtitle: '',
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => CourseInsightsScreen(course: _c))),
                  ),
                  _row(
                    icon: Icons.bookmark_border_rounded,
                    title: 'course_my_library'.tr(),
                    subtitle: '',
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => CourseLibraryScreen(course: _c))),
                  ),
                  // The long "not a diagnosis / helplines / sources" text lives in the
                  // panel that slides down from the top; this is just the way to it.
                  _row(
                    icon: Icons.info_outline_rounded,
                    title: 'course_important'.tr(),
                    subtitle: '',
                    onTap: _openInfo,
                  ),
                  if (_c.freeNote.isNotEmpty && !_isOrion)
                    Padding(padding: getPadding(top: 12), child: Text(_c.freeNote, style: small)),
                  // Room for the floating "urge" button above the bottom menu.
                  SizedBox(height: getVerticalSize(70)),
                ],
              ),
            ),
          ],
        ),
      )),
        if (urge != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: getVerticalSize(14),
            child: Center(
              child: AnimatedOpacity(
                opacity: _urgeVisible ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: IgnorePointer(
                  ignoring: !_urgeVisible,
                  child: UrgePill(
                    label: urge.title,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => SituationToolScreen(course: _c, tool: urge))),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  // "Сейчас тяжело", "Инструменты" and (where the course has it) "На каждый
  // день": quiet capsules; what they hold opens in a floating sheet.
  Widget _capsules(CourseTool? urge) {
    final calm = _c.calmStepId == null ? -1 : _c.steps.indexWhere((x) => x.id == _c.calmStepId);
    final VoidCallback? hard = _c.helpBlock
        ? () => showCourseSheet(context, image: _c.cover, dark: _g, builder: (_) => _helpBlock(urge))
        : (calm >= 0 ? () => _openStep(calm) : null);
    final capsules = <Widget>[
      if (hard != null)
        CourseCapsule(icon: Icons.favorite_border_rounded, label: 'course_capsule_hard'.tr(), onTap: hard, dark: _g),
      if (_c.tools.isNotEmpty)
        CourseCapsule(icon: Icons.handyman_outlined, label: 'course_capsule_tools'.tr(), onTap: _openTools, dark: _g),
    ];
    return Column(
      children: [
        if (capsules.isNotEmpty)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < capsules.length; i++) ...[
                  if (i > 0) SizedBox(width: getHorizontalSize(10)),
                  Expanded(child: capsules[i]),
                ],
              ],
            ),
          ),
        if (_c.dailyThought) ...[
          SizedBox(height: getVerticalSize(10)),
          SizedBox(
            width: double.infinity,
            child: CourseCapsule(
              icon: Icons.edit_note_rounded,
              label: 'course_chip_daily'.tr(),
              dark: _g,
              onTap: () => showCourseSheet(context,
                  image: _c.cover, dark: _g, builder: (_) => const DailyThoughtCard()),
            ),
          ),
        ],
      ],
    );
  }

  void _openTools() {
    showCourseSheet(
      context,
      image: _c.cover,
      title: 'course_my_tools'.tr(),
      dark: _g,
      builder: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final t in _c.tools)
            _row(
              icon: _toolIcon(t.id),
              title: t.title,
              subtitle: t.subtitle,
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => SituationToolScreen(course: _c, tool: t))),
            ),
          if (_showShortcutHint && _c.tools.any((t) => t.id == 'contact'))
            Padding(
              padding: getPadding(top: 14),
              child: Text('course_shortcut_hint'.tr(),
                  style: courseCaption().copyWith(color: courseMuted(_g), height: 1.45)),
            ),
        ],
      ),
    );
  }

  Widget _row({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: getPadding(left: 16, top: 14, right: 12, bottom: 14),
        child: Row(
          children: [
            Container(
              width: getSize(34),
              height: getSize(34),
              decoration: BoxDecoration(shape: BoxShape.circle, color: _tint),
              child: Icon(icon, size: getSize(18), color: _accent),
            ),
            SizedBox(width: getHorizontalSize(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: AppStyle.txtSFProDisplayLight16
                          .copyWith(color: _ink, fontWeight: FontWeight.w600)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: courseCaption().copyWith(color: courseMuted(_g))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: courseMuted(_g)),
          ],
        ),
      ),
    );
  }


  // "Today": the one thing to do now. A large card of its own — the step's
  // artwork behind, its number, its name, one line on what it is, and a big
  // button — so it is clear at a glance that THIS is what to do today.
  Widget _todayCard(CourseProgress p) {
    final next = _nextIndex();
    final last = _lastStartedIndex();
    if (next == null) {
      return Container(
        width: double.infinity,
        padding: getPadding(left: 18, top: 18, right: 18, bottom: 16),
        decoration: BoxDecoration(color: _tint, borderRadius: BorderRadius.circular(24)),
        child: Text('course_all_done'.tr(),
            style: AppStyle.txtSFProDisplayLight16.copyWith(color: _ink, height: 1.5)),
      );
    }
    final step = _c.steps[next];
    final cover = stepCoverAsset(step);
    final total = _c.steps.where((s) => s.number != null).length;
    final locked = !step.free && !_isOrion;
    const white = Colors.white;
    final pill = StringBuffer('course_today'.tr().toUpperCase());
    if (step.number != null && total > 0) pill.write('  ·  ${step.number} / $total');
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: getVerticalSize(220)),
        decoration: BoxDecoration(
          color: const Color(0xFF16302C),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.14), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Stack(
          children: [
            if (cover != null) Positioned.fill(child: Image.asset(cover, fit: BoxFit.cover)),
            // Dark at the bottom where the text sits, the artwork stays visible above.
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withOpacity(0.10), Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.82)],
                    stops: const [0.0, 0.38, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: getPadding(left: 22, top: 20, right: 22, bottom: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: getPadding(left: 12, right: 14, top: 6, bottom: 6),
                    decoration: BoxDecoration(
                      color: white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(pill.toString(),
                        style: courseCaption()
                            .copyWith(color: white, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                  ),
                  SizedBox(height: getVerticalSize(48)),
                  WholeWords(child: Text(step.title,
                      style: AppStyle.txtH1.copyWith(
                          color: white, fontSize: getFontSize(26), fontWeight: FontWeight.w300, height: 1.15))),
                  SizedBox(height: getVerticalSize(20)),
                  if (!_hintSeen)
                    Padding(
                      padding: getPadding(bottom: 10),
                      child: Row(
                        children: [
                          Icon(Icons.arrow_downward_rounded, size: getSize(16), color: white.withOpacity(0.85)),
                          SizedBox(width: getHorizontalSize(6)),
                          Text('course_start_here'.tr(),
                              style: courseCaption().copyWith(color: white.withOpacity(0.9), fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  Semantics(
                    button: true,
                    label: 'course_open_step'.tr(),
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () => _openStep(next),
                      child: Container(
                        height: getVerticalSize(54),
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: white, borderRadius: BorderRadius.circular(30)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(locked ? Icons.lock_outline_rounded : Icons.play_arrow_rounded,
                                color: AppColors.primary, size: getSize(22)),
                            SizedBox(width: getHorizontalSize(8)),
                            Flexible(
                              child: Text('course_open_step'.tr(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppStyle.txtSFProDisplayLight16
                                      .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (last != null && last != next)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _openStep(last),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                        child: Text('course_repeat_prev'.tr(),
                            style: courseBody()
                                .copyWith(color: white.withOpacity(0.9), fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // A block's title; its longer description opens from the small "i".
  Widget _groupTitle(CourseGroup g, {String? right}) => Padding(
        padding: getPadding(bottom: 12),
        child: Row(
          children: [
            // The title takes all the room that is left, so words stay whole.
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: WholeWords(child: Text(g.title.isNotEmpty ? g.title : 'course_steps_title'.tr(),
                        style: AppStyle.txtH2.copyWith(
                            color: _ink, fontWeight: FontWeight.w600, fontSize: getFontSize(19), height: 1.2))),
                  ),
                  if (g.subtitle.isNotEmpty)
                    IconButton(
                      tooltip: 'course_read_more'.tr(),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => showCourseSheet(context,
                          image: _c.cover,
                          title: g.title,
                          dark: _g,
                          builder: (_) =>
                              Text(g.subtitle, style: courseBody().copyWith(color: courseSoft(_g), height: 1.6))),
                      icon: Icon(Icons.info_outline_rounded, size: getSize(18), color: courseMuted(_g)),
                    ),
                ],
              ),
            ),
            if (right != null) Text(right, style: courseCaption().copyWith(color: courseMuted(_g))),
          ],
        ),
      );

  List<Widget> _groupSection(CourseGroup g, CourseProgress p, TextStyle small, int? nextIdx) {
    final idx = [for (var i = 0; i < _c.steps.length; i++) if (_c.steps[i].groupId == g.id) i];
    if (idx.isEmpty) return const [];
    final out = <Widget>[SizedBox(height: getVerticalSize(30))];
    final done = idx.where((i) => p.step(_c.steps[i].id).complete).length;
    out.add(_groupTitle(g,
        right: g.numbered
            ? 'course_progress_of'.tr(namedArgs: {'done': '$done', 'total': '${idx.length}'})
            : null));
    if (g.numbered && _c.modules.isNotEmpty) {
      out.addAll(_moduleCards(idx, p, nextIdx));
    } else if (g.numbered) {
      // Three steps from where the person is; the rest on request.
      final all = _openGroups.contains('all_${g.id}');
      var from = nextIdx == null ? 0 : idx.indexOf(nextIdx);
      if (from < 0) from = 0;
      if (from > idx.length - 3) from = idx.length - 3;
      if (from < 0) from = 0;
      final shown = all || idx.length <= 3 ? idx : idx.sublist(from, from + 3);
      out.addAll([for (final i in shown) _stepTile(i, p, isNext: i == nextIdx)]);
      if (idx.length > 3) {
        out.add(Center(
          child: TextButton(
            onPressed: () => setState(
                () => all ? _openGroups.remove('all_${g.id}') : _openGroups.add('all_${g.id}')),
            child: Text(
                all ? 'hub_show_less'.tr() : 'course_all_steps'.tr(namedArgs: {'n': '${idx.length}'}),
                style: courseBody().copyWith(color: _accent, fontWeight: FontWeight.w600)),
          ),
        ));
      }
    } else {
      out.add(CourseTileGrid(
        perRow: idx.length == 3 ? 3 : 2,
        tiles: [
          for (final i in idx)
            CoursePictureTile(
              image: stepCoverAsset(_c.steps[i]),
              title: _c.steps[i].title,
              locked: !_c.steps[i].free && !_isOrion,
              done: p.step(_c.steps[i].id).complete,
              onTap: () => _openStep(i),
            ),
        ],
      ));
    }
    return out;
  }

  // The numbered weeks as modules: each module is one card with its own
  // progress; only the module the person is in is open, so the page is not a
  // wall of twelve big pictures.
  List<Widget> _moduleCards(List<int> idx, CourseProgress p, int? nextIdx) {
    if (!_modulesInit) {
      _modulesInit = true;
      final target = nextIdx != null ? _c.steps[nextIdx].id : null;
      for (final m in _c.modules) {
        if (target != null && m.stepIds.contains(target)) _openModules.add(m.id);
      }
      if (_openModules.isEmpty && _c.modules.isNotEmpty) _openModules.add(_c.modules.first.id);
    }
    final out = <Widget>[];
    for (final m in _c.modules) {
      final steps = [for (final i in idx) if (m.stepIds.contains(_c.steps[i].id)) i];
      if (steps.isEmpty) continue;
      final done = steps.where((i) => p.step(_c.steps[i].id).complete).length;
      final open = _openModules.contains(m.id);
      out.add(Padding(
        padding: getPadding(bottom: 12),
        child: Container(
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: done == steps.length ? _accent.withOpacity(0.5) : _line),
            boxShadow: [BoxShadow(color: _accent.withOpacity(0.05), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                button: true,
                expanded: open,
                label: m.title,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => setState(() => open ? _openModules.remove(m.id) : _openModules.add(m.id)),
                  child: Padding(
                    padding: getPadding(left: 18, top: 16, right: 12, bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: WholeWords(child: Text(m.title,
                                  style: AppStyle.txtH2.copyWith(
                                      color: _ink, fontWeight: FontWeight.w700, height: 1.2))),
                            ),
                            AnimatedRotation(
                              turns: open ? 0.5 : 0,
                              duration: const Duration(milliseconds: 220),
                              child: Icon(Icons.expand_more_rounded, color: courseMuted(_g), size: getSize(26)),
                            ),
                          ],
                        ),
                        if (m.subtitle.isNotEmpty && open)
                          Padding(
                            padding: getPadding(top: 3, right: 8),
                            child: Text(m.subtitle,
                                style: courseBody().copyWith(color: courseSoft(_g), height: 1.4)),
                          ),
                        SizedBox(height: getVerticalSize(12)),
                        Row(
                          children: [
                            for (var k = 0; k < steps.length; k++) ...[
                              if (k > 0) SizedBox(width: getHorizontalSize(6)),
                              Expanded(
                                child: Container(
                                  height: 5,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(3),
                                    color: p.step(_c.steps[steps[k]].id).complete
                                        ? _accent
                                        : (p.step(_c.steps[steps[k]].id).started
                                            ? _accent.withOpacity(0.4)
                                            : _line),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: getVerticalSize(6)),
                        Text('course_module_weeks'.tr(namedArgs: {'done': '$done', 'total': '${steps.length}'}),
                            style: courseCaption().copyWith(color: courseMuted(_g))),
                      ],
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: open
                    ? Padding(
                        padding: getPadding(left: 12, right: 12, bottom: 4),
                        child: Column(children: [for (final i in steps) _stepTile(i, p, isNext: i == nextIdx)]),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ));
    }
    return out;
  }

  // "If it is hard right now": one clear button and three quick doors, near the
  // top of the page, so a person in a bad moment does not have to search a list.
  Widget _helpBlock(CourseTool? tool) {
    final quick = [
      for (var i = 0; i < _c.steps.length; i++)
        if (_c.steps[i].alwaysAvailable && _c.steps[i].groupId == _c.groups.first.id) i
    ].take(3).toList();
    return Container(
      width: double.infinity,
      padding: getPadding(left: 18, top: 16, right: 18, bottom: 16),
      decoration: BoxDecoration(
        color: _tint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('course_help_title'.tr(),
              style: AppStyle.txtH2.copyWith(color: _ink, fontWeight: FontWeight.w700, height: 1.2)),
          SizedBox(height: getVerticalSize(4)),
          Text('course_help_body'.tr(),
              style: courseBody().copyWith(color: courseSoft(_g), height: 1.45)),
          if (tool != null) ...[
            SizedBox(height: getVerticalSize(14)),
            CapsuleButton(
              label: 'course_help_button'.tr(),
              icon: Icons.spa_outlined,
              onTap: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => SituationToolScreen(course: _c, tool: tool))),
            ),
          ],
          if (quick.isNotEmpty) ...[
            SizedBox(height: getVerticalSize(12)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final i in quick)
                  InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => _openStep(i),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: getPadding(left: 14, right: 14, top: 8, bottom: 8),
                      decoration: BoxDecoration(
                        color: _g ? Colors.white.withOpacity(0.12) : Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: WholeWords(child: Text(_c.steps[i].title,
                          style: courseBody()
                              .copyWith(color: _accent, fontWeight: FontWeight.w600))),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // A step as a cover card, like the program cards: the wide dark cover with
  // the picture on the right, white text on the left.
  Widget _stepTile(int i, CourseProgress p, {bool isNext = false}) {
    final step = _c.steps[i];
    final state = p.step(step.id);
    final locked = !step.free && !_isOrion;
    final cover = stepCoverAsset(step);
    // No duration any more: only where the person is with this step.
    final meta = state.complete
        ? 'course_state_done'.tr()
        : state.started
            ? 'course_state_started'.tr()
            : '';
    const white = Colors.white;
    return Padding(
      padding: getPadding(bottom: 14),
      child: Opacity(
        // Finished steps recede a little so the eye goes to what is next.
        opacity: state.complete ? 0.78 : 1.0,
        child: Semantics(
        button: true,
        label: _label(step),
        excludeSemantics: true,
        child: PressableScale(
          minScale: 0.98,
          onTap: () => _openStep(i),
          child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                // At least the designed height; grows when the title takes three
                // lines (long Spanish names) instead of overflowing.
                constraints: BoxConstraints(minHeight: getVerticalSize(104)),
                decoration: BoxDecoration(
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.10), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                // A fine light ring marks the step that is next.
                foregroundDecoration: isNext
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withOpacity(0.9), width: 1.6))
                    : null,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: cover != null
                          ? Image.asset(cover, fit: BoxFit.cover)
                          : Container(color: const Color(0xFF16302C)),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.black.withOpacity(0.6), Colors.black.withOpacity(0.0)],
                            stops: const [0.0, 0.62],
                          ),
                        ),
                      ),
                    ),
                    if (locked) Positioned.fill(child: Container(color: Colors.black.withOpacity(0.28))),
                    Padding(
                      padding: getPadding(left: 14, right: 12, top: 14, bottom: 14),
                      child: Row(
                        children: [
                          if (step.number != null)
                            Container(
                              width: getSize(28),
                              height: getSize(28),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: state.complete ? white : Colors.transparent,
                                border: Border.all(color: white.withOpacity(0.85), width: 1.2),
                              ),
                              child: state.complete
                                  ? Icon(Icons.check_rounded, size: getSize(16), color: _accent)
                                  : Text('${step.number}',
                                      style: courseCaption()
                                          .copyWith(color: white, fontWeight: FontWeight.w700)),
                            ),
                          if (step.number != null) SizedBox(width: getHorizontalSize(12)),
                          Expanded(
                            flex: 14,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Never cut a title short: the tile grows instead.
                                WholeWords(child: Text(step.title,
                                    style: AppStyle.txtSFProDisplayLight16
                                        .copyWith(color: white, fontWeight: FontWeight.w600, height: 1.2))),
                                if (meta.isNotEmpty) ...[
                                  SizedBox(height: getVerticalSize(4)),
                                  Text(meta,
                                      style: courseCaption()
                                          .copyWith(color: white.withOpacity(0.82), letterSpacing: 0.3)),
                                ],
                              ],
                            ),
                          ),
                          const Spacer(flex: 5),
                          Icon(locked ? Icons.lock_outline_rounded : Icons.chevron_right_rounded,
                              color: white.withOpacity(0.9), size: getSize(locked ? 20 : 26)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ),
        ),
      ),
    );
  }

  // The "about / not a diagnosis / helplines / sources" panel: slides down from
  // the top, over a light veil, and closes on a tap outside or on the cross.
  void _openInfo() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close'.tr(),
      barrierColor: Colors.black.withOpacity(0.32),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) => CourseTextScale(
        child: Align(
          alignment: Alignment.topCenter,
          child: Material(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.86),
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  padding: getPadding(left: 22, right: 22, top: 8, bottom: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: SectionLabel('course_about_title'.tr())),
                          IconButton(
                            tooltip: 'close'.tr(),
                            onPressed: () => Navigator.pop(ctx),
                            icon: Icon(Icons.close_rounded, color: courseMuted(false)),
                          ),
                        ],
                      ),
                      SizedBox(height: getVerticalSize(2)),
                      Text(_c.title, style: AppStyle.txtH2.copyWith(color: AppColors.textPrimary, height: 1.2)),
                      // Safety first: what this is not, and where to find help.
                      const MedicalDisclaimer(),
                      SizedBox(height: getVerticalSize(10)),
                      Divider(height: 1, color: AppColors.divider),
                      SizedBox(height: getVerticalSize(16)),
                      if (_c.about.isNotEmpty)
                        CourseAboutBody(course: _c)
                      else ...[
                        Text(_c.intro,
                            style: courseBody().copyWith(color: courseSoft(false), height: 1.5)),
                        if (_c.paceNote.isNotEmpty) ...[
                          SizedBox(height: getVerticalSize(12)),
                          Text(_c.paceNote,
                              style: courseCaption().copyWith(color: courseMuted(false), height: 1.5)),
                        ],
                        if (_c.scienceNote.isNotEmpty) ...[
                          SizedBox(height: getVerticalSize(18)),
                          Divider(height: 1, color: AppColors.divider),
                          SizedBox(height: getVerticalSize(16)),
                          SectionLabel('course_basis_title'.tr()),
                          SizedBox(height: getVerticalSize(8)),
                          Text(_c.scienceNote,
                              style: courseBody().copyWith(color: courseSoft(false), height: 1.5)),
                          if (_c.sourceIds.isNotEmpty) ...[
                            SizedBox(height: getVerticalSize(14)),
                            SectionLabel('course_basis_sources'.tr()),
                            SizedBox(height: getVerticalSize(4)),
                            CourseSourcesList(ids: _c.sourceIds),
                          ],
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (ctx, anim, _, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }
}
