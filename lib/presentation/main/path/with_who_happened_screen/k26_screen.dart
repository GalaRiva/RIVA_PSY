import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/path_sphere_page.dart';
import 'package:riva_psy/widgets/sphere_picker.dart';

import '../../../../core/models/day_event_model.dart';
import '../../../../core/models/event_model.dart';
import 'controller.dart';
import 'people_spheres.dart';

class K26Screen extends GetWidget {
  final DayEventModel? dayEvent;
  final Function(DayEventModel dayEvent)? onSave;

  K26Screen({this.dayEvent, this.onSave});

  /// Opens the "add a person" page; the new one is chosen at once and the
  /// picker slides to «Мои люди».
  Future<void> _addOwn(BuildContext context, K26Controller controller) async {
    final result = await Navigator.pushNamed(context, AppRoutes.addEmotion,
        arguments: {'initialValue': '', 'title': 'add_person'.tr()});
    if (result is! EventModel) return;
    controller.currentEventList = await controller.updateCurrentEventList(result);
    controller.eventListAfterInit = controller.currentEventList;
    controller.whoDidHappen = result;
    controller.focusGroup = peopleMineSphere;
    controller.update();
  }

  @override
  Widget build(BuildContext context) {
    DayEventModel? dayEventModel = dayEvent ??
        (ModalRoute.of(context)?.settings.arguments ?? DayEventModel())
            as DayEventModel;
    final controller = Get.put(K26Controller());
    if (controller.currentEventList != controller.eventListAfterInit)
      controller.initCurrentEventList().then((value) {
        controller.currentEventList = value;
        controller.eventListAfterInit = value;
        controller.update();
      });

    return GetBuilder(
      builder: (K26Controller c) => PathSpherePage(
        titleKey: 'with_whom_it_happened',
        body: SpherePicker(
          groups: peopleSpheres(c.currentEventList),
          selectedId: c.whoDidHappen?.identity,
          focusGroupId: c.focusGroup,
          onSelect: (e) {
            c.whoDidHappen = e;
            c.update();
          },
          onAdd: () => _addOwn(context, c),
          searchHint: 'find_person'.tr(),
          addLabel: 'sph_add_own'.tr(),
          emptyText: 'person_not_found_add_your_own'.tr(),
        ),
        onContinue: () {
          if (c.whoDidHappen == null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('choose_person_or_create_new'.tr())));
          } else if (onSave != null) {
            onSave!(dayEventModel.copyWith(whoDidItHappen: c.whoDidHappen));
          } else {
            Navigator.pushNamed(context, AppRoutes.whatEmotion,
                arguments: dayEventModel.copyWith(whoDidItHappen: c.whoDidHappen));
          }
        },
      ),
    );
  }
}
