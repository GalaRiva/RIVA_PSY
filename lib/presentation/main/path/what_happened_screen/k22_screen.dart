import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/path_sphere_page.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

import '../../../../core/models/day_event_model.dart';
import '../../../../core/models/event_model.dart';
import 'controller.dart';
import 'event_spheres.dart';

class K22Screen extends GetWidget {
  final DayEventModel? dayEvent;
  final Function(DayEventModel dayEvent)? onSave;

  K22Screen({this.onSave, this.dayEvent});

  /// Opens the "add a situation" page; the new one is chosen at once and the
  /// picker slides to «Мои события».
  Future<void> _addOwn(BuildContext context, K22Controller controller) async {
    final result = await Navigator.pushNamed(context, AppRoutes.addEmotion,
        arguments: {'initialValue': '', 'title': 'add_event'.tr()});
    if (result is! EventModel) return;
    controller.currentEventList = await controller.updateCurrentEventList(result);
    controller.eventListAfterInit = controller.currentEventList;
    controller.whatHappened = result;
    controller.focusGroup = eventMineSphere;
    controller.update();
  }

  @override
  Widget build(BuildContext context) {
    DayEventModel? dayEventModel = dayEvent ??
        (ModalRoute.of(context)?.settings.arguments ?? DayEventModel())
            as DayEventModel;
    final controller = Get.put(K22Controller());
    if (controller.currentEventList != controller.eventListAfterInit)
      controller.initCurrentEventList().then((value) {
        controller.currentEventList = value;
        controller.eventListAfterInit = value;
        controller.update();
      });

    return GetBuilder(
      builder: (K22Controller c) => PathSpherePage(
        titleKey: 'what_happened',
        body: SpherePicker(
          groups: eventSpheres(c.currentEventList),
          selectedId: c.whatHappened?.identity,
          focusGroupId: c.focusGroup,
          onSelect: (e) {
            c.whatHappened = e;
            c.update();
          },
          onAdd: () => _addOwn(context, c),
          searchHint: 'find_event'.tr(),
          addLabel: 'sph_add_own'.tr(),
          emptyText: 'event_not_found_add_your_own'.tr(),
        ),
        onContinue: () {
          if (c.whatHappened == null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('choose_event_or_create_new'.tr())));
          } else if (onSave != null) {
            onSave!(dayEventModel.copyWith(whatHappened: c.whatHappened));
          } else {
            Navigator.pushNamed(context, AppRoutes.whereHappened,
                arguments: dayEventModel.copyWith(whatHappened: c.whatHappened));
          }
        },
      ),
    );
  }
}
