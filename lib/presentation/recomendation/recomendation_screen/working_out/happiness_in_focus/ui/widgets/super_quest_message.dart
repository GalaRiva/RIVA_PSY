import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/super_quest/ui/super_quest_page.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../../core/utils/image_constant.dart';

/// The way into the super quest from the exercise: first a short message, and
/// from it the challenge itself. Afterwards the exercise goes back to its
/// start page.
Future<void> openSuperQuest(BuildContext context, HappinessInFocusCubit cubit) async {
  final goOn = await showDialog<bool>(
      context: context, builder: (_) => SuperQuestMessage(positiveRecords: cubit.positiveDayEventModels));
  if (goOn == true && context.mounted) {
    await showDialog<void>(context: context, builder: (_) => const SuperQuestPage());
  }
  cubit.goToNextState(HappinessInFocusStage.StartHappinessInFocusState);
}

class SuperQuestMessage extends StatelessWidget {
  final int positiveRecords;

  const SuperQuestMessage({Key? key, required this.positiveRecords}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (positiveRecords < 0) {
      // Kept from before: the lock that asked for 100 entries.
      final remainedParts = 'remained_fill'.tr().split('{}');
      return CalmDialogCard(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
                onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
          ),
          Text('do_x_records'.tr(args: ['100']), style: deTitle().copyWith(fontSize: 21)),
          const SizedBox(height: 16),
          Text('${remainedParts[0]}${100 - positiveRecords}${remainedParts.length > 1 ? remainedParts[1] : ''}',
              style: deBody()),
        ]),
      );
    }
    return CalmDialogCard(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
        ),
        Text('get_started'.tr(), style: deTitle().copyWith(fontSize: 21), textAlign: TextAlign.center),
        const SizedBox(height: 16),
        const DesireHero(asset: ImageConstant.happinessInFocusMessage, aspect: 230 / 190, maxHeight: 300),
        const SizedBox(height: 20),
        CapsuleButton(label: 'super_quest'.tr().toUpperCase(), onTap: () => Navigator.pop(context, true)),
        const SizedBox(height: 10),
        CapsuleButton(label: 'understand'.tr(), outlined: true, onTap: () => Navigator.pop(context, false)),
      ]),
    );
  }
}
