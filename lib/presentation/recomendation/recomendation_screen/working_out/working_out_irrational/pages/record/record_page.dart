import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/state.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../widgets/record_card.dart';

/// Two questions in writing: why do I think (do) this, and what would I
/// rather think (do). The long questions keep their first line in sight and
/// fold the rest; the pictures stay.
class RecordPage extends StatefulWidget {
  final String initWhyThisText;
  final String initAlternativeText;

  const RecordPage({Key? key, required this.initWhyThisText, required this.initAlternativeText}) : super(key: key);

  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage> {
  late final TextEditingController whyThis = TextEditingController(text: widget.initWhyThisText);
  late final TextEditingController alternative = TextEditingController(text: widget.initAlternativeText);
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    whyThis.dispose();
    alternative.dispose();
    super.dispose();
  }

  void _autosaveWhyThis(WorkingOutIrrationalCubit cubit, bool isThought) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 1500), () {
      if (isThought) {
        cubit.fillSpendRecordModel(whyThisThoughts: whyThis.text);
      } else {
        cubit.fillSpendRecordModel(whyThisDo: whyThis.text);
      }
      cubit.updateDayEvents(nextState: false);
    });
  }

  Widget _question(String raw) {
    final parts = splitFirstQuestion(raw);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(parts[0], style: deLead().copyWith(fontWeight: FontWeight.w600)),
      if (parts[1].isNotEmpty) ...[
        const SizedBox(height: 4),
        FoldText(text: parts[1], maxLines: 2, style: deQuiet()),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WorkingOutIrrationalCubit>();
    final isThought = cubit.state.stage == WorkingOutIrrationalStage.recordThought;

    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // The thought itself and its picture; the field to challenge it is
        // right below, so the card needs no button of its own.
        RecordCard(
          mode: StandardRecordCardMode(cubit.selectedDayEventModel!),
          dataType: isThought ? RecordCardDataType.Thought : RecordCardDataType.Do,
          showShadow: false,
        ),
        const SizedBox(height: 26),
        _question((isThought ? 'why_i_think_that' : 'why_i_do_that').tr()),
        const SizedBox(height: 12),
        DesireField(
          fieldKey: const Key('why_text'),
          controller: whyThis,
          minLines: 4,
          onChanged: (_) => _autosaveWhyThis(cubit, isThought),
        ),
        const SizedBox(height: 30),
        Text((isThought ? 'alternative_thought' : 'alternative_do').tr().toUpperCase(), style: deLabel()),
        const SizedBox(height: 12),
        DesireHero(
          asset: isThought ? ImageConstant.humanAlternativeImg : ImageConstant.humanAlternativeDoImg,
          aspect: isThought ? 300 / 239 : 300 / 222,
          maxHeight: 300,
        ),
        const SizedBox(height: 16),
        _question((isThought ? 'i_with_i_could_think_about_it' : 'which_my_behaviors').tr()),
        const SizedBox(height: 12),
        DesireField(fieldKey: const Key('alt_text'), controller: alternative, minLines: 4),
      ]),
      actions: CapsuleButton(
        key: const Key('record_done'),
        label: 'done'.tr().toUpperCase(),
        onTap: () {
          _debounce?.cancel();
          if (isThought) {
            cubit.fillSpendRecordModel(whyThisThoughts: whyThis.text, alternativeThoughts: alternative.text);
            cubit.goToNextState(WorkingOutIrrationalStage.alternativeThought);
          } else {
            cubit.fillSpendRecordModel(whyThisDo: whyThis.text, alternativeDo: alternative.text);
            cubit.goToNextState(WorkingOutIrrationalStage.alternativeDo);
          }
          cubit.updateDayEvents(nextState: false);
        },
      ),
    );
  }
}
