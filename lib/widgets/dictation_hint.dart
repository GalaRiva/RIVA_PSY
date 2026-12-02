import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/utils/color_constant.dart';
import '../core/utils/size_utils.dart';
import '../theme/app_style.dart';

/// One quiet line under a free-text field: you can dictate with the
/// microphone key of the phone's own keyboard instead of typing. Recognition
/// is done by the system keyboard, the app itself never hears this audio.
class DictationHint extends StatelessWidget {
  final EdgeInsetsGeometry? padding;
  const DictationHint({Key? key, this.padding}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? EdgeInsets.only(top: getVerticalSize(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.mic_none_rounded,
              size: getSize(14), color: ColorConstant.gray500),
          SizedBox(width: getHorizontalSize(6)),
          Expanded(
            child: Text(
              'dictation_hint'.tr(),
              style: AppStyle.txtSFProDisplayLight11Gray800
                  .copyWith(color: ColorConstant.gray500),
            ),
          ),
        ],
      ),
    );
  }
}
