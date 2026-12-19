import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

import '../../../../../../../../core/models/day_event_model.dart';
import '../../bloc/cubit.dart';
import '../../bloc/state.dart';
import '../working_out_widget.dart';

/// There is nothing to work through yet: the way to the Path.
class EmptyInitialWorkingOutPage extends WorkingOutWidget {
  @override
  Widget build(BuildContext context) {
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireHero(asset: ImageConstant.handImg, aspect: 301 / 203, maxHeight: 340),
        const SizedBox(height: 22),
        Text('through_path'.tr(), style: deLead()),
      ]),
      actions: CapsuleButton(
        label: 'start'.tr().toUpperCase(),
        onTap: () => Navigator.pushNamed(context, AppRoutes.whatHappened,
            arguments: DayEventModel()..howDoYouFeel = 5),
      ),
    );
  }

  @override
  WorkingOutIrrationalStage stage() => WorkingOutIrrationalStage.initialStage;
}
