import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/services/apple_billing_service.dart';
import '../core/utils/color_constant.dart';
import '../routes/app_routes.dart';
import '../theme/app_style.dart';
import 'custom_button.dart';

/// Shown once a subscription bought without an account is already open.
/// Registration here is optional (App Store Guideline 5.1.1(v)): it only adds
/// access on other devices, and "Not now" costs nothing.
Future<void> offerAccountAfterPurchase(BuildContext context) async {
  final create = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const AccountOfferContent(),
  );
  if (create != true || !context.mounted) return;
  await registerForOtherDevices(context);
}

/// Sign-up opened by the person's own choice; the subscription is then copied
/// to the new account. Returns true when an account exists afterwards.
Future<bool> registerForOtherDevices(BuildContext context) async {
  final result = await Navigator.pushNamed(context, AppRoutes.signUp,
      arguments: {'contextual': true});
  if (result != true) return false;
  await AppleBillingService.linkToAccount();
  return true;
}

class AccountOfferContent extends StatelessWidget {
  const AccountOfferContent({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        decoration: const BoxDecoration(
          color: Color(0xFFFBFAF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('purchase_success'.tr(),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('iap_account_offer_body'.tr(),
                  style: const TextStyle(
                      fontSize: 14, height: 1.4, color: Colors.black87)),
              const SizedBox(height: 20),
              CustomButton(
                height: 48,
                width: double.infinity,
                text: 'iap_account_offer_create'.tr().toUpperCase(),
                bgColor: ColorConstant.cyan700,
                textStyle: AppStyle.txtSFProDisplayLight16.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w600),
                onTap: () => Navigator.pop(context, true),
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text('iap_account_offer_later'.tr(),
                      style: const TextStyle(color: Colors.black54)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
