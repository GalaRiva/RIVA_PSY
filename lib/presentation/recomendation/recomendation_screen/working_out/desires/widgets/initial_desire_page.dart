import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/desires/bloc/bloc.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import '../../../../../../core/utils/image_constant.dart';
import 'package:riva_psy/widgets/calm_ui.dart';

class InitialDesirePage extends StatelessWidget {
  const InitialDesirePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // The first thought stays in sight; the rest opens on request.
    final parts = 'its_not_about_great_dreams'.tr().trim().split(RegExp(r'\n\s*\n'));
    final lead = parts.first.trim();
    final rest = parts.skip(1).map((e) => e.trim()).where((e) => e.isNotEmpty).join('\n\n');
    return DesireFrame(
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const DesireHero(asset: ImageConstant.desiresStartPNG, aspect: 3 / 1.5, maxHeight: 400),
        const SizedBox(height: 22),
        Text('desires'.tr(), style: deTitle()),
        const SizedBox(height: 10),
        Text(lead, style: deLead()),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 4),
          Reveal(child: Text(rest, style: deBody())),
        ],
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: DesireChip(
            label: 'desire_how_it_works'.tr(),
            icon: Icons.help_outline_rounded,
            onTap: () => context.read<DesiresBloc>().add(DesiresEvent.getDetails(context)),
          ),
        ),
      ]),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'start'.tr().toUpperCase(),
          onTap: () => context.read<DesiresBloc>().add(DesiresEvent.start()),
        ),
        const SizedBox(height: 10),
        CapsuleButton(
          label: 'report'.tr(),
          outlined: true,
          onTap: () => context.read<DesiresBloc>().add(DesiresEvent.goToReport()),
        ),
      ]),
    );
  }
}
