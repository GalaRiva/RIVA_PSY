import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/services/audio/app_audio_service.dart';
import 'package:riva_psy/core/services/audio/app_audio_track.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/care_steps.dart';
import 'package:riva_psy/core/services/personalization/daily_set.dart';
import 'package:riva_psy/core/services/personalization/diary_signal.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_log.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/core/services/personalization/practice_signals.dart';
import 'package:riva_psy/core/utils/audio_cover_map.dart';
import 'package:riva_psy/core/user_data/user.dart';
import 'package:riva_psy/presentation/main/path/path_final_screen/repository.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/care_step_card.dart';
import 'package:riva_psy/widgets/helpline_link.dart';
import 'package:riva_psy/widgets/soft_audio_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../settings/my_words_screen/my_words_screen.dart';
import '../working_out/guided_journals/guided_journal_topic_screen.dart';
import '../working_out/programs/data/course_flow.dart';
import '../working_out/programs/data/course_progress_store.dart';
import '../working_out/programs/data/course_repository.dart';
import '../working_out/programs/models/course.dart';
import '../working_out/programs/pages/breathing_screen.dart';
import '../working_out/programs/pages/course_step_screen.dart';
import '../working_out/programs/widgets/course_ui.dart';

/// «Мой набор на сегодня»: three quick marks (how hard, how much energy, how
/// many minutes), then a full screen that slides up with a short path of
/// breathing and audio built by plain rules from the catalog (see
/// [DailySetBuilder]). The answers stay on this phone.
class DailySetScreen extends StatefulWidget {
  /// Loaders can be replaced (tests); by default the catalog comes from
  /// Firestore and the diary from this phone.
  final Future<List<CatalogAudio>> Function(String lang)? catalogLoader;
  final Future<List<DayEventModel>> Function()? eventsLoader;

  /// The programs and how far the person has got in each (tests replace them).
  final Future<List<Course>> Function()? coursesLoader;
  final Future<CourseProgress> Function(String courseId)? progressLoader;

  /// Open «Желания» / «Счастье в фокусе»: given by the practices page, which
  /// owns what those screens need.
  final VoidCallback? onOpenDesires;
  final VoidCallback? onOpenHappiness;

  const DailySetScreen(
      {Key? key,
      this.catalogLoader,
      this.eventsLoader,
      this.coursesLoader,
      this.progressLoader,
      this.onOpenDesires,
      this.onOpenHappiness})
      : super(key: key);

  @override
  State<DailySetScreen> createState() => _DailySetScreenState();
}

class _DailySetScreenState extends State<DailySetScreen> {
  static const _useDiaryKey = 'pers_set_use_diary';
  static const _minuteOptions = [3, 7, 15, 25];
  // Emotion groups the person may name (the audio tabs of "Справиться с эмоцией").
  static const _emotionOptions = [
    'panic',
    'fear2',
    'wrath',
    'sorrow',
    'loneliness',
    'guilt',
    'resentment',
    'uncertainty',
    'lostness',
    'laziness',
    'disgust',
    'depression',
  ];

  int _hard = 2;
  int _energy = 2;
  int _minutes = 7;
  String? _emotion;
  List<MyWord> _words = [];
  MyWord? _word;
  bool _useDiary = true;
  bool _moreOpen = false;

  bool _loading = true;
  bool _catalogFailed = false;
  List<CatalogAudio> _catalog = [];
  List<PracticeMark> _marks = [];
  List<PracticeEvent> _log = [];
  Map<String, int> _recent = {};
  Map<String, double> _diary = {};
  int _variant = 0;

  /// The set from an earlier day, offered again.
  SavedSet? _saved;

  /// The programs and the person's progress in them: the next step of one of
  /// them may close a longer set. Empty when there is none or it cannot be read.
  List<Course> _courses = [];
  Map<String, CourseProgress> _progress = {};

  ProgramStepOffer? get _programOffer => programStepForSet(_courses, _progress);

  SetProgramStep? _resolveProgram(String courseId, String stepId) {
    final o = _programOffer;
    if (o == null || o.course.id != courseId || o.step.id != stepId) return null;
    return o.toSetStep();
  }

  /// Reads the programs in the background: the screen does not wait for them,
  /// and without them the set is exactly what it was.
  Future<void> _loadPrograms() async {
    var courses = <Course>[];
    final progress = <String, CourseProgress>{};
    try {
      courses = await (widget.coursesLoader ?? () => CourseRepository().loadAll())();
      for (final c in courses) {
        progress[c.id] = await (widget.progressLoader ?? CourseProgressStore.load)(c.id);
      }
    } catch (_) {
      courses = [];
      progress.clear();
    }
    if (!mounted) return;
    final saved = await DailySetStore.lastSet(_catalog, free: _free, programStep: (c, st) {
      // the same lookup as _resolveProgram, but on what has just been read
      final o = programStepForSet(courses, progress);
      return (o != null && o.course.id == c && o.step.id == st) ? o.toSetStep() : null;
    });
    if (!mounted) return;
    setState(() {
      _courses = courses;
      _progress = progress;
      _saved = saved;
    });
  }

  bool get _free {
    try {
      return !CurrentUser.tariffIsOrion();
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final last = await DailySetStore.last();
    final lang = (prefs.getString('locale') ?? context.locale.toString())
        .split('_')
        .first;
    final catalog = await (widget.catalogLoader ?? AudioCatalog.load)(lang);
    final marks = await PracticeMarks.all();
    final log = await PracticeLog.all();
    final recent = await DailySetStore.recent();
    final words = await MyWords.all();
    final saved = await DailySetStore.lastSet(catalog, free: _free);
    var events = <DayEventModel>[];
    try {
      events = await (widget.eventsLoader ?? () => K39Repo().getEvent())();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      if (last != null) {
        _hard = last.hard;
        _energy = last.energy;
        _minutes = _minuteOptions.contains(last.minutes) ? last.minutes : 7;
        _emotion = last.emotion;
      }
      _useDiary = prefs.getBool(_useDiaryKey) ?? true;
      _words = words;
      if (words.isNotEmpty) _moreOpen = true;
      _saved = saved;
      _catalog = catalog;
      _catalogFailed = catalog.isEmpty;
      _marks = marks;
      _log = log;
      _recent = recent;
      _diary = DiarySignal.recentGroups(events, DateTime.now());
      _loading = false;
    });
    _loadPrograms();
  }

  Future<void> _reloadWords() async {
    final w = await MyWords.all();
    if (!mounted) return;
    setState(() {
      _words = w;
      if (_word != null && !w.any((x) => x.id == _word!.id)) _word = null;
    });
  }

  Future<void> _addWord() async {
    final before = (await MyWords.all()).map((w) => w.id).toSet();
    if (!await showWordSheet(context)) return;
    await _reloadWords();
    final added = _words.where((w) => !before.contains(w.id)).toList();
    if (added.isNotEmpty && mounted) _pickWord(added.last);
  }

  void _pickWord(MyWord? w) {
    setState(() {
      _word = w;
      _emotion = w?.group;
    });
  }

  SetInput get _input => SetInput(
      hard: _hard, energy: _energy, minutes: _minutes, emotion: _emotion);

  /// [repeat]: the set from an earlier day, shown as it was (nothing is built).
  /// The small care step for today's set, or null (see [CareSteps.pick]).
  Future<String?> _careFor() async => CareSteps.pick(
      input: _input, marks: _marks, last: await CareStepStore.last(), now: DateTime.now());

  Future<void> _openResult({SavedSet? repeat}) async {
    if (_catalog.isEmpty) return;
    if (repeat != null) {
      setState(() {
        _hard = repeat.input.hard;
        _energy = repeat.input.energy;
        _minutes = _minuteOptions.contains(repeat.input.minutes) ? repeat.input.minutes : _minutes;
        _emotion = repeat.input.emotion;
      });
    }
    DailySetStore.saveLast(_input);
    // The marks given in the next hours remember which word this was for.
    PersonalizationContext.setWord(_word?.word);
    PersonalizationContext.setState(_hard, _energy);
    PracticeLog.add(PracticeEvent(
        key: 'set', kind: 'set', source: PracticeSource.set, completed: true, at: DateTime.now(), hard: _hard));
    final session = _SetSession(
      input: _input,
      catalog: _catalog,
      marks: _marks,
      signals: PracticeSignals.from(_marks, _log, DateTime.now(), word: _word?.word),
      recent: _recent,
      diary: _useDiary ? _diary : const {},
      free: _free,
      word: _word?.word,
      variant: _variant++,
      preset: repeat?.set,
      program: _programOffer?.toSetStep(),
      courses: _courses,
      careStep: repeat == null ? await _careFor() : null,
    );
    await Navigator.of(context).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => _SetResultScreen(
          session: session, onOpenDesires: widget.onOpenDesires, onOpenHappiness: widget.onOpenHappiness),
      transitionsBuilder: (_, anim, __, child) => SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ));
    session.dispose();
    // What was started is remembered, so refresh it for the next build.
    final recent = await DailySetStore.recent();
    final saved = await DailySetStore.lastSet(_catalog, free: _free, programStep: _resolveProgram);
    if (mounted) {
      setState(() {
        _recent = recent;
        _saved = saved;
      });
      // The step may have been done meanwhile: read the programs again.
      _loadPrograms();
    }
  }

  // ---- pieces -------------------------------------------------------------

  Widget _segment(String label, bool on, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: getHorizontalSize(3)),
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              constraints: BoxConstraints(minHeight: getVerticalSize(50)),
              padding: EdgeInsets.symmetric(
                  horizontal: getHorizontalSize(6),
                  vertical: getVerticalSize(6)),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                color: on ? AppColors.primary : Colors.white,
                border: Border.all(
                    color: on
                        ? AppColors.primary
                        : AppColors.primary.withOpacity(0.28)),
              ),
              child: Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                      color: on ? Colors.white : AppColors.textPrimary,
                      fontSize: getFontSize(14.5),
                      height: 1.15)),
            ),
          ),
        ),
      ),
    );
  }

  // A chip that is only as wide as its text (for the optional lists).
  Widget _chip(String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: getVerticalSize(42)),
        padding: EdgeInsets.symmetric(
            horizontal: getHorizontalSize(14), vertical: getVerticalSize(8)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21),
          color: on ? AppColors.primary : Colors.white,
          border: Border.all(
              color:
                  on ? AppColors.primary : AppColors.primary.withOpacity(0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label,
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                      color: on ? Colors.white : AppColors.textPrimary,
                      fontSize: getFontSize(14.5))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String titleKey, Widget child) {
    return Padding(
      padding: getPadding(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: getPadding(left: 3),
            child: Text(titleKey.tr(),
                style: AppStyle.txtSFProDisplayLight16.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: getFontSize(15.5))),
          ),
          SizedBox(height: getVerticalSize(8)),
          child,
        ],
      ),
    );
  }

  String _groupName(String g) => wordGroupName(g);

  @override
  Widget build(BuildContext context) {
    final body = AppStyle.txtSFProDisplayLight16
        .copyWith(color: AppColors.textPrimary, height: 1.45);
    final muted =
        courseCaption().copyWith(color: AppColors.textSecondary, height: 1.45);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary),
      ),
      // The build button stays in view while the answers above are changed.
      bottomNavigationBar: _loading
          ? null
          : SafeArea(
              child: Padding(
                padding: getPadding(left: 20, right: 20, top: 8, bottom: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_saved != null && !_catalogFailed) ...[
                      CapsuleButton(
                        label: (_saved!.daysAgo(DateTime.now()) == 1 ? 'ds_repeat_yesterday' : 'ds_repeat_last').tr(),
                        outlined: true,
                        onTap: () => _openResult(repeat: _saved),
                      ),
                      SizedBox(height: getVerticalSize(8)),
                    ],
                    CapsuleButton(
                      label: 'ds_build'.tr(),
                      onTap: _catalogFailed ? null : _openResult,
                    ),
                  ],
                ),
              ),
            ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: getPadding(left: 17, right: 17, top: 0, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: getPadding(left: 3, right: 3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ds_title'.tr(),
                              style: AppStyle.txtH1.copyWith(
                                  color: AppColors.textPrimary, height: 1.15)),
                          SizedBox(height: getVerticalSize(8)),
                          Text('ds_sub'.tr(), style: body),
                          SizedBox(height: getVerticalSize(8)),
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.lock_outline_rounded,
                                    size: getSize(16),
                                    color: AppColors.primary),
                                SizedBox(width: getHorizontalSize(8)),
                                Expanded(
                                    child:
                                        Text('ds_privacy'.tr(), style: muted)),
                              ]),
                        ],
                      ),
                    ),
                    _row(
                        'ds_q_hard',
                        Row(children: [
                          for (var i = 1; i <= 3; i++)
                            _segment('ds_hard_$i'.tr(), _hard == i,
                                () => setState(() => _hard = i)),
                        ])),
                    _row(
                        'ds_q_energy',
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              for (var i = 1; i <= 3; i++)
                                _segment('ds_energy_$i'.tr(), _energy == i,
                                    () => setState(() => _energy = i)),
                            ]),
                            // "A lot of energy" can also mean "cannot stop":
                            // then only calm things are offered.
                            SizedBox(height: getVerticalSize(8)),
                            Row(children: [
                              _segment('ds_energy_4'.tr(), _energy == 4,
                                  () => setState(() => _energy = 4)),
                            ]),
                          ],
                        )),
                    _row(
                        'ds_q_minutes',
                        Row(children: [
                          for (final m in _minuteOptions)
                            _segment(
                                'ds_min'.tr(namedArgs: {'n': '$m'}),
                                _minutes == m,
                                () => setState(() => _minutes = m)),
                        ])),
                    SizedBox(height: getVerticalSize(10)),
                    InkWell(
                      onTap: () => setState(() => _moreOpen = !_moreOpen),
                      child: Padding(
                        padding: getPadding(left: 3, top: 8, bottom: 8),
                        child: Row(children: [
                          Text('ds_more'.tr(),
                              style: body.copyWith(
                                  color: AppColors.primary,
                                  fontSize: getFontSize(15))),
                          Icon(
                              _moreOpen
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: AppColors.primary),
                        ]),
                      ),
                    ),
                    if (_moreOpen) ...[
                      _row(
                          'mw_title',
                          Padding(
                            padding: getPadding(left: 3, right: 3),
                            child: Wrap(
                                spacing: getHorizontalSize(8),
                                runSpacing: getVerticalSize(8),
                                children: [
                                  for (final w in _words)
                                    _chip(
                                        '«${w.word}»',
                                        _word?.id == w.id,
                                        () => _pickWord(
                                            _word?.id == w.id ? null : w)),
                                  _chip('+ ${'mw_add'.tr()}', false, _addWord),
                                ]),
                          )),
                      _row(
                          'ds_q_emotion',
                          Padding(
                            padding: getPadding(left: 3, right: 3),
                            child: Wrap(
                                spacing: getHorizontalSize(8),
                                runSpacing: getVerticalSize(8),
                                children: [
                                  _chip(
                                      'ds_emotion_none'.tr(),
                                      _emotion == null && _word == null,
                                      () => setState(() {
                                            _emotion = null;
                                            _word = null;
                                          })),
                                  for (final g in _emotionOptions)
                                    _chip(
                                        _groupName(g),
                                        _emotion == g,
                                        () => setState(() {
                                              _emotion = g;
                                              if (_word?.group != g)
                                                _word = null;
                                            })),
                                ]),
                          )),
                      Padding(
                        padding: getPadding(left: 3, right: 3),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('ds_use_diary'.tr(),
                              style: body.copyWith(fontSize: getFontSize(15))),
                          value: _useDiary,
                          activeColor: AppColors.primary,
                          onChanged: (v) async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.setBool(_useDiaryKey, v);
                            setState(() => _useDiary = v);
                          },
                        ),
                      ),
                    ],
                    if (_catalogFailed)
                      Padding(
                        padding: getPadding(left: 3, top: 12),
                        child: Text('ds_no_catalog'.tr(),
                            style:
                                body.copyWith(color: AppColors.textSecondary)),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The set being worked through: shared by the result screen and its cards.
// ---------------------------------------------------------------------------

class _SetSession extends ChangeNotifier {
  final SetInput input;
  final List<CatalogAudio> catalog;
  final List<PracticeMark> marks;
  final PracticeSignals signals;
  final Map<String, int> recent;
  final Map<String, double> diary;
  final bool free;
  final String? word;
  final List<Course> courses;

  /// The small care step picked for today (or null); kept when the set is built again.
  final String? careStep;
  int _variant;

  late DailySet set;
  final Set<String> done = {};
  final Set<String> _startedLogged = {};
  StreamSubscription<String>? _doneSub;
  bool _disposed = false;

  _SetSession({
    required this.input,
    required this.catalog,
    required this.marks,
    required this.signals,
    required this.recent,
    required this.diary,
    required this.free,
    required this.word,
    required int variant,
    DailySet? preset,
    SetProgramStep? program,
    this.courses = const [],
    this.careStep,
  }) : _variant = variant {
    set = preset ?? DailySetBuilder.build(
      input: input,
      catalog: catalog,
      marks: marks,
      recent: recent,
      diary: diary,
      now: DateTime.now(),
      free: free,
      variant: _variant,
      writing: true,
      program: program,
      careStep: careStep,
      signals: signals,
    );
    DailySetStore.saveLastSet(set, input);
    final shown = set.items.where((i) => i.type == SetItem.care);
    if (shown.isNotEmpty && preset == null) CareStepStore.remember(shown.first.careId!, DateTime.now());
    AppAudioService.instance.state.addListener(_onAudio);
    _doneSub = AppAudioService.instance.onCompleted.listen(_onCompleted);
  }

  /// Index of the first step not done yet, or null when all are done.
  int? get activeIndex {
    for (var i = 0; i < set.items.length; i++) {
      // The writing practice is optional: it has its own button and does not
      // hold the set open.
      final t = set.items[i].type;
      if (t == SetItem.write || t == SetItem.program || t == SetItem.care) continue;
      if (!done.contains(set.items[i].key)) return i;
    }
    return null;
  }

  AppAudioTrack trackOf(CatalogAudio a) => AppAudioTrack.forUrl(a.url,
      title: a.title, coverAsset: audioCoverAsset(a.ruTitle));

  void markDone(String key) {
    if (_disposed) return;
    done.add(key);
    notifyListeners();
  }

  // The first time an item of the set plays it is remembered as seen, so
  // tomorrow's set does not repeat it.
  void _onAudio() {
    final st = AppAudioService.instance.state.value;
    final t = st.track;
    if (t == null || !st.playing) return;
    for (final i in set.items) {
      final a = i.audioItem;
      if (a != null && a.url == t.url && _startedLogged.add(a.docId))
        DailySetStore.markStarted(a.docId);
    }
  }

  void _onCompleted(String id) {
    for (final i in set.items) {
      final a = i.audioItem;
      if (a != null && a.url == id) markDone(a.docId);
    }
  }

  /// "Something else" for one audio: the best other candidate that fits the slot.
  void swap(int index) {
    final shown = set.items
        .where((i) => i.audioItem != null)
        .map((i) => i.audioItem!.docId)
        .toSet();
    final repl = DailySetBuilder.replacement(
      input: input,
      catalog: catalog,
      marks: marks,
      recent: recent,
      diary: diary,
      now: DateTime.now(),
      maxMinutes: set.items[index].minutes,
      exclude: shown,
      free: free,
      variant: ++_variant,
      signals: signals,
    );
    if (repl == null) return;
    final items = List<SetItem>.from(set.items);
    done.remove(items[index].key);
    items[index] = repl;
    set = DailySet(items, freeOnly: set.freeOnly);
    DailySetStore.saveLastSet(set, input);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    AppAudioService.instance.state.removeListener(_onAudio);
    _doneSub?.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// The full-screen result: what was asked, how long it takes, the steps as a
// path with one clear "next" and a single button that starts it.
// ---------------------------------------------------------------------------

class _SetResultScreen extends StatefulWidget {
  final _SetSession session;
  final VoidCallback? onOpenDesires;
  final VoidCallback? onOpenHappiness;
  const _SetResultScreen({required this.session, this.onOpenDesires, this.onOpenHappiness});

  @override
  State<_SetResultScreen> createState() => _SetResultScreenState();
}

class _SetResultScreenState extends State<_SetResultScreen> {
  _SetSession get s => widget.session;

  @override
  void initState() {
    super.initState();
    s.addListener(_changed);
  }

  @override
  void dispose() {
    s.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  String _groupName(String g) => wordGroupName(g);

  Future<void> _startBreath() async {
    PracticeSource.expect('breath', PracticeSource.set);
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const BreathingScreen()));
    if (mounted) s.markDone('breath');
  }

  Future<void> _startWrite(SetItem item) async {
    if (item.writeKind == 'journal') {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => GuidedJournalTopicScreen(topicId: item.topic!)));
    } else {
      final open = item.writeKind == 'desires' ? widget.onOpenDesires : widget.onOpenHappiness;
      open?.call();
    }
    if (mounted) s.markDone(item.key);
  }

  Future<void> _startProgram(SetItem item) async {
    final ref = item.programStep!;
    Course? course;
    for (final c in s.courses) {
      if (c.id == ref.courseId) course = c;
    }
    if (course == null) return;
    final index = course.steps.indexWhere((st) => st.id == ref.stepId);
    if (index < 0) return;
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => CourseStepScreen(course: course!, step: course.steps[index], index: index)));
    if (mounted) s.markDone(item.key);
  }

  Widget _programCard(SetItem item) {
    final ref = item.programStep!;
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => _startProgram(item),
      child: Container(
        padding: getPadding(left: 14, top: 14, right: 12, bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(children: [
          Container(
            width: getSize(56),
            height: getSize(56),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
            child: Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: getSize(28)),
          ),
          SizedBox(width: getHorizontalSize(12)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ds_program_kicker'.tr(),
                  style: courseCaption().copyWith(color: AppColors.textSecondary, height: 1.35)),
              SizedBox(height: getVerticalSize(2)),
              Text(ref.title,
                  style: AppStyle.txtSFProDisplayLight16
                      .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600, height: 1.25)),
              SizedBox(height: getVerticalSize(2)),
              Text('${ref.courseTitle} · ${'ds_min'.tr(namedArgs: {'n': '${ref.minutes}'})}',
                  style: courseCaption().copyWith(color: AppColors.textSecondary, height: 1.35)),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, color: AppColors.primary),
        ]),
      ),
    );
  }

  String _writeTitle(SetItem item) {
    if (item.writeKind == 'journal') return 'ds_topic_${item.topic}'.tr();
    return (item.writeKind == 'desires' ? 'desires' : 'prestige_in_focus').tr();
  }

  Widget _writeCard(SetItem item) => InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _startWrite(item),
        child: Container(
          padding: getPadding(left: 14, top: 14, right: 12, bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(children: [
            Container(
              width: getSize(56),
              height: getSize(56),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
              child: Icon(Icons.edit_note_rounded, color: AppColors.primary, size: getSize(30)),
            ),
            SizedBox(width: getHorizontalSize(12)),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_writeTitle(item),
                    style: AppStyle.txtSFProDisplayLight16
                        .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600, height: 1.25)),
                SizedBox(height: getVerticalSize(2)),
                Text((item.writeKind == 'journal' ? 'ds_write_journal' : 'ds_write_gain').tr(),
                    style: courseCaption().copyWith(color: AppColors.textSecondary, height: 1.35)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ]),
        ),
      );

  void _startItem(SetItem item) {
    if (item.type == SetItem.breath) {
      _startBreath();
    } else {
      PracticeSource.expect(item.audioItem!.url, PracticeSource.set);
      AppAudioService.instance.play(s.trackOf(item.audioItem!));
    }
  }

  // ---- pieces -------------------------------------------------------------

  Widget _pill(String text) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: getHorizontalSize(12), vertical: getVerticalSize(6)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withOpacity(0.22)),
        ),
        child: Text(text,
            style: courseCaption().copyWith(
                color: AppColors.textPrimary,
                fontSize: getFontSize(13),
                height: 1.2)),
      );

  Widget _dot(int index, bool done, bool active) {
    final size = getSize(30);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? AppColors.primary
            : (active ? AppColors.primary.withOpacity(0.14) : Colors.white),
        border: Border.all(
            color: done || active
                ? AppColors.primary
                : AppColors.primary.withOpacity(0.3),
            width: active ? 2 : 1.2),
      ),
      child: done
          ? Icon(Icons.check_rounded, size: getSize(17), color: Colors.white)
          : Text('${index + 1}',
              style: courseCaption().copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: getFontSize(13),
                  height: 1)),
    );
  }

  // Under a card: only what the card itself does not say (the emotion group)
  // and why it is here.
  Widget _meta(SetItem item) {
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.4);
    final reason = item.reason.isEmpty ? null : 'ds_reason_${item.reason}'.tr();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (item.type == SetItem.audio) Text(_groupName(item.audioItem!.group), style: muted),
        if (reason != null)
          Padding(
            padding: getPadding(top: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: getPadding(top: 2),
                child: Icon(Icons.auto_awesome_rounded, size: getSize(13), color: AppColors.primary),
              ),
              SizedBox(width: getHorizontalSize(5)),
              Expanded(child: Text(reason, style: muted.copyWith(color: AppColors.primary))),
            ]),
          ),
      ],
    );
  }

  Widget _card(int index, SetItem item, bool active) {
    final isDone = s.done.contains(item.key);
    Widget body;
    if (item.type == SetItem.write) {
      body = _writeCard(item);
    } else if (item.type == SetItem.program) {
      body = _programCard(item);
    } else if (item.type == SetItem.care) {
      body = isDone
          ? const SizedBox.shrink()
          : CareStepCard(id: item.careId!, onFinished: () => s.markDone(item.key));
    } else if (item.type == SetItem.breath) {
      body = Container(
        padding: getPadding(left: 14, top: 14, right: 8, bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: active
                  ? AppColors.primary.withOpacity(0.5)
                  : AppColors.divider,
              width: active ? 1.6 : 1),
        ),
        child: Row(children: [
          Container(
            width: getSize(56),
            height: getSize(56),
            decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16)),
            child: Icon(Icons.air_rounded,
                color: AppColors.primary, size: getSize(28)),
          ),
          SizedBox(width: getHorizontalSize(12)),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ds_breath_title'.tr(),
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.25)),
              SizedBox(height: getVerticalSize(2)),
              Text('ds_breath_sub'.tr(),
                  style: courseCaption()
                      .copyWith(color: AppColors.textSecondary, height: 1.35)),
            ]),
          ),
          IconButton(
            tooltip: 'ds_start'.tr(),
            onPressed: _startBreath,
            icon: Container(
              width: getSize(44),
              height: getSize(44),
              decoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
              child: Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: getSize(26)),
            ),
          ),
        ]),
      );
    } else {
      final a = item.audioItem!;
      body = Container(
        decoration: active
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: AppColors.primary.withOpacity(0.5), width: 1.6))
            : null,
        child: SoftAudioCard(
          key: ValueKey(a.docId),
          text: a.title,
          maxDuration: Duration(milliseconds: a.durationMs),
          track: s.trackOf(a),
          bottomGap: 0,
        ),
      );
    }
    return Opacity(
      opacity: isDone ? 0.62 : 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            if (active)
              Container(
                margin: getMargin(right: 8),
                padding: EdgeInsets.symmetric(
                    horizontal: getHorizontalSize(8),
                    vertical: getVerticalSize(2)),
                decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10)),
                child: Text('ds_now'.tr().toUpperCase(),
                    style: courseCaption().copyWith(
                        color: Colors.white,
                        fontSize: getFontSize(10.5),
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w700)),
              ),
            const Spacer(),
            if (item.type == SetItem.audio && !isDone)
              InkWell(
                onTap: () => s.swap(index),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: getPadding(left: 8, top: 4, bottom: 4, right: 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.refresh_rounded,
                        size: getSize(16), color: AppColors.primary),
                    SizedBox(width: getHorizontalSize(4)),
                    Text('ds_other'.tr(),
                        style:
                            courseCaption().copyWith(color: AppColors.primary)),
                  ]),
                ),
              ),
          ]),
          if (active || item.type == SetItem.audio)
            SizedBox(height: getVerticalSize(4)),
          body,
          SizedBox(height: getVerticalSize(2)),
          Padding(padding: getPadding(left: 4), child: _meta(item)),
        ],
      ),
    );
  }

  Widget _timeline() {
    final items = s.set.items;
    final active = s.activeIndex;
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: getSize(34),
                  child: Column(children: [
                    _dot(i, s.done.contains(items[i].key), active == i),
                    if (i < items.length - 1)
                      Expanded(
                        child: Container(
                            width: 2,
                            margin: EdgeInsets.symmetric(
                                vertical: getVerticalSize(4)),
                            color: AppColors.primary.withOpacity(0.18)),
                      ),
                  ]),
                ),
                SizedBox(width: getHorizontalSize(10)),
                Expanded(
                    child: Padding(
                        padding: getPadding(bottom: 18),
                        child: _card(i, items[i], active == i))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _finished() => Container(
        width: double.infinity,
        margin: getMargin(bottom: 18),
        padding: getPadding(left: 16, top: 16, right: 16, bottom: 16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.spa_outlined, color: AppColors.primary, size: getSize(24)),
          SizedBox(width: getHorizontalSize(12)),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ds_finished_title'.tr(),
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600)),
              SizedBox(height: getVerticalSize(4)),
              Text('ds_finished_body'.tr(),
                  style: AppStyle.txtSFProDisplayLight16.copyWith(
                      color: AppColors.textPrimary.withOpacity(0.8),
                      height: 1.45,
                      fontSize: getFontSize(14.5))),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final input = s.input;
    final set = s.set;
    final active = s.activeIndex;
    final muted =
        courseCaption().copyWith(color: AppColors.textSecondary, height: 1.5);
    final body = AppStyle.txtSFProDisplayLight16
        .copyWith(color: AppColors.textPrimary, height: 1.45);

    final String ctaLabel;
    final VoidCallback ctaTap;
    if (active == null) {
      ctaLabel = 'done'.tr();
      ctaTap = () => Navigator.pop(context);
    } else {
      final first = s.done.isEmpty;
      ctaLabel = (first ? 'ds_start_step' : 'ds_next_step')
          .tr(namedArgs: {'n': '${active + 1}'});
      ctaTap = () => _startItem(set.items[active]);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: getPadding(left: 20, right: 20, top: 8, bottom: 10),
          child: CapsuleButton(label: ctaLabel, onTap: ctaTap),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: getPadding(left: 20, right: 20, top: 6),
              child: Column(children: [
                Row(children: [
                  IconButton(
                    tooltip: 'close'.tr(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      width: getSize(40),
                      height: getSize(40),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.divider)),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textPrimary),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('ds_edit'.tr(),
                        style: AppStyle.txtSFProDisplayLight16.copyWith(
                            color: AppColors.primary,
                            fontSize: getFontSize(15))),
                  ),
                ]),
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: getPadding(left: 20, right: 20, top: 6, bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: getVerticalSize(10)),
                    Text('ds_total'.tr(namedArgs: {'n': '${set.totalMinutes}'}),
                        style: AppStyle.txtH1.copyWith(
                            color: AppColors.textPrimary, height: 1.1)),
                    if (s.word != null) ...[
                      SizedBox(height: getVerticalSize(4)),
                      Text('mw_for_word'.tr(namedArgs: {'word': s.word!}),
                          style: body.copyWith(color: AppColors.textSecondary)),
                    ],
                    SizedBox(height: getVerticalSize(12)),
                    Wrap(
                        spacing: getHorizontalSize(8),
                        runSpacing: getVerticalSize(8),
                        children: [
                          _pill('ds_hard_${input.hard}'.tr()),
                          _pill('ds_energy_${input.energy}'.tr()),
                          _pill('ds_min'
                              .tr(namedArgs: {'n': '${input.minutes}'})),
                          if (input.emotion != null)
                            _pill(_groupName(input.emotion!)),
                        ]),
                    SizedBox(height: getVerticalSize(18)),
                    if (input.hard == 3) ...[
                      Container(
                        width: double.infinity,
                        padding: getPadding(
                            left: 16, top: 14, right: 16, bottom: 10),
                        decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20)),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.favorite_border_rounded,
                                        color: AppColors.primary,
                                        size: getSize(20)),
                                    SizedBox(width: getHorizontalSize(10)),
                                    Expanded(
                                        child: Text('ds_hard_note'.tr(),
                                            style: body.copyWith(
                                                fontSize: getFontSize(15)))),
                                  ]),
                              const HelplineLink(),
                            ]),
                      ),
                      SizedBox(height: getVerticalSize(18)),
                    ],
                    if (active == null) _finished(),
                    _timeline(),
                    if (set.freeOnly)
                      Padding(
                          padding: getPadding(bottom: 10),
                          child: Text('ds_free_note'.tr(), style: muted)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
