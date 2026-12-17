import 'dart:io' show Platform;

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../main.dart';
import '../../routes/app_routes.dart';
import '../../widgets/account_offer_sheet.dart';
import '../../widgets/account_required_sheet.dart';
import '../user_data/user.dart';
import '../utils/subscription_links.dart';
import 'apple_billing_service.dart';
import 'google_play_billing_service.dart';

/// The one path behind every "Subscribe" button.
///
/// iOS: the purchase starts right away, with no registration (App Store
/// Guideline 5.1.1(v)). An account is offered afterwards, as an option, for
/// using the subscription on other devices.
/// Android and web keep asking for an account first: there the server is the
/// only thing that grants access.
///
/// [onSuccess] replaces the default "reopen the main screen" after a finished
/// iOS purchase.
Future<void> purchaseSubscription(
  BuildContext context, {
  required String productId,
  required String stripeUrl,
  bool useWelcomeOffer = false,
  void Function(BuildContext context)? onSuccess,
}) async {
  if (!Platform.isIOS) {
    final hasAccount = await AccountRequiredSheet.ensure(context,
        reason: 'account_required_subscription_reason'.tr());
    if (!hasAccount) return;
  }

  try {
    if (Platform.isAndroid) {
      await GooglePlayBillingService.buy(productId,
          useWelcomeOffer: useWelcomeOffer);
      return;
    }
    if (!Platform.isIOS) {
      await launchUrl(
          Uri.parse(paymentLinkUrlForEmail(stripeUrl, CurrentUser.user.email)),
          mode: LaunchMode.externalApplication);
      return;
    }

    final result = await AppleBillingService.buy(productId,
        useWelcomeOffer: useWelcomeOffer);
    switch (result) {
      case PurchaseResult.cancelled:
        return;
      case PurchaseResult.pending:
        _snack('purchase_pending'.tr());
        return;
      case PurchaseResult.active:
        break;
    }

    // The button that started this may be gone by now (a closed sheet), so
    // everything after the payment uses the app's own navigator.
    final rootContext = MyApp.navigatorKey.currentContext;
    if (rootContext == null) return;
    if (FirebaseAuth.instance.currentUser == null) {
      await offerAccountAfterPurchase(rootContext);
    } else {
      _snack('purchase_success'.tr());
    }
    final after = MyApp.navigatorKey.currentContext;
    if (after == null) return;
    if (onSuccess != null) {
      onSuccess(after);
    } else {
      // Rebuild from the main screen so every locked block opens.
      Navigator.pushNamedAndRemoveUntil(
          after, AppRoutes.main, (route) => false);
    }
  } catch (e) {
    debugPrint('[BILLING] purchase failed: $e');
    _snack('purchase_start_failed'.tr());
  }
}

/// "Restore Purchases". On iOS it needs no account.
Future<void> restoreSubscription(BuildContext context) async {
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    if (Platform.isAndroid) {
      final hasAccount = await AccountRequiredSheet.ensure(context,
          reason: 'account_required_subscription_reason'.tr());
      if (!hasAccount) return;
      await GooglePlayBillingService.restorePurchases();
      _snack('restore_purchases_started'.tr());
      return;
    }
    _snack('restore_purchases_checking'.tr());
    final found = await AppleBillingService.restorePurchases();
    _snack(found
        ? 'restore_purchases_done'.tr()
        : 'restore_purchases_nothing'.tr());
    if (!found) return;
    final rootContext = MyApp.navigatorKey.currentContext;
    if (rootContext == null) return;
    Navigator.pushNamedAndRemoveUntil(
        rootContext, AppRoutes.main, (route) => false);
  } catch (e) {
    debugPrint('[BILLING] restore failed: $e');
    _snack('restore_purchases_failed'.tr());
  }
}

void _snack(String message) {
  final context = MyApp.navigatorKey.currentContext;
  if (context == null) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
