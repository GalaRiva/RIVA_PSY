import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/presentation/recomendation/recomendation_screen/working_out/programs/widgets/course_ui.dart';

import 'package:riva_psy/widgets/calm_ui.dart';

/// "Later": the choice between marking the wish as done and planning a date.
/// Opens from the bottom; both buttons close it first, then act.
Future<void> showLaterSheet(BuildContext context, {required VoidCallback confirm, required VoidCallback setDate}) {
  return showDesireSheet<void>(
    context,
    builder: (sheet) => DesireSheetBody(
      title: 'later'.tr(),
      child: Text('if_desire_concerns'.tr().trim(), style: deBody()),
      actions: Column(mainAxisSize: MainAxisSize.min, children: [
        CapsuleButton(
          label: 'schedule_later'.tr(),
          onTap: () {
            Navigator.pop(sheet);
            setDate();
          },
        ),
        const SizedBox(height: 10),
        CapsuleButton(
          label: 'done'.tr(),
          outlined: true,
          onTap: () {
            Navigator.pop(sheet);
            confirm();
          },
        ),
      ]),
    ),
  );
}
