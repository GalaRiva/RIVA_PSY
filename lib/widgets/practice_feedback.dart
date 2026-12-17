import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/services/audio/app_audio_service.dart';
import 'package:riva_psy/core/services/audio/post_audio_checkin_gate.dart';
import 'package:riva_psy/core/services/personalization/my_words.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/widgets/fullscreen_audio_player_screen.dart';

/// Switches that keep "did it help?" from appearing twice for one practice.
class PracticeFeedback {
  /// > 0 while a program step is open: a program audio already ends with its
  /// own "how are you now?", whose answer is stored as a mark.
  static int inCourse = 0;
}

/// Three plain buttons, nothing scored: «Помогло / Немного / Нет». The answer
/// is stored on this phone only (see [PracticeMarks]).
class PracticeFeedbackRow extends StatefulWidget {
  final String practiceKey;
  final String kind;
  final String group;
  final int minutes;

  /// Called after an answer was saved (the host closes its card).
  final VoidCallback? onAnswered;
  final bool showQuestion;

  const PracticeFeedbackRow({
    Key? key,
    required this.practiceKey,
    required this.kind,
    this.group = '',
    this.minutes = 0,
    this.onAnswered,
    this.showQuestion = true,
  }) : super(key: key);

  @override
  State<PracticeFeedbackRow> createState() => _PracticeFeedbackRowState();
}

class _PracticeFeedbackRowState extends State<PracticeFeedbackRow> {
  int? _answer;

  Future<void> _tap(int verdict) async {
    if (_answer != null) return;
    setState(() => _answer = verdict);
    await PracticeMarks.add(PracticeMark(
      key: widget.practiceKey,
      kind: widget.kind,
      group: widget.group,
      minutes: widget.minutes,
      verdict: verdict,
      at: DateTime.now(),
      word: PersonalizationContext.word(),
      hard: PersonalizationContext.hard(),
      energy: PersonalizationContext.energy(),
    ));
    widget.onAnswered?.call();
  }

  Widget _capsule(String labelKey, int verdict) {
    final chosen = _answer == verdict;
    return Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: getHorizontalSize(3)),
        child: Semantics(
          button: true,
          selected: chosen,
          label: labelKey.tr(),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _tap(verdict),
            child: Container(
              constraints: BoxConstraints(minHeight: getVerticalSize(44)),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: chosen ? ColorConstant.cyan700 : Colors.transparent,
                border: Border.all(color: ColorConstant.cyan700.withOpacity(chosen ? 1 : 0.35)),
              ),
              child: Text(labelKey.tr(),
                  textAlign: TextAlign.center,
                  style: AppStyle.txtSFProDisplayLight16
                      .copyWith(color: chosen ? Colors.white : ColorConstant.gray800, fontSize: getFontSize(15))),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_answer != null) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: getVerticalSize(8)),
        child: Text('pf_thanks'.tr(),
            textAlign: TextAlign.center,
            style: AppStyle.txtSFProDisplayLight16.copyWith(color: ColorConstant.gray800, fontSize: getFontSize(14))),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showQuestion) ...[
          Text('pf_question'.tr(),
              textAlign: TextAlign.center,
              style: AppStyle.txtSFProDisplayLight16
                  .copyWith(color: ColorConstant.gray800, fontWeight: FontWeight.w600)),
          SizedBox(height: getVerticalSize(10)),
        ],
        Row(children: [
          _capsule('pf_helped', PracticeVerdict.helped),
          _capsule('pf_some', PracticeVerdict.some),
          _capsule('pf_no', PracticeVerdict.no),
        ]),
      ],
    );
  }
}

/// The same three buttons placed inside a screen (e.g. under the breathing
/// circle), unless the person switched the question off.
class PracticeFeedbackInline extends StatelessWidget {
  final String practiceKey;
  final String kind;
  final int minutes;
  const PracticeFeedbackInline({Key? key, required this.practiceKey, required this.kind, this.minutes = 0})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: PracticeMarks.askEnabled(),
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(top: getVerticalSize(18)),
          child: PracticeFeedbackRow(practiceKey: practiceKey, kind: kind, minutes: minutes),
        );
      },
    );
  }
}

/// Mounted once in MaterialApp.builder (like the mini-player): when a catalog
/// audio plays through to its end, a small card asks "Did it help?". It is
/// never a modal, closes by itself, and can be switched off for good.
class PracticeFeedbackHost extends StatefulWidget {
  const PracticeFeedbackHost({Key? key}) : super(key: key);

  @override
  State<PracticeFeedbackHost> createState() => _PracticeFeedbackHostState();
}

class _AskedTrack {
  final String key;
  final String group;
  final String title;
  final int minutes;
  _AskedTrack(this.key, this.group, this.title, this.minutes);
}

class _PracticeFeedbackHostState extends State<PracticeFeedbackHost> {
  StreamSubscription<String>? _sub;
  _AskedTrack? _asking;
  Timer? _hide;
  int _serial = 0;

  @override
  void initState() {
    super.initState();
    _sub = AppAudioService.instance.onCompleted.listen(_onCompleted);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _hide?.cancel();
    super.dispose();
  }

  Future<void> _onCompleted(String trackId) async {
    final st = AppAudioService.instance.state.value;
    final track = st.track;
    if (track == null || track.id != trackId || track.isLocalFile) return;
    final parsed = PracticeKeys.fromAudioUrl(track.url);
    if (parsed == null) return;
    // A program audio is asked about inside the program.
    if (parsed.group.startsWith('program_') || PracticeFeedback.inCourse > 0) return;
    // The meditation tabs show their own mood check-in once per session.
    final lastSheet = PostAudioCheckinGate.lastShownAt;
    if (lastSheet != null && DateTime.now().difference(lastSheet) < const Duration(seconds: 3)) return;
    if (!await PracticeMarks.askEnabled()) return;
    if (!mounted) return;
    final minutes = (st.duration.inSeconds / 60).round();
    final my = ++_serial;
    setState(() => _asking = _AskedTrack(parsed.key, parsed.group, track.title, minutes));
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 30), () {
      if (mounted && my == _serial) setState(() => _asking = null);
    });
  }

  void _close() {
    _hide?.cancel();
    if (mounted) setState(() => _asking = null);
  }

  @override
  Widget build(BuildContext context) {
    final a = _asking;
    if (a == null) return const SizedBox.shrink();
    return ValueListenableBuilder<bool>(
      valueListenable: FullscreenAudioPlayerScreen.isOpen,
      builder: (context, fullscreenOpen, _) {
        final base = MediaQuery.of(context).padding.bottom;
        // Above the mini-player strip (and the bottom bar under it), or just
        // above the screen edge in the full-screen player.
        final bottom = fullscreenOpen
            ? base + getVerticalSize(24)
            : getVerticalSize(10) + getVerticalSize(52) + base + getVerticalSize(14) + getVerticalSize(64) + getVerticalSize(10);
        return Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(left: getHorizontalSize(16), right: getHorizontalSize(16), bottom: bottom),
            child: Material(
              color: Colors.white,
              elevation: 8,
              shadowColor: Colors.black38,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    getHorizontalSize(12), getVerticalSize(14), getHorizontalSize(12), getVerticalSize(6)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PracticeFeedbackRow(
                      key: ValueKey(_serial),
                      practiceKey: a.key,
                      kind: PracticeKind.audio,
                      group: a.group,
                      minutes: a.minutes,
                      onAnswered: () {
                        _hide?.cancel();
                        _hide = Timer(const Duration(milliseconds: 1600), _close);
                      },
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _close,
                          child: Text('pf_not_now'.tr(),
                              style: AppStyle.txtSFProDisplayLight16
                                  .copyWith(color: ColorConstant.gray800.withOpacity(0.7), fontSize: getFontSize(13))),
                        ),
                        TextButton(
                          onPressed: () async {
                            await PracticeMarks.setAskEnabled(false);
                            _close();
                          },
                          child: Text('pf_stop_asking'.tr(),
                              style: AppStyle.txtSFProDisplayLight16
                                  .copyWith(color: ColorConstant.gray800.withOpacity(0.7), fontSize: getFontSize(13))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
