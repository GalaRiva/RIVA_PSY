import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/bloc/bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../core/utils/image_constant.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

class DesireStageFirstPage extends StatelessWidget {
  final TextEditingController controller;

  const DesireStageFirstPage({Key? key, required this.controller}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireStepHeader(step: 1),
        const SizedBox(height: 22),
        Text('most_simple_desires'.tr(), style: deLabel()),
        const SizedBox(height: 6),
        Text('what_i_wish'.tr(), style: deTitle()),
        const SizedBox(height: 16),
        const DesireHero(asset: ImageConstant.desires1PNG, aspect: 300 / 111, maxHeight: 400),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: DesireChip(
            label: 'desire_hint'.tr(),
            onTap: () => showDesireHint(context, title: 'desire_hint'.tr(), text: 'write_what_you_wish'.tr()),
          ),
        ),
        const SizedBox(height: 18),
        DesireField(controller: controller, fieldKey: const Key('desire_text')),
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
          // Nothing to save until there is a word.
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => CapsuleButton(
              label: 'save'.tr(),
              onTap: v.text.trim().isEmpty
                  ? null
                  : () => context.read<DesiresBloc>().add(DesiresEvent.saveDesiresText()),
            ),
          ),
        ),
      ]),
    );
  }
}
