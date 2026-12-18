import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../../core/utils/image_constant.dart';

class HappinessInFocusInitialPage extends StatelessWidget {
  const HappinessInFocusInitialPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // The first thought stays in sight; the rest opens on request.
    final parts = 'return_your_own_life'.tr().trim().split(RegExp(r'\n\s*\n'));
    final lead = parts.first.trim();
    final rest = parts.skip(1).map((e) => e.trim()).where((e) => e.isNotEmpty).join('\n\n');
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireHero(asset: ImageConstant.happinessInFocusInitial, aspect: 300 / 185, maxHeight: 400),
        const SizedBox(height: 22),
        Text('happiness_in_focus'.tr().toUpperCase(), style: deTitle()),
        const SizedBox(height: 10),
        Text(lead, style: deLead()),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 4),
          Reveal(child: Text(rest, style: deBody())),
        ],
      ]),
      actions: CapsuleButton(
        label: 'start'.tr().toUpperCase(),
        onTap: () => context.read<HappinessInFocusCubit>().goToNextState(HappinessInFocusStage.StartHappinessInFocusState),
      ),
    );
  }
}
