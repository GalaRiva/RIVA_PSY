import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/widgets/super_quest_message.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../../core/utils/image_constant.dart';

/// The word of thanks after a moment is saved. Opens as a calm card over the
/// exercise: continue, continue later, or the super quest.
class HappinessInFocusAfterWorkingOutPage extends StatelessWidget {
  final HappinessInFocusCubit cubit;
  const HappinessInFocusAfterWorkingOutPage({Key? key, required this.cubit}) : super(key: key);

  String _title(int progress) {
    switch (progress) {
      case 1:
        return 'very_well'.tr();
      case 2:
        return 'you_have_right_feel'.tr();
      case 3:
        return 'you_have_right_on_thoughts'.tr();
      case 4:
        return 'university_today'.tr();
      default:
        return 'thank_you_for_being_there'.tr();
    }
  }

  String _image(int progress) {
    final images = [
      ImageConstant.happinessInFocusAfter1,
      ImageConstant.happinessInFocusAfter2,
      ImageConstant.happinessInFocusAfter3,
      ImageConstant.happinessInFocusAfter4,
      ImageConstant.happinessInFocusAfter5,
    ];
    return images[progress > 4 ? 4 : progress];
  }

  @override
  Widget build(BuildContext context) {
    final done = cubit.todayWorkingOut;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
          child: Material(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_title(done > 4 ? 5 : done).trim().replaceAll(RegExp(r'\s*\n\s*'), ' '),
                    style: deTitle().copyWith(fontSize: 23), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                DesireHero(asset: _image(done), aspect: 230 / 190, maxHeight: 300),
                const SizedBox(height: 20),
                CapsuleButton(
                  label: 'continue'.tr().toUpperCase(),
                  onTap: () {
                    Navigator.pop(context);
                    cubit.goToNextState(HappinessInFocusStage.StartHappinessInFocusState);
                  },
                ),
                const SizedBox(height: 10),
                CapsuleButton(
                  label: 'continue_later'.tr().toUpperCase(),
                  outlined: true,
                  onTap: () {
                    Navigator.pop(context);
                    cubit.goToNextState(HappinessInFocusStage.InitialHappinessInFocusState);
                  },
                ),
                const SizedBox(height: 22),
                // The super quest: its picture stays, the button opens it.
                const DesireHero(asset: ImageConstant.happinessInFocusSuperQuest, aspect: 230 / 190, maxHeight: 200),
                const SizedBox(height: 12),
                CapsuleButton(
                  label: 'super_quest'.tr().toUpperCase(),
                  outlined: true,
                  onTap: () => openSuperQuest(context, cubit),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
