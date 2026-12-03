import 'package:riva_psy/widgets/fit_words_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/negative_emotion_tabs.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/go_to_new_tariff_widget.dart';

import '../controller.dart';
import '../widgets/tab_widget.dart';
import '../working_out/bloc/cubit.dart';
import '../working_out/bloc/state.dart';
import '../working_out/desires/desires_page.dart';
import '../working_out/guided_journals/guided_journals_page.dart';
import '../working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import '../working_out/happiness_in_focus/ui/happiness_in_focus_page.dart';
import '../working_out/programs/data/course_progress_store.dart';
import '../working_out/programs/data/course_repository.dart';
import '../working_out/programs/models/course.dart';
import '../working_out/programs/pages/course_screen.dart';
import '../working_out/programs/programs_page.dart';
import '../working_out/working_out_irrational/bloc/cubit.dart';
import '../working_out/working_out_irrational/working_out_irrational_tab.dart';
import 'daily_set_screen.dart';
import 'emotion_tile.dart';
import 'hub_section_screen.dart';
import 'parallax_backdrop.dart';
import 'sos_screen.dart';


TextStyle _ts(double size, {FontWeight? w, Color? color, double? height, double? spacing}) =>
    AppStyle.txtSFProDisplayRegular11.copyWith(
      fontSize: getFontSize(size),
      fontWeight: w,
      color: color ?? AppColors.textPrimary,
      height: height,
      letterSpacing: spacing,
    );

/// The "Практики" home: everything that helps, in one scrollable page and
/// grouped by what a person needs, instead of three levels of tabs. Each
/// block opens its area as a full screen (see [HubSectionScreen]); the
/// content of those areas is the existing, unchanged pages.
class PracticesHub extends StatefulWidget {
  final K70Controller controller;

  /// Route arguments from places that deep-link into the old tab layout
  /// (`first`/`second` for the emotion tabs, `initialTab`/`workingOutTab`
  /// for the written practices); mapped to the matching area on open.
  final Map? deepLink;

  const PracticesHub({Key? key, required this.controller, this.deepLink}) : super(key: key);

  @override
  State<PracticesHub> createState() => _PracticesHubState();
}

class _PracticesHubState extends State<PracticesHub> {
  List<Course>? _courses;
  final Map<String, int> _done = {};

  K70Controller get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _loadCourses();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleDeepLink());
  }

  Future<void> _loadCourses() async {
    final courses = await CourseRepository().loadAll();
    if (!mounted) return;
    setState(() => _courses = courses);
    _loadProgress(courses);
  }

  Future<void> _loadProgress(List<Course> courses) async {
    for (final c in courses) {
      final p = await CourseProgressStore.load(c.id);
      final done = c.steps.where((s) => s.number != null && p.step(s.id).complete).length;
      if (mounted) setState(() => _done[c.id] = done);
    }
  }

  // ---- navigation -------------------------------------------------------

  /// Opens [child] as a full screen. The cubits that the old tab layout
  /// provided are handed on, so the existing pages keep working unchanged.
  Future<void> _push(String title, Widget child, {bool workingOut = false}) {
    final wo = context.read<WorkingOutCubit>();
    final irr = context.read<WorkingOutIrrationalCubit>();
    final hif = context.read<HappinessInFocusCubit>();
    return Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: wo),
          BlocProvider.value(value: irr),
          BlocProvider.value(value: hif),
        ],
        child: HubSectionScreen(title: title, hidesMiniPlayer: workingOut, child: child),
      ),
    ));
  }

  Widget _gated(Widget page) => BlocBuilder<WorkingOutCubit, WorkingOutState>(
        builder: (context, _) {
          // Same rule as before: without a subscription the three paid
          // practices show only the teaser, their bodies are not built.
          if (!context.read<WorkingOutCubit>().showContent) {
            return SingleChildScrollView(child: GoToNewTariffWidget(goToFreeRecommendation: false));
          }
          return Padding(padding: const EdgeInsets.only(top: 6), child: page);
        },
      );

  void _openEmotion(int index) {
    final bodies = _c.negativeEmotionsModel?.tabBodies ?? const <Widget>[];
    if (index < 0 || index >= bodies.length) return;
    // The picture header inside carries the emotion's name.
    _push('', bodies[index]);
  }

  void _openDepression() => _push(
        '',
        TabWidget(
            tab: _c.depressionModel,
            controller: _c,
            height: 2515,
            heroAsset: 'assets/images/hub/emo_depression.jpg',
            heroTitle: 'depression'.tr()),
      );

  void _openIntroduction() => _push(
        '',
        TabWidget(
            isStandardCheck: false,
            enableScroll: false,
            tab: _c.introductionModel,
            controller: _c,
            height: 875,
            heroAsset: 'assets/images/hub/star_08.jpg',
            heroTitle: 'introduction'.tr()),
      );

  void _openMeditations() => _push(
        '',
        TabWidget(
            enableScroll: false,
            tab: _c.meditationModel,
            controller: _c,
            height: 523,
            heroAsset: 'assets/images/hub/star_12.jpg',
            heroTitle: 'meditations'.tr()),
      );

  void _openCrumbs() => _push('breadcrumbs_exercise'.tr(), const GuidedJournalsPage(), workingOut: true);
  void _openIrrational() => _push('work_out_irrational'.tr(), _gated(WorkingOutIrrationalTab()), workingOut: true);
  void _openHappiness() => _push('prestige_in_focus'.tr(), _gated(HappinessInFocusPage()), workingOut: true);
  void _openDesires() => _push('desires'.tr(), _gated(DesiresPage()), workingOut: true);
  void _openPrograms() => _push('', const ProgramsPage(), workingOut: true);

  void _openSos() => _push(
        'hub_sos'.tr(),
        SosScreen(onListen: () => _openEmotion(_c.panicTab)),
      );

  Future<void> _openCourse(Course c) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CourseScreen(course: c)));
    if (_courses != null) _loadProgress(_courses!);
  }

  void _handleDeepLink() {
    final data = widget.deepLink;
    if (data == null || !mounted) return;
    final initialTab = data['initialTab'] as int?;
    final workingOutTab = data['workingOutTab'] as int?;
    final first = data['first'] as int?;
    final second = data['second'] as int?;
    if (initialTab == 2 || workingOutTab != null) {
      switch (workingOutTab ?? 0) {
        case 1:
          _openHappiness();
          break;
        case 2:
          _openDesires();
          break;
        case 3:
          _openPrograms();
          break;
        default:
          _openIrrational();
      }
    } else if (initialTab == 1) {
      _openCrumbs();
    } else if (first != null) {
      switch (first) {
        case 0:
          _openIntroduction();
          break;
        case 1:
          _openMeditations();
          break;
        case 3:
          _openDepression();
          break;
        default:
          _openEmotion(second ?? 0);
      }
    }
  }

  // ---- blocks -----------------------------------------------------------

  Widget _block({required String title, String? action, VoidCallback? onAction, required Widget child, Color? color, double titleSize = 15}) {
    return Container(
      width: double.infinity,
      margin: getMargin(bottom: 14),
      padding: getPadding(left: 14, top: 12, right: 14, bottom: 14),
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: color == null ? AppColors.divider : Colors.white.withOpacity(0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: _ts(titleSize, w: FontWeight.w600))),
              if (action != null)
                InkWell(
                  onTap: onAction,
                  child: Padding(
                    padding: getPadding(left: 8, top: 4, bottom: 4),
                    child: Text(action, style: _ts(13, w: FontWeight.w500, color: AppColors.primary)),
                  ),
                ),
            ],
          ),
          SizedBox(height: getVerticalSize(10)),
          child,
        ],
      ),
    );
  }

  Widget _sos() => Semantics(
        button: true,
        label: 'hub_sos'.tr(),
        excludeSemantics: true,
        child: Material(
          color: AppColors.primaryLight,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: _openSos,
            child: Container(
              constraints: BoxConstraints(minHeight: getVerticalSize(52)),
              padding: getPadding(left: 18, right: 18, top: 8, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border_rounded, color: AppColors.primary, size: getSize(20)),
                  SizedBox(width: getHorizontalSize(10)),
                  Flexible(
                      child: Text('hub_sos'.tr(),
                          textAlign: TextAlign.center, style: _ts(15, w: FontWeight.w600, color: AppColors.primary))),
                ],
              ),
            ),
          ),
        ),
      );

  /// «Мой набор на сегодня»: three marks, then a short path built from the
  /// catalog. Opens its own screen; everything it remembers stays on the phone.
  Widget _mySet() => Padding(
        padding: getPadding(bottom: 14),
        child: Semantics(
          button: true,
          label: 'ds_title'.tr(),
          excludeSemantics: true,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DailySetScreen(onOpenDesires: _openDesires, onOpenHappiness: _openHappiness))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: getVerticalSize(132),
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset('assets/images/hub/star_10.jpg', fit: BoxFit.cover),
                      Container(color: const Color(0xFF0E2628).withOpacity(0.52)),
                      Padding(
                        padding: getPadding(left: 14, right: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ds_title'.tr(), style: _ts(15, w: FontWeight.w600, color: Colors.white)),
                                  SizedBox(height: getVerticalSize(2)),
                                  Text('ds_hub_sub'.tr(), style: _ts(12, color: const Color(0xFFDBE7E5))),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: Colors.white.withOpacity(0.9)),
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
      );

  /// The program the person has started but not finished, if any.
  Widget _continue() {
    final courses = _courses;
    if (courses == null) return const SizedBox.shrink();
    Course? current;
    int total = 0, done = 0;
    for (final c in courses) {
      final t = c.steps.where((s) => s.number != null).length;
      final d = _done[c.id] ?? 0;
      if (d > 0 && d < t) {
        current = c;
        total = t;
        done = d;
        break;
      }
    }
    if (current == null) return const SizedBox.shrink();
    final course = current;
    return _block(
      title: 'hub_continue'.tr(),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openCourse(course),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: course.cover != null
                  ? Image.asset(course.cover!, width: getSize(50), height: getSize(50), fit: BoxFit.cover)
                  : Container(width: getSize(50), height: getSize(50), color: AppColors.primaryLight),
            ),
            SizedBox(width: getHorizontalSize(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.cardTitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: _ts(14, w: FontWeight.w600)),
                  SizedBox(height: getVerticalSize(2)),
                  Text('hub_step_of'.tr(args: ['${done + 1}', '$total']),
                      style: _ts(12, color: AppColors.textSecondary)),
                  SizedBox(height: getVerticalSize(6)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: (done / total).clamp(0.0, 1.0),
                      minHeight: 3,
                      backgroundColor: AppColors.primaryLight,
                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: getHorizontalSize(10)),
            Container(
              width: getSize(36),
              height: getSize(36),
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: getSize(22)),
            ),
          ],
        ),
      ),
    );
  }

  // A section title standing on the page itself (no frame around the section).
  Widget _sectionTitle(String title, {String? action, VoidCallback? onAction}) => Padding(
        padding: getPadding(left: 2, bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(title, style: _ts(18, w: FontWeight.w600))),
            if (action != null)
              InkWell(
                onTap: onAction,
                child: Padding(
                  padding: getPadding(left: 8, top: 6),
                  child: Text(action, style: _ts(13, w: FontWeight.w600, color: AppColors.primary)),
                ),
              ),
          ],
        ),
      );

  Widget _programs() {
    final courses = _courses;
    if (courses == null || courses.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('hub_programs'.tr(), action: 'hub_all'.tr(), onAction: _openPrograms),
        // All courses in a row that scrolls sideways: the next card peeks in,
        // and a tap opens the course straight away.
        SizedBox(
          height: getVerticalSize(196),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: courses.length,
            separatorBuilder: (_, __) => SizedBox(width: getHorizontalSize(12)),
            itemBuilder: (_, i) => SizedBox(width: getHorizontalSize(272), child: _programCard(courses[i])),
          ),
        ),
      ],
    );
  }

  Widget _programCard(Course c) {
    return Semantics(
      button: true,
      label: c.cardTitle,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => _openCourse(c),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (c.cover != null)
                Image.asset(c.cover!, fit: BoxFit.cover)
              else
                Container(color: AppColors.primary),
              // Darker toward the bottom, where the text sits.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [const Color(0xFF0A181A).withOpacity(0.10), const Color(0xFF0A181A).withOpacity(0.78)],
                    stops: const [0.35, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: getPadding(left: 14, right: 14, bottom: 14),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(child: Text(c.cardTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _ts(19, w: FontWeight.w600, color: Colors.white, height: 1.15))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // The six shown first; the others open on "show all".
  static const _firstEmotions = ['wrath', 'panic', 'fear2', 'sorrow', 'resentment', 'loneliness'];
  bool _allEmotions = false;

  Widget _emotions() {
    final all = NegativeEmotionTabs.tabs;
    final first = [
      for (final tag in _firstEmotions) ...all.where((t) => t.tag == tag),
    ];
    // If the tags ever change, fall back to showing everything.
    final collapsible = first.length == _firstEmotions.length && all.length > first.length;
    final tabs = !collapsible
        ? all
        : (_allEmotions ? [...first, ...all.where((t) => !_firstEmotions.contains(t.tag))] : first);
    // "Депрессия" stays reachable here until it becomes a program.
    final tiles = <Widget>[
      for (final t in tabs)
        EmotionTile(label: t.title, color: emotionTileColor(t.tag), onTap: () => _openEmotion(t.tabIndex)),
      // Hidden (not removed) where the "Меланхолия" program exists, which is now
      // the place for it; English has no such program yet, so it stays there.
      if ((_allEmotions || !collapsible) && !const {'ru', 'es'}.contains('app_lang_code'.tr()))
        EmotionTile(label: 'depression'.tr(), color: emotionTileColor('depression'), onTap: _openDepression),
    ];
    final gap = getHorizontalSize(8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('hub_emotions'.tr()),
        // A colourful backdrop that drifts slower than the page, so the glass
        // tiles have something that changes behind them as the screen moves.
        Container(
          width: double.infinity,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              const Positioned.fill(child: ParallaxBackdrop(asset: 'assets/images/hub/glass_backdrop.jpg')),
              Positioned.fill(child: Container(color: const Color(0xFF031A22).withOpacity(0.12))),
              Padding(
                padding: getPadding(left: 14, top: 16, right: 14, bottom: collapsible ? 6 : 16),
                child: Column(
                  children: [
                    for (var i = 0; i < tiles.length; i += 2)
                      Padding(
                        padding: EdgeInsets.only(bottom: i + 2 < tiles.length ? gap : 0),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: tiles[i]),
                              // An odd last tile takes the whole row instead of leaving a gap.
                              if (i + 1 < tiles.length) ...[
                                SizedBox(width: gap),
                                Expanded(child: tiles[i + 1]),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (collapsible)
                      InkWell(
                        onTap: () => setState(() => _allEmotions = !_allEmotions),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Center(
                            child: Text((_allEmotions ? 'hub_show_less' : 'hub_show_all').tr(),
                                style: _ts(14, w: FontWeight.w600, color: Colors.white)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _audioTile(String image, String title, VoidCallback onTap) => Expanded(
        child: Semantics(
          button: true,
          label: title,
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: getVerticalSize(92),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(image, fit: BoxFit.cover),
                    Container(color: const Color(0xFF0A181A).withOpacity(0.4)),
                    Padding(
                      padding: getPadding(left: 10, right: 10, bottom: 9),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            WholeWords(child: Text(title, style: _ts(13, w: FontWeight.w600, color: Colors.white))),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _audio() => _block(
        title: 'hub_audio'.tr(),
        child: Row(
          children: [
            _audioTile('assets/images/hub/star_08.jpg', 'introduction'.tr(), _openIntroduction),
            SizedBox(width: getHorizontalSize(8)),
            _audioTile('assets/images/hub/star_12.jpg', 'meditations'.tr(), _openMeditations),
          ],
        ),
      );

  Widget _b612Row(String title, String sub, VoidCallback onTap, {bool last = false}) => InkWell(
        onTap: onTap,
        child: Container(
          padding: getPadding(top: 11, bottom: 11),
          decoration: BoxDecoration(
            border: last ? null : const Border(bottom: BorderSide(color: Color(0xFFEFEDF7))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: _ts(14, w: FontWeight.w600)),
                    Text(sub, style: _ts(12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: getSize(20), color: AppColors.violet),
            ],
          ),
        ),
      );

  /// The written practices. B-612 is the asteroid-home of the Little Prince:
  /// a warm place of one's own that these entries lead toward.
  Widget _b612() => Container(
        width: double.infinity,
        margin: getMargin(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // The planet picture is 16:10 and centred, so it fills the block
            // (cover); the name sits in the empty top-left sky.
            Container(
              height: getVerticalSize(210),
              width: double.infinity,
              color: const Color(0xFF011720),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/hub/b612_planet.jpg', fit: BoxFit.cover),
                  Padding(
                    padding: getPadding(left: 16, top: 14),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text('hub_b612'.tr(), style: _ts(24, w: FontWeight.w600, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: getPadding(left: 14, right: 14, top: 2, bottom: 2),
              child: Column(
                children: [
                  _b612Row('breadcrumbs_exercise'.tr(), 'hub_b612_crumbs_sub'.tr(), _openCrumbs),
                  _b612Row('work_out_irrational'.tr(), 'hub_b612_irr_sub'.tr(), _openIrrational),
                  _b612Row('desires'.tr(), 'hub_b612_desires_sub'.tr(), _openDesires),
                  _b612Row('prestige_in_focus'.tr(), 'hub_b612_happy_sub'.tr(), _openHappiness, last: true),
                ],
              ),
            ),
          ],
        ),
      );

  // The space between sections.
  Widget get _air => SizedBox(height: getVerticalSize(28));

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: getPadding(left: 18, right: 18, top: 26, bottom: 24),
      children: [
        Padding(
          padding: getPadding(left: 2),
          child: Text('hub_title'.tr(), style: AppStyle.txtH1.copyWith(color: AppColors.textPrimary)),
        ),
        SizedBox(height: getVerticalSize(18)),
        _sos(),
        SizedBox(height: getVerticalSize(16)),
        _mySet(),
        _air,
        _continue(),
        _programs(),
        _air,
        _emotions(),
        _air,
        _audio(),
        SizedBox(height: getVerticalSize(14)),
        _b612(),
      ],
    );
  }
}
