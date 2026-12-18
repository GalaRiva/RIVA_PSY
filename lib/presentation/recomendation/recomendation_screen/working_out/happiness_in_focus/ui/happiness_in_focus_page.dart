import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/bloc/happiness_in_focus_state.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/after_working_out_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/initial_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/start_page.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/happiness_in_focus/ui/pages/thoughts_page.dart';

import '../../../../../../core/user_data/user.dart';
import '../../../../../../theme/app_colors.dart';
import '../../../../../../widgets/go_to_new_tariff_widget.dart';

class HappinessInFocusPage extends StatelessWidget {

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
      context.read<HappinessInFocusCubit>().goToPrevState(context);
      return false;
    },
    child: Container(
      color: AppColors.background,
      child: BlocBuilder<HappinessInFocusCubit, HappinessInFocusState>(
        builder: (context, state) {
          if (!CurrentUser.tariffIsOrion()) {
            return SingleChildScrollView(child: GoToNewTariffWidget(goToFreeRecommendation: false));
          }
          switch (state.stage) {
            case HappinessInFocusStage.StartHappinessInFocusState:
              return const HappinessInFocusStartPage();
            case HappinessInFocusStage.ThoughtsHappinessInFocusState:
              return const HappinessInFocusThoughtsPage();
            case HappinessInFocusStage.AfterWorkingOutHappinessInFocusState:
              return SingleChildScrollView(child: HappinessInFocusAfterWorkingOutPage(cubit: context.read<HappinessInFocusCubit>()));
            default:
              return const HappinessInFocusInitialPage();
          }
        },
      ),
    ),
    );
  }
}
