import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/core/models/event_model.dart';
import 'package:riva_psy/core/services/personalization/care_steps.dart';
import 'package:riva_psy/core/services/personalization/practice_marks.dart';
import 'package:riva_psy/core/utils/image_constant.dart';
import 'package:riva_psy/presentation/main/path/path_final_screen/repository.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/helpline_link.dart';
import 'package:riva_psy/widgets/practice_feedback.dart';

import '../presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

/// Writes one line of the person's own plan into the diary («Записи»), where
/// the СМЭР report is built from. Not counted in the charts: it has no emotion.
/// Never throws.
Future<void> writeCarePlanToDiary({required String title, required String place, required String text}) async {
  try {
    final repo = K39Repo();
    final events = await repo.getEvent();
    events.add(DayEventModel(
      date: DateTime.now(),
      showInCharts: false,
      firstThoughts: '$title\n\n$text',
      whatHappened: EventModel(title, ImageConstant.imgProgram),
      whereHappened: EventModel(place, ''),
      whoDidItHappen: EventModel('', ''),
      whatEmotion: [EventModel(title, '')],
      whatBodyParts: const [],
    ));
    await repo.updateEvent(events);
  } catch (_) {}
}

/// One small step inside the daily set: a few lines, «Сделано» / «Пропустить»,
/// then the usual «Помогло?». The step for tomorrow also offers a field and
/// «Записать в дневник».
class CareStepCard extends StatefulWidget {
  final String id;

  /// Called when the person is through with the card (done and answered, or
  /// skipped).
  final VoidCallback onFinished;

  /// Replaced in tests; by default the entry goes to the diary.
  final Future<void> Function(String title, String text)? diaryWriter;

  const CareStepCard({Key? key, required this.id, required this.onFinished, this.diaryWriter}) : super(key: key);

  @override
  State<CareStepCard> createState() => _CareStepCardState();
}

class _CareStepCardState extends State<CareStepCard> {
  final _plan = TextEditingController();
  bool _done = false;
  bool _saved = false;
  bool _ask = true;

  @override
  void initState() {
    super.initState();
    PracticeMarks.askEnabled().then((v) {
      if (mounted) setState(() => _ask = v);
    });
  }

  @override
  void dispose() {
    _plan.dispose();
    super.dispose();
  }

  String get _title => 'care_${widget.id}_title'.tr();

  Future<void> _finishDone() async {
    setState(() => _done = true);
    if (!_ask) widget.onFinished();
  }

  Future<void> _toDiary() async {
    final text = _plan.text.trim();
    if (text.isEmpty) return;
    final fullTitle = '${'care_kicker_short'.tr()} · $_title';
    await (widget.diaryWriter ?? (t, x) => writeCarePlanToDiary(title: t, place: 'care_place'.tr(), text: x))(fullTitle, text);
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final body = AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary, height: 1.45);
    final muted = courseCaption().copyWith(color: AppColors.textSecondary, height: 1.4);
    return Container(
      width: double.infinity,
      padding: getPadding(left: 16, top: 14, right: 16, bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('care_kicker'.tr(), style: muted),
          SizedBox(height: getVerticalSize(4)),
          Text(_title, style: body.copyWith(fontWeight: FontWeight.w600)),
          SizedBox(height: getVerticalSize(6)),
          Text('care_${widget.id}_body'.tr(), style: body),
          if (widget.id == CareSteps.tomorrow && !_done) ...[
            SizedBox(height: getVerticalSize(10)),
            TextField(
              controller: _plan,
              enabled: !_saved,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'care_plan_hint'.tr(),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            SizedBox(height: getVerticalSize(6)),
            if (_saved)
              Text('care_diary_saved'.tr(), style: muted.copyWith(color: AppColors.primary))
            else
              TextButton(
                onPressed: _toDiary,
                style: TextButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
                child: Text('care_diary_btn'.tr(),
                    style: body.copyWith(color: AppColors.primary, fontSize: getFontSize(15))),
              ),
          ],
          SizedBox(height: getVerticalSize(10)),
          if (!_done)
            Row(children: [
              Expanded(child: CapsuleButton(label: 'care_done'.tr(), onTap: _finishDone)),
              SizedBox(width: getHorizontalSize(10)),
              Expanded(child: CapsuleButton(label: 'care_skip'.tr(), outlined: true, onTap: widget.onFinished)),
            ])
          else if (_ask)
            PracticeFeedbackRow(
                practiceKey: 'care:${widget.id}',
                kind: PracticeKind.step,
                minutes: CareSteps.minutes[widget.id] ?? 0,
                onAnswered: widget.onFinished),
          const HelplineLink(),
        ],
      ),
    );
  }
}
