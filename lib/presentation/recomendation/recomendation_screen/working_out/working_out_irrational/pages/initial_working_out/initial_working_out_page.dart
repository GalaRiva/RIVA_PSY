import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../bloc/cubit.dart';
import '../../bloc/state.dart';
import '../working_out_widget.dart';

/// The start of the exercise: a picture, one reassuring thought, the advice on
/// how much to do a day folded away, two ways in.
class InitialWorkingOutPage extends WorkingOutWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WorkingOutIrrationalCubit>();
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const IrrationalHero(),
        const SizedBox(height: 22),
        Text('work_out_irrational'.tr().toUpperCase(), style: deTitle()),
        const SizedBox(height: 10),
        Text('please_remember'.tr(), style: deLead()),
        const SizedBox(height: 4),
        Reveal(child: Text('recommended_to_take_per_day'.tr(), style: deBody())),
      ]),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'start'.tr().toUpperCase(),
          onTap: () => cubit.goToNextState(WorkingOutIrrationalStage.challengeThought),
        ),
        const SizedBox(height: 10),
        CapsuleButton(
          label: 'alternative'.tr().toUpperCase(),
          outlined: true,
          onTap: () => cubit.goToNextState(WorkingOutIrrationalStage.alternative),
        ),
      ]),
    );
  }

  @override
  WorkingOutIrrationalStage stage() => WorkingOutIrrationalStage.initialStage;
}

/// The picture of the exercise: a figure and a thought bubble on a soft green
/// ground, the same two pictures as before, fitted to the width.
class IrrationalHero extends StatelessWidget {
  const IrrationalHero({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth.isFinite ? box.maxWidth.clamp(0.0, 420.0) : 420.0;
        final h = w * 230 / 300;
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(children: [
                Positioned.fill(child: ColoredBox(color: ColorConstant.darkWhite)),
                Positioned(
                  left: w * 0.13,
                  right: w * 0.13,
                  top: h * 0.165,
                  bottom: h * 0.12,
                  child: ColoredBox(color: ColorConstant.blueGreen),
                ),
                Positioned(
                  left: w * 0.12,
                  bottom: 0,
                  height: h * 0.9,
                  child: Image.asset(ImageConstant.workingOutImg, fit: BoxFit.fitHeight),
                ),
                Positioned(
                  right: w * 0.12,
                  top: h * 0.04,
                  width: w * 0.2,
                  child: Image.asset(ImageConstant.bubbleImg, fit: BoxFit.fitWidth),
                ),
              ]),
            ),
          ),
        );
      });
}
