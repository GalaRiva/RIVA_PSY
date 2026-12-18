import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/bloc/bloc.dart';
import 'package:riva_psy/presentation/records/calendar_add_screen/k51_screen.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../core/utils/image_constant.dart';
import 'package:riva_psy/widgets/calm_ui.dart';
import 'set_date_dialog.dart';

class DesireStageThirdPage extends StatelessWidget {
  const DesireStageThirdPage({Key? key}) : super(key: key);

  void _later(BuildContext context) {
    final bloc = context.read<DesiresBloc>();
    final navigator = Navigator.of(context);
    showLaterSheet(
      context,
      confirm: () => bloc.add(DesiresEvent.executeNewDesire()),
      setDate: () {
        navigator
            .push(MaterialPageRoute(
                builder: (_) => K51Screen(
                      title: 'schedule_desire'.tr(),
                      widget: SvgPicture.asset(ImageConstant.desireHeartSVG),
                      onTap: (value) => Navigator.pop(context, value),
                    )))
            .then((value) {
          if (value != null) bloc.add(DesiresEvent.executeNewDesire(dateTime: value));
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireStepHeader(step: 3),
        const SizedBox(height: 22),
        Text('i_can_fulfill_this_desire'.tr(), style: deTitle()),
        const SizedBox(height: 18),
        const DesireHero(asset: ImageConstant.desires3PNG, aspect: 300 / 316, maxHeight: 360),
        const SizedBox(height: 18),
        // What to do if it cannot be done now: this opens with "Later".
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.primaryLight.withOpacity(0.55), borderRadius: BorderRadius.circular(20)),
          child: FoldText(text: 'if_desire_concerns'.tr().trim(), maxLines: 2, style: deQuiet().copyWith(fontSize: 14.5)),
        ),
      ]),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'executed'.tr(),
          onTap: () => context.read<DesiresBloc>().add(DesiresEvent.executeNewDesire()),
        ),
        const SizedBox(height: 10),
        CapsuleButton(label: 'later'.tr(), outlined: true, onTap: () => _later(context)),
      ]),
    );
  }
}
