import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/bloc/bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../core/utils/image_constant.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

class DesireStageSecondPage extends StatelessWidget {
  final TextEditingController controller;

  const DesireStageSecondPage({Key? key, required this.controller}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // "What exactly, and how exactly?" is the question; what follows it is the
    // explanation, which can sit behind "Show all".
    final full = 'what_concrete_and_how'.tr().trim();
    final cut = full.indexOf('?');
    final question = cut < 0 ? full : full.substring(0, cut + 1);
    final explain = cut < 0 ? '' : full.substring(cut + 1).trim();
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireStepHeader(step: 2),
        const SizedBox(height: 22),
        Text(question, style: deTitle()),
        if (explain.isNotEmpty) ...[
          const SizedBox(height: 10),
          FoldText(text: explain, maxLines: 2),
        ],
        const SizedBox(height: 14),
        const DesireHero(asset: ImageConstant.desires2PNG, aspect: 300 / 200, maxHeight: 360),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: DesireChip(
            label: 'desire_example'.tr(),
            icon: Icons.local_florist_outlined,
            onTap: () => showDesireHint(context, title: 'desire_example'.tr(), text: 'if_love_apples'.tr()),
          ),
        ),
        const SizedBox(height: 18),
        DesireField(controller: controller, fieldKey: const Key('desire_details')),
      ]),
      actions: Row(children: [
        Expanded(
          child: CapsuleButton(
            label: 'cancel'.tr(),
            outlined: true,
            onTap: () => context.read<DesiresBloc>().add(DesiresEvent.cancel()),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: CapsuleButton(
            label: 'save'.tr(),
            onTap: () => context.read<DesiresBloc>().add(DesiresEvent.saveDetailsText()),
          ),
        ),
      ]),
    );
  }
}
