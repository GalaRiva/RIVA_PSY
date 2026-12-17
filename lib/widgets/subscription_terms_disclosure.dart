import 'dart:io' show Platform;

import 'medical_disclaimer.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/services/subscription_purchase.dart';
import '../core/utils/color_constant.dart';
import '../core/utils/size_utils.dart';
import '../routes/app_routes.dart';
import '../theme/app_style.dart';

// Required by App Store Review Guideline 3.1.2 (auto-renewing subscriptions
// must show their terms, with functional links to Privacy Policy and Terms
// of Use, on or immediately accessible from the purchase screen itself —
// not just somewhere in Settings) and good practice for Google Play too.
// Reuses the same legal text already shown in Settings -> About App
// (K7Screen/AppRoutes.aboutApp): each link opens that screen with its own
// section already unfolded.
class SubscriptionTermsDisclosure extends StatelessWidget {
  // Screens with a dark background (e.g. the quiz paywall) pass lighter
  // colors here — the default gray500/cyan700 pair is tuned for light
  // backgrounds and is barely legible on dark ones.
  final Color? textColor;
  final Color? linkColor;

  // Off where the screen already has its own Restore Purchases button.
  final bool showRestore;

  const SubscriptionTermsDisclosure(
      {Key? key, this.textColor, this.linkColor, this.showRestore = true})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color resolvedTextColor = textColor ?? ColorConstant.gray500;
    final Color resolvedLinkColor = linkColor ?? ColorConstant.cyan700;
    final linkStyle = AppStyle.txtSFProDisplayRegular11.copyWith(
      color: resolvedLinkColor,
      decoration: TextDecoration.underline,
    );

    Widget link(String label, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: getPadding(left: 6, top: 6, right: 6, bottom: 6),
            child: Text(label, style: linkStyle),
          ),
        );

    void openLegal(String section) => Navigator.pushNamed(
        context, AppRoutes.aboutApp,
        arguments: {'open': section});

    return Padding(
      padding: getPadding(top: 12, bottom: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showRestore && (Platform.isIOS || Platform.isAndroid))
            link('restore_purchases'.tr(), () => restoreSubscription(context)),
          Text(
            (Platform.isIOS
                    ? 'subscription_terms_disclosure'
                    : 'subscription_terms_disclosure_android')
                .tr(),
            textAlign: TextAlign.center,
            style: AppStyle.txtSFProDisplayRegular11
                .copyWith(color: resolvedTextColor),
          ),
          SizedBox(height: getVerticalSize(6)),
          MedicalDisclaimer(
              textColor: resolvedTextColor, compact: true, showHelpline: false),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              link('privacy_policy'.tr(), () => openLegal('privacy')),
              link('terms_of_use'.tr(), () => openLegal('terms')),
            ],
          ),
        ],
      ),
    );
  }
}
