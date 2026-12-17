import 'dart:io' show Platform;

import 'plan_price_builder.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:riva_psy/core/app_export.dart';

import '../core/services/apple_billing_service.dart';
import '../core/services/google_play_billing_service.dart';
import '../core/user_data/user.dart';
import '../core/utils/subscription_links.dart';
import 'custom_button.dart';
import 'subscription_terms_disclosure.dart';
import '../theme/app_icons.dart';
import '../core/services/subscription_purchase.dart';

class GoToNewTariffWidget extends StatelessWidget {
  final VoidCallback? onSecondButtonTap;
  final double? height;
  final bool goToFreeRecommendation;
  const GoToNewTariffWidget({Key? key, this.height, this.onSecondButtonTap, this.goToFreeRecommendation = true}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height ?? size.height - (240 + 53),
      width: size.width,
      // Was a 3-stop gradient where only the top ~1/3 was actually
      // translucent (0.5) and the rest fully opaque — meant to look like a
      // teaser over real content, but in practice covered almost the whole
      // area with solid color. One flat, more transparent fill throughout.
      decoration: BoxDecoration(
        color: ColorConstant.gray200.withOpacity(0.72),
      ),
      child: Container(
  margin: getMargin(bottom: 40),
  child: SingleChildScrollView(
    child: Column(
mainAxisAlignment: MainAxisAlignment.end,          children: [
              SizedBox(
                width: getHorizontalSize(
                  size.width - 34,
                ),
                child: Text(
                  'get_full_access'.tr(),
                  textAlign: TextAlign.center,
                  style: AppStyle.txtSFProDisplayLight16,
                ),
              ),
              SizedBox(height: 20,),
              SvgPicture.asset(ImageConstant.tariffImage, width: 140,),
      SizedBox(height: 20,),
      PlanPriceBuilder(productId: GooglePlayBillingService.monthlyProductId, yearly: false, builder: (t) => CustomButton(
                height: getVerticalSize(
                  54,
                ),
                width: getHorizontalSize(
                  288,
                ),
                text: t,
                textIsFitted: true,
                onTap: () => purchaseSubscription(context,
                    productId: GooglePlayBillingService.monthlyProductId,
                    stripeUrl: monthlyPaymentLinkUrl),
                fontStyle: ButtonFontStyle.SFProDisplayRegular12Cyan700,
                alignment: Alignment.center,
              )),
      SizedBox(height: 12,),
      PlanPriceBuilder(productId: GooglePlayBillingService.yearlyProductId, yearly: true, builder: (t) => CustomButton(
                height: getVerticalSize(
                  54,
                ),
                width: getHorizontalSize(
                  288,
                ),
                text: t,
                textIsFitted: true,
                onTap: () => purchaseSubscription(context,
                    productId: GooglePlayBillingService.yearlyProductId,
                    stripeUrl: yearlyPaymentLinkUrl),
                fontStyle: ButtonFontStyle.SFProDisplayRegular12Cyan700,
                alignment: Alignment.center,
              )),
              const SubscriptionTermsDisclosure(),
              // The "К бесплатным рекомендациям" button was removed on purpose:
              // the screen already has a back arrow, and the button only led
              // to another place with the same teaser.
              SizedBox(height: 27,)
            ],
          ),
  ),
),
    );
  }
}
