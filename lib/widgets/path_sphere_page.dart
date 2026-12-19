import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:riva_psy/core/app_export.dart';
import 'package:riva_psy/theme/app_colors.dart';
import 'package:riva_psy/widgets/custom_bottom_bar.dart';
import 'package:riva_psy/widgets/custom_button.dart';

/// One step of the record path (what happened, where, with whom, which
/// emotion) in one look: the same header, a [SpherePicker], and the «Далее»
/// button. [top] is an extra row between the header and the picker (the
/// emotion screen puts its negative / positive / neutral switch there); [body]
/// is the picker itself.
class PathSpherePage extends StatelessWidget {
  final String titleKey;
  final Widget body;
  final VoidCallback onContinue;
  final Widget? top;

  const PathSpherePage({
    Key? key,
    required this.titleKey,
    required this.body,
    required this.onContinue,
    this.top,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SizedBox(
          width: size.width,
          child: Column(
            children: [
              Padding(
                padding: getPadding(left: 16, right: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: getPadding(top: 20),
                      child: Text(
                        'current_emotion'.tr(),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.left,
                        style: AppStyle.txtSFProDisplayLight10Gray800,
                      ),
                    ),
                    Padding(
                      padding: getPadding(top: 8),
                      child: Divider(
                        height: getVerticalSize(1),
                        thickness: getVerticalSize(1),
                        color: ColorConstant.gray50,
                      ),
                    ),
                    Padding(
                      padding: getPadding(top: 10, bottom: 6),
                      // Back arrow level with the title, the standard
                      // top-left position.
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Semantics(
                            button: true,
                            label: 'back'.tr(),
                            excludeSemantics: true,
                            child: GestureDetector(
                              onTap: () => Navigator.pop(context),
                              behavior: HitTestBehavior.opaque,
                              // A 48 x 48 dp target around the arrow.
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Icon(Icons.chevron_left_rounded,
                                      size: getSize(32), color: ColorConstant.gray800),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              titleKey.tr(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.left,
                              style: AppStyle.txtH1.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (top != null) top!,
              Expanded(child: body),
              Padding(
                padding: getPadding(left: 16, top: 10, bottom: 10, right: 16),
                child: CustomButton(
                  height: getVerticalSize(40),
                  width: MediaQuery.of(context).size.width - 32,
                  bgColor: ColorConstant.cyan700,
                  showBorder: false,
                  borderRadius: 14,
                  glossy: true,
                  showShadow: false,
                  textStyle: AppStyle.txtSFProDisplayLight16.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                  onTap: onContinue,
                  text: 'continue'.tr().toUpperCase(),
                  margin: getMargin(bottom: 10),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: CustomBottomBar(
        onChanged: (BottomBarEnum type) {},
      ),
    );
  }
}
