import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/widgets/record_card.dart';

import '../../bloc/cubit.dart';
import '../../bloc/state.dart';
import '../working_out_widget.dart';

class ChallengePage extends WorkingOutWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WorkingOutIrrationalCubit>();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 40),
      child: RecordCard(
        // The thought branch stops first at "which pattern is this?"
        // (cognitive distortions) — that step is specific to
        // thoughts, not actions, so the "do" branch goes straight to
        // recordDo as before.
        onButtonTap: () => cubit.goToNextState(
            cubit.state.stage == WorkingOutIrrationalStage.challengeThought
                ? WorkingOutIrrationalStage.cognitiveDistortions
                : WorkingOutIrrationalStage.recordDo),
        mode: StandardRecordCardMode(cubit.selectedDayEventModel!),
        dataType: cubit.state.stage == WorkingOutIrrationalStage.challengeThought
            ? RecordCardDataType.Thought
            : RecordCardDataType.Do,
      ),
    );
  }

  @override
  WorkingOutIrrationalStage stage() => WorkingOutIrrationalStage.challengeThought;
}
