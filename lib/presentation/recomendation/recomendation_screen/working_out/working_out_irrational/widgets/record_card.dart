import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/core/models/day_event_model.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/models/spent_record_model.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../../../../../core/utils/image_constant.dart';
import '../../ui/record_text_button.dart';

/// The card of the irrational-thoughts exercise: the automatic thought (or
/// action) with its picture and the button that goes on, or, in the
/// alternative mode, the new thought the person has written.
///
/// Long texts fold ("Show all"), pictures are shown whole.
class RecordCard extends StatelessWidget {
  final VoidCallback? onButtonTap;
  final RecordCardMode mode;
  final bool showShadow;
  final Widget? image;
  final RecordCardDataType dataType;

  const RecordCard(
      {Key? key,
      this.onButtonTap,
      required this.mode,
      required this.dataType,
      this.showShadow = true,
      this.image})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return mode is StandardRecordCardMode
        ? standardMode(mode as StandardRecordCardMode)
        : alternativeMode(mode as AlternativeRecordCardMode);
  }

  bool get _thought => dataType == RecordCardDataType.Thought;

  Widget standardMode(StandardRecordCardMode mode) {
    final dayEventModel = mode.dayEventModel;
    final text = (_thought ? dayEventModel.firstThoughts : dayEventModel.whatIDo) ?? '';
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(
                (_thought ? 'auto_thought' : 'auto_do').tr().toUpperCase(),
                style: deLabel(),
              ),
            ),
            RecordTextButton(dayEventModel: dayEventModel),
          ]),
          const SizedBox(height: 4),
          FoldText(text: text, maxLines: 4, style: deLead()),
          const SizedBox(height: 16),
          image ??
              DesireHero(
                asset: _thought ? ImageConstant.humanThoughtImg : ImageConstant.humanDoImg,
                aspect: _thought ? 300 / 220 : 300 / 222,
                maxHeight: 300,
              ),
        ]),
      ),
      if (onButtonTap != null) ...[
        const SizedBox(height: 16),
        CapsuleButton(
          label: (_thought ? 'challenge_thought' : 'challenge_do').tr().toUpperCase(),
          onTap: onButtonTap,
        ),
      ],
    ]);
  }

  Widget alternativeMode(AlternativeRecordCardMode mode) {
    final spentRecordModel = mode.spentRecordModel;
    final dayEventModel = mode.dayEventModel;
    final text = (_thought ? spentRecordModel.alternativeThoughts : spentRecordModel.alternativeDo);
    return Column(children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(26)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((_thought ? 'alternative_thought' : 'alternative_do').tr().toUpperCase(), style: deLabel()),
          const SizedBox(height: 2),
          Row(children: [
            Text(dayEventModel.date!.formatForRecord('dd.MM.yy'), style: deQuiet()),
            const Spacer(),
            InkWell(
              onTap: mode.onRedoTap,
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('redo'.tr(), style: deLabel()),
                  const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.primary),
                ]),
              ),
            ),
          ]),
          FoldText(text: text ?? '', maxLines: 4, style: deLead()),
          const SizedBox(height: 16),
          const DesireHero(asset: ImageConstant.humanAlternativeImg, aspect: 300 / 239, maxHeight: 280),
        ]),
      ),
      const SizedBox(height: 16),
      CapsuleButton(label: 'continue'.tr().toUpperCase(), onTap: onButtonTap),
    ]);
  }
}

abstract class RecordCardMode {}

class StandardRecordCardMode extends RecordCardMode {
  final DayEventModel dayEventModel;

  StandardRecordCardMode(this.dayEventModel);
}

class AlternativeRecordCardMode extends RecordCardMode {
  final SpentRecordModel spentRecordModel;
  final DayEventModel dayEventModel;
  final VoidCallback? onRedoTap;

  AlternativeRecordCardMode(
      {this.onRedoTap,
      required this.dayEventModel,
      required this.spentRecordModel});
}

enum RecordCardDataType { Thought, Do }
