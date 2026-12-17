import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/services/audio/app_audio_service.dart';
import 'package:riva_psy/core/services/audio/app_audio_track.dart';
import 'package:riva_psy/core/services/personalization/audio_catalog.dart';
import 'package:riva_psy/core/services/personalization/for_you_actions.dart';
import 'package:riva_psy/core/services/personalization/for_you_engine.dart';
import 'package:riva_psy/core/services/personalization/for_you_store.dart';
import 'package:riva_psy/core/services/personalization/practice_log.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/core/services/personalization/practice_signals.dart';
import 'package:riva_psy/core/services/personalization/proven_practice.dart';
import 'package:riva_psy/core/utils/audio_cover_map.dart';
import 'package:riva_psy/core/utils/crisis_links.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/helpline_link.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../presentation/initial_setup/onboarding/onboarding_concern.dart';
import '../presentation/recomendation/recomendation_screen/working_out/guided_journals/guided_journal_topic_screen.dart';
import '../presentation/recomendation/recomendation_screen/working_out/programs/data/course_repository.dart';
import '../presentation/recomendation/recomendation_screen/working_out/programs/pages/breathing_screen.dart';
import '../presentation/recomendation/recomendation_screen/working_out/programs/pages/course_screen.dart';
import '../presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import '../presentation/settings/sources_screen/sources_screen.dart';
import '../routes/app_routes.dart';

// «Для вас»: one quiet card on the main screen with a question or an
// observation, and a sheet with the answers and what is offered after them.

/// What the card and the sheet need from the app; replaced in tests and on the
/// review screen, so nothing is written or opened there.
class ForYouDelegate {
  const ForYouDelegate();

  Future<void> answer(ForYouCard card, String answer) => ForYouStore.answer(card, answer);

  bool get free => ProvenPractice.isFree;

  Future<String> courseTitle(String id) async => (await CourseRepository().load(id))?.title ?? '';

  /// The audio to offer from [group]: what helped, then what they come back
  /// to, then one not heard lately. Null when the catalog is not available.
  Future<CatalogAudio?> audio(String group, String excludeKey) async {
    final prefs = await SharedPreferences.getInstance();
    final lang = (prefs.getString('locale') ?? 'ru_RU').split('_').first;
    final catalog = await AudioCatalog.load(lang);
    final marks = await PracticeMarks.all();
    final log = await PracticeLog.all();
    return pickAudio(catalog, group, excludeKey, PracticeSignals.from(marks, log, DateTime.now()), log);
  }

  static CatalogAudio? pickAudio(List<CatalogAudio> catalog, String group, String excludeKey,
      PracticeSignals signals, List<PracticeEvent> log) {
    String key(CatalogAudio a) => PracticeKeys.fromAudioUrl(a.url)?.key ?? a.docId;
    final all = catalog.where((a) => a.group == group && !signals.rejected.contains(key(a))).toList();
    if (all.isEmpty) return null;
    final others = all.where((a) => key(a) != excludeKey).toList();
    final pool = others.isEmpty ? all : others;
    final heard = <String, DateTime>{};
    for (final p in log) {
      heard[p.key] = p.at;
    }
    int rank(CatalogAudio a) =>
        signals.helped.contains(key(a)) ? 0 : (signals.returns.contains(key(a)) ? 1 : (heard.containsKey(key(a)) ? 3 : 2));
    pool.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final m = a.durationMs.compareTo(b.durationMs);
      return m != 0 ? m : a.docId.compareTo(b.docId);
    });
    return pool.first;
  }

  /// Opens what was offered.
  Future<void> perform(BuildContext context, FyAction action, ForYouCard card, CatalogAudio? audio) async {
    switch (action.type) {
      case FyActionType.breath:
        PracticeSource.expect('breath', PracticeSource.card);
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const BreathingScreen()));
        break;
      case FyActionType.audio:
        if (audio == null) return;
        PracticeSource.expect(audio.url, PracticeSource.card);
        AppAudioService.instance
            .play(AppAudioTrack.forUrl(audio.url, title: audio.title, coverAsset: audioCoverAsset(audio.ruTitle)));
        break;
      case FyActionType.journal:
        await Navigator.push(
            context, MaterialPageRoute(builder: (_) => GuidedJournalTopicScreen(topicId: action.topic)));
        break;
      case FyActionType.diary:
        await Navigator.pushNamed(context, AppRoutes.whatHappened,
            arguments: DayEventModel().copyWith(howDoYouFeel: 5, showInCharts: true));
        break;
      case FyActionType.course:
        final course = await CourseRepository().load(card.courseId);
        if (course == null || !context.mounted) return;
        await Navigator.push(context, MaterialPageRoute(builder: (_) => CourseScreen(course: course)));
        break;
      case FyActionType.helpline:
        await openHelplines(context);
        break;
    }
  }
}

String _groupName(String group) => group.isEmpty ? '' : group.tr();

/// The card's question or note, in the person's language.
String forYouText(ForYouCard card, {String courseTitle = ''}) {
  final when = (card.daysAgo <= 1 ? 'fy_yesterday' : 'fy_before_yesterday').tr();
  final args = <String, String>{
    'when': when,
    'group': card.emotion?.localizedName ?? _groupName(card.group),
    'theme': card.group.isEmpty ? '' : 'fy_about_${card.group}'.tr(),
    'n': '${card.n}',
    'program': courseTitle,
    'part': card.part.isEmpty ? '' : 'fy_part_${card.part}'.tr(),
    'context': card.context?.localizedName ?? '',
    'body': card.bodyKey.isEmpty ? '' : card.bodyKey.tr(),
    'weekday': card.weekday == 0 ? '' : 'fy_wd_${card.weekday}'.tr(),
  };
  return 'fy_q_${card.type.name}'.tr(namedArgs: args);
}

/// The line under the answers: observations are never conclusions.
String? forYouNote(ForYouCard card) => card.isObservation ? 'fy_note_observation'.tr() : null;

class ForYouCardTile extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const ForYouCardTile({Key? key, required this.text, required this.onTap}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: getPadding(top: 10),
      child: Semantics(
        button: true,
        label: '${'fy_title'.tr()}. $text',
        excludeSemantics: true,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Container(
              width: double.infinity,
              padding: getPadding(left: 16, right: 10, top: 12, bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.primary.withOpacity(0.22)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('fy_title'.tr(),
                            style: AppStyle.txtSFProDisplayLight16.copyWith(
                                color: AppColors.primary, fontSize: getFontSize(12), fontWeight: FontWeight.w600)),
                        SizedBox(height: getVerticalSize(3)),
                        Text(text,
                            style: AppStyle.txtSFProDisplayLight16.copyWith(
                                color: AppColors.textPrimary, fontSize: getFontSize(14.5), height: 1.35)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ForYouSheet extends StatefulWidget {
  final ForYouCard card;
  final String text;
  final ForYouDelegate delegate;
  const ForYouSheet({Key? key, required this.card, required this.text, this.delegate = const ForYouDelegate()})
      : super(key: key);

  static Future<void> show(BuildContext context, ForYouCard card, String text,
          {ForYouDelegate delegate = const ForYouDelegate()}) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ForYouSheet(card: card, text: text, delegate: delegate),
      );

  @override
  State<ForYouSheet> createState() => _ForYouSheetState();
}

class _ForYouSheetState extends State<ForYouSheet> {
  String? _answer;
  String _want = '';
  List<FyAction> _actions = const [];
  final Map<FyAction, CatalogAudio> _audios = {};

  ForYouCard get card => widget.card;

  Future<void> _choose(String answer) async {
    await widget.delegate.answer(card, answer);
    if (!mounted) return;
    if (answer == FyAnswer.later || answer == FyAnswer.ok) {
      Navigator.pop(context);
      return;
    }
    if (answer == FyAnswer.help || answer == FyAnswer.open) {
      final navigator = Navigator.of(context);
      final type = answer == FyAnswer.help ? FyActionType.helpline : FyActionType.course;
      // The sheet closes first, the target opens over the main screen.
      final host = navigator.context;
      navigator.pop();
      await widget.delegate.perform(host, FyAction(type), card, null);
      return;
    }
    setState(() => _answer = answer);
    if (!FyAnswer.asksWant(card.type, answer)) await _offer();
  }

  Future<void> _offer() async {
    var actions = ForYouActions.after(card, _answer!, want: _want, free: widget.delegate.free);
    final audios = <FyAction, CatalogAudio>{};
    for (final a in actions.where((a) => a.type == FyActionType.audio)) {
      final found = await widget.delegate.audio(a.group, a.excludeKey);
      if (found != null) audios[a] = found;
    }
    // Without a catalog (first run offline) an audio cannot be offered.
    actions = actions.where((a) => a.type != FyActionType.audio || audios.containsKey(a)).toList();
    if (actions.isEmpty && (_want.isNotEmpty || _answer == FyAnswer.still)) {
      actions = const [FyAction(FyActionType.breath)];
    }
    if (!mounted) return;
    setState(() {
      _actions = actions;
      _audios
        ..clear()
        ..addAll(audios);
    });
  }

  TextStyle get _body =>
      AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.45);
  TextStyle get _muted => courseCaption().copyWith(color: AppColors.textSecondary, height: 1.45);

  Widget _capsule(String label, VoidCallback onTap, {bool on = false}) => Padding(
        padding: getPadding(bottom: 8),
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: on ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: getVerticalSize(46)),
                alignment: Alignment.center,
                padding: getPadding(left: 16, right: 16, top: 8, bottom: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primary.withOpacity(on ? 1 : 0.3)),
                ),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: _body.copyWith(color: on ? Colors.white : AppColors.textPrimary, fontSize: getFontSize(15))),
              ),
            ),
          ),
        ),
      );

  /// Title and "why this" of an offered action.
  List<String> _label(FyAction a) {
    switch (a.type) {
      case FyActionType.breath:
        return ['sos_breathe'.tr(), 'fy_because_breath'.tr()];
      case FyActionType.audio:
        final audio = _audios[a]!;
        return [
          audio.title,
          (a.group == 'meditation' ? 'fy_because_calm' : 'fy_because_audio')
              .tr(namedArgs: {'group': a.group == 'meditation' ? 'meditations'.tr() : a.group.tr()}),
        ];
      case FyActionType.journal:
        return ['fy_action_journal'.tr(), 'fy_because_journal'.tr()];
      case FyActionType.diary:
        return ['fy_action_diary'.tr(), 'fy_because_diary'.tr()];
      case FyActionType.course:
        return ['fy_a_open'.tr(), ''];
      default:
        return ['', ''];
    }
  }

  Widget _action(FyAction a) {
    if (a.type == FyActionType.helpline) {
      return Padding(padding: getPadding(bottom: 8), child: const HelplineLink(center: true));
    }
    final label = _label(a);
    final title = label[0];
    final why = label[1];
    return Padding(
      padding: getPadding(bottom: 8),
      child: Semantics(
        button: true,
        label: '$title. $why',
        excludeSemantics: true,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              final navigator = Navigator.of(context);
              final host = navigator.context;
              final audio = _audios[a];
              navigator.pop();
              await widget.delegate.perform(host, a, card, audio);
            },
            child: Container(
              width: double.infinity,
              padding: getPadding(left: 16, right: 12, top: 12, bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary.withOpacity(0.22)),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: _body.copyWith(fontWeight: FontWeight.w600, fontSize: getFontSize(15))),
                    if (why.isNotEmpty) ...[
                      SizedBox(height: getVerticalSize(3)),
                      Text(why, style: _muted),
                    ],
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.primary),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  String _reply() {
    final answer = _answer!;
    if (card.isObservation) {
      if (answer == FyAnswer.yes) return 'fy_r_yes'.tr();
      return (answer == FyAnswer.no ? 'fy_r_no' : 'fy_r_dunno').tr();
    }
    return 'fy_r_$answer'.tr();
  }

  @override
  Widget build(BuildContext context) {
    final note = forYouNote(card);
    final answered = _answer != null;
    final asksWant = answered && FyAnswer.asksWant(card.type, _answer!);
    final answers = FyAnswer.of(card.type);
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: getPadding(left: 20, right: 20, top: 18, bottom: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('fy_title'.tr(),
                  style: _muted.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
              SizedBox(height: getVerticalSize(8)),
              Text(widget.text, style: _body.copyWith(fontSize: getFontSize(17))),
              if (note != null) ...[
                SizedBox(height: getVerticalSize(8)),
                Text(note, style: _muted),
              ],
              SizedBox(height: getVerticalSize(16)),
              if (!answered) ...[
                for (final a in answers)
                  if (a != FyAnswer.later) _capsule('fy_a_$a'.tr(), () => _choose(a)),
              ] else ...[
                Text(_reply(), style: _body.copyWith(color: AppColors.textSecondary)),
                SizedBox(height: getVerticalSize(12)),
                if (asksWant) ...[
                  Text('fy_want_title'.tr(), style: _body.copyWith(fontWeight: FontWeight.w600)),
                  SizedBox(height: getVerticalSize(8)),
                  for (final w in FyWant.all)
                    _capsule('fy_want_$w'.tr(), () {
                      setState(() => _want = w);
                      _offer();
                    }, on: _want == w),
                  if (_want.isNotEmpty) SizedBox(height: getVerticalSize(6)),
                ],
                for (final a in _actions) _action(a),
                if (_actions.any((a) => a.type != FyActionType.helpline && a.type != FyActionType.course))
                  TextButton(
                    onPressed: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const SourcesScreen())),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: Text('fy_sources'.tr(),
                        style: _muted.copyWith(decoration: TextDecoration.underline)),
                  ),
              ],
              Center(
                child: TextButton(
                  onPressed: () => answered ? Navigator.pop(context) : _choose(FyAnswer.later),
                  child: Text((answered ? 'close' : 'fy_a_later').tr(), style: _muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mounted on the main screen: today's card, or nothing.
class ForYouCardHost extends StatefulWidget {
  const ForYouCardHost({Key? key}) : super(key: key);

  @override
  State<ForYouCardHost> createState() => _ForYouCardHostState();
}

class _ForYouCardHostState extends State<ForYouCardHost> {
  ForYouCard? _card;
  String _text = '';
  int _serial = 0;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    PracticeLog.changes.addListener(_load);
    OnboardingPrefs.changes.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    PracticeLog.changes.removeListener(_load);
    OnboardingPrefs.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (_open || !mounted) return;
    final my = ++_serial;
    try {
      final card = ForYouEngine.pick(await ForYouStore.gather());
      var text = '';
      if (card != null) {
        final title = card.courseId.isEmpty ? '' : await const ForYouDelegate().courseTitle(card.courseId);
        if (!mounted) return;
        text = forYouText(card, courseTitle: title);
        await ForYouStore.markShown(card);
      }
      if (!mounted || my != _serial) return;
      setState(() {
        _card = card;
        _text = text;
      });
    } catch (_) {
      // A card is a nicety, never a reason to break the main screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    if (card == null) return const SizedBox.shrink();
    return ForYouCardTile(
      text: _text,
      onTap: () async {
        _open = true;
        await ForYouSheet.show(context, card, _text);
        _open = false;
        await _load();
      },
    );
  }
}
