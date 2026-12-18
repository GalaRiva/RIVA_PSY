import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../../core/utils/image_constant.dart';
import '../widgets/super_quest_message.dart';

class HappinessInFocusStartPage extends StatelessWidget {
  const HappinessInFocusStartPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HappinessInFocusCubit>();
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('happiness_in_focus'.tr().toUpperCase(), style: deLabel()),
        const SizedBox(height: 8),
        Text('now_lets_look_at_moments'.tr().trim(), style: deTitle().copyWith(fontSize: 21, height: 1.3)),
        const SizedBox(height: 20),
        const DesireHero(asset: ImageConstant.happinessInFocusStart, aspect: 300 / 240, maxHeight: 360),
      ]),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'continue'.tr().toUpperCase(),
          onTap: () => cubit.goToNextState(HappinessInFocusStage.ThoughtsHappinessInFocusState),
        ),
        const SizedBox(height: 10),
        CapsuleButton(
          label: 'super_quest'.tr().toUpperCase(),
          outlined: true,
          onTap: () => openSuperQuest(context, cubit),
        ),
      ]),
    );
  }
}
