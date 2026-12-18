import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/path_sphere_page.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

import '../../../../core/models/day_event_model.dart';
import '../../../../core/models/event_model.dart';
import 'controller.dart';
import 'place_spheres.dart';

class K25Screen extends GetWidget {
  final DayEventModel? dayEvent;
  final Function(DayEventModel dayEvent)? onSave;

  K25Screen({this.dayEvent, this.onSave});

  /// Opens the "add a place" page; the new place is chosen at once and the
  /// picker slides to «Мои места».
  Future<void> _addOwn(BuildContext context, K25Controller controller) async {
    final result = await Navigator.pushNamed(context, AppRoutes.addEmotion,
        arguments: {'initialValue': '', 'title': 'add_place'.tr()});
    if (result is! EventModel) return;
    controller.currentEventList = await controller.updateCurrentEventList(result);
    controller.eventListAfterInit = controller.currentEventList;
    controller.whereHappened = result;
    controller.focusGroup = placeMineSphere;
    controller.update();
  }

  @override
  Widget build(BuildContext context) {
    DayEventModel? dayEventModel = dayEvent ??
        (ModalRoute.of(context)?.settings.arguments ?? DayEventModel())
            as DayEventModel;
    final controller = Get.put(K25Controller());
    if (controller.currentEventList != controller.eventListAfterInit)
      controller.initCurrentEventList().then((value) {
        controller.currentEventList = value;
        controller.eventListAfterInit = value;
        controller.update();
      });

    return GetBuilder(
      builder: (K25Controller c) => PathSpherePage(
        titleKey: 'where_it_happened',
        body: SpherePicker(
          groups: placeSpheres(c.currentEventList),
          selectedId: c.whereHappened?.identity,
          focusGroupId: c.focusGroup,
          onSelect: (e) {
            c.whereHappened = e;
            c.update();
          },
          onAdd: () => _addOwn(context, c),
          searchHint: 'find_place'.tr(),
          addLabel: 'sph_add_own'.tr(),
          emptyText: 'place_not_found_add_your_own'.tr(),
        ),
        onContinue: () {
          if (c.whereHappened == null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('choose_place_or_create_new'.tr())));
          } else if (onSave != null) {
            onSave!(dayEventModel.copyWith(whereHappened: c.whereHappened));
          } else {
            Navigator.pushNamed(context, AppRoutes.withWhoHappened,
                arguments: dayEventModel.copyWith(whereHappened: c.whereHappened));
          }
        },
      ),
    );
  }
}
