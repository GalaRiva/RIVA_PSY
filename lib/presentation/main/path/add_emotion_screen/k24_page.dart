import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Trans;
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/widgets/custom_button.dart';

import '../../../../theme/app_colors.dart';
import 'controller.dart';

/// "Add your own" for a place, a situation, a person or an emotion: one line
/// of text, the button right under it (it rides above the keyboard). No icons
/// any more: the screens that use it show names in capsules.
class K24Page extends GetWidget {
  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final content = args is Map ? args : const {};
    final controller = Get.put(K24Controller());
    if (controller.eventNameController.text.isEmpty) {
      final initial = content['initialValue'];
      if (initial is String) controller.eventNameController.text = initial;
    }

    void close() {
      Get.delete<K24Controller>();
      Navigator.pop(context);
    }

    void submit() {
      final name = controller.eventNameController.text.trim();
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('enter_name'.tr())));
        return;
      }
      controller.customEvent.name = name;
      // No picture: the card of a person's own entry is just its name.
      controller.customEvent.svgPath = '';
      final result = controller.customEvent;
      Navigator.pop(context, result);
      Get.delete<K24Controller>();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Padding(
          padding: getPadding(left: 16, right: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: getPadding(top: 14),
                child: Row(
                  children: [
                    GestureDetector(
                      key: const Key('own_back'),
                      onTap: close,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: getPadding(right: 4, top: 4, bottom: 4),
                        child: Icon(Icons.chevron_left_rounded, size: getSize(32), color: ColorConstant.gray800),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        (content['title'] as String?) ?? 'add_event'.tr(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.txtH1.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: getPadding(top: 28, left: 4),
                child: Text('add_own_hint'.tr(),
                    style: AppStyle.txtSFProDisplayLight14Gray800a0),
              ),
              Padding(
                padding: getPadding(top: 12),
                child: TextField(
                  key: const Key('own_name'),
                  controller: controller.eventNameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  maxLength: 40,
                  onSubmitted: (_) => submit(),
                  style: AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textPrimary),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'enter_name'.tr(),
                    hintStyle: AppStyle.txtSFProDisplayLight16.copyWith(color: AppColors.textSecondary),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: AppColors.divider),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: getPadding(top: 10, bottom: 14),
                child: CustomButton(
                  height: getVerticalSize(44),
                  width: MediaQuery.of(context).size.width - 32,
                  bgColor: ColorConstant.cyan700,
                  showBorder: false,
                  borderRadius: 14,
                  glossy: true,
                  showShadow: false,
                  textStyle: AppStyle.txtSFProDisplayLight16.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                  onTap: submit,
                  text: 'add_own_save'.tr().toUpperCase(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
