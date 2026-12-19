import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/cubit.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/working_out_irrational/bloc/state.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

/// "Thank you": the end of one round, with the way to another thought or out.
class GratitudePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WorkingOutIrrationalCubit>();
    final more = cubit.existMoreDontWorkingOutEvents() && cubit.state.dayEventModel != null;
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('thank_you'.tr().toUpperCase(), style: deTitle()),
        const SizedBox(height: 10),
        Text('thinking_and_recording'.tr(), style: deLead()),
        const SizedBox(height: 18),
        // The figure and the line across it, as before (the line is wider
        // than the figure and reaches over its edges).
        Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          Image.asset(ImageConstant.humanGratitudeImg, width: double.infinity, fit: BoxFit.fitWidth),
          Positioned(
            left: -20,
            right: -20,
            child: Image.asset(ImageConstant.gratitudeLineImg),
          ),
        ]),
        const SizedBox(height: 18),
        Text('but_not_stopped'.tr(), style: deBody()),
      ]),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'continue_later'.tr().toUpperCase(),
          onTap: () => cubit.goToNextState(WorkingOutIrrationalStage.alternative),
        ),
        if (more) ...[
          const SizedBox(height: 10),
          CapsuleButton(
            label: 'one_more_thought'.tr().toUpperCase(),
            outlined: true,
            onTap: () => cubit.goToNextState(WorkingOutIrrationalStage.challengeThought),
          ),
        ],
      ]),
    );
  }
}
