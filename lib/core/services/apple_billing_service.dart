import 'dart:async';
import 'dart:io' show Platform;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../main.dart';
import '../models/tariff_model.dart';
import '../user_data/user.dart';
import 'apple_entitlement.dart';

// Both purchase-outcome branches below used to only print() — a purchase
// that arrives via the stream (as opposed to buy()'s own synchronous
// failures, which _onBuy's try/catch already surfaces) could fail
// server-side verification or come back as PurchaseStatus.error with
// nothing visible to the user at all: tapping "Subscribe" would just
// appear to do nothing. Surfaces both cases as a SnackBar on whatever
// screen is currently on top, via the app's root navigator — this class
// has no BuildContext of its own (it's a static service, not a widget).
void _showBillingSnackBar(String message) {
  final context = MyApp.navigatorKey.currentContext;
  if (context == null) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Error shown to the user as plain text (its toString is the message, so
/// call sites that interpolate '$e' do not get an "Exception: " prefix).
class BillingException implements Exception {
  final String message;
  BillingException(this.message);
  @override
  String toString() => message;
}

// A stale, already-expired transaction that StoreKit re-delivers (old
// Sandbox purchases, for example) is rejected by verifyApplePurchase with
// failed-precondition "Срок подписки истёк." — that is not a failure of the
// purchase the user just made, so it must never surface as an error.
bool _isExpiredTransactionError(Object e) {
  if (e is FirebaseFunctionsException && e.code == 'failed-precondition') {
    return (e.message ?? '').contains('истёк');
  }
  return false;
}

/// What happened to one transaction that StoreKit delivered.
enum _PurchaseOutcome { applied, expired, failed }

/// How a tap on a subscription button ended.
enum PurchaseResult { active, cancelled, pending }

/// App Store (StoreKit) purchase flow for the Orion subscription — the
/// iOS-native replacement for the Stripe external-payment-link buttons
/// (see go_to_new_tariff_widget.dart, k13_screen.dart,
/// recomendation_buy_tariff_screen.dart, paywall_screen.dart), mirroring
/// GooglePlayBillingService's shape so the four call sites can branch on
/// platform without otherwise caring which store they're talking to.
///
/// Product IDs must be created in App Store Connect -> Monetization ->
/// Subscriptions with these exact strings, priced to match the existing
/// Stripe/Play plans (5.90€/month, 69€/year) — the code only ever
/// references them by ID, price/currency/locale text is App Store
/// Connect's own responsibility to display correctly per-country.
///
/// [useWelcomeOffer] on GooglePlayBillingService has no equivalent here yet
/// — StoreKit promotional offers require a server-signed JWT generated
/// per purchase attempt (via an App Store Connect API key), which isn't
/// wired up. buy() accepts the parameter for call-site symmetry but always
/// purchases at the regular price; revisit once the welcome-offer flow is
/// actually needed on iOS.
class AppleBillingService {
  static const String monthlyProductId = 'riva_psy_orion_monthly';
  static const String yearlyProductId = 'riva_psy_orion_yearly';

  static final InAppPurchase _iap = InAppPurchase.instance;
  static StreamSubscription<List<PurchaseDetails>>? _subscription;

  // StoreKit re-delivers stale/expired transactions (e.g. an old Sandbox
  // subscription that can't be cancelled) through purchaseStream on every
  // app start. Those must not pop an error SnackBar on whatever screen the
  // user happens to be on — errors are only shown for a purchase/restore the
  // user actually started a moment ago.
  // While buy() is waiting to learn what StoreKit did with the tap, the
  // purchase stream reports the first result for that product here.
  static Completer<_PurchaseOutcome>? _awaitedOutcome;
  static String? _awaitedProductId;

  static void _reportOutcome(String productId, _PurchaseOutcome outcome) {
    final c = _awaitedOutcome;
    if (c != null && !c.isCompleted && _awaitedProductId == productId) {
      c.complete(outcome);
    }
  }

  static DateTime? _userActionUntil;
  static bool get _userInitiated =>
      _userActionUntil != null && DateTime.now().isBefore(_userActionUntil!);
  static void _markUserAction() =>
      _userActionUntil = DateTime.now().add(const Duration(minutes: 10));

  /// Call once, early (e.g. app start) — starts listening for purchase
  /// updates so a purchase that completes after the app was backgrounded
  /// (payment sheet, Face ID confirmation) is still picked up and verified.
  static void startListening() {
    // Both this and GooglePlayBillingService.startListening() are called
    // unconditionally from k20_screen.dart (simplest call site, and
    // idempotent either way) — without this guard they'd both subscribe to
    // the same shared InAppPurchase.purchaseStream on every platform, so a
    // single purchase would get handed to both services' _onPurchaseUpdate,
    // each calling the wrong store's verification Cloud Function for it.
    if (!Platform.isIOS) return;
    if (_subscription != null) return;
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (error) => print('[BILLING-iOS] purchase stream error: $error'),
    );
    // A person who subscribed without an account may register at any later
    // time: then the purchase is also written to the account, so it opens on
    // their other devices.
    String? linkedUid;
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) {
        linkedUid = null;
        return;
      }
      if (user.uid == linkedUid) return;
      linkedUid = user.uid;
      // The auth session appears before the sign-up flow has written the
      // account record the server looks for. Sign-up screens opened from a
      // purchase also call linkToAccount() themselves once they are done.
      await Future.delayed(const Duration(seconds: 8));
      await linkToAccount();
    });
  }

  /// Copies the subscription this Apple ID owns to the signed-in account.
  static Future<void> linkToAccount() async {
    if (!Platform.isIOS || FirebaseAuth.instance.currentUser == null) return;
    await AppleEntitlement.refresh();
    if (!AppleEntitlement.isActive) return;
    try {
      await _iap.restorePurchases();
    } catch (e) {
      print('[BILLING-iOS] linking the purchase to the account failed: $e');
    }
  }

  static void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }

  /// Required by App Store Review Guideline 3.1.1 for any restorable IAP —
  /// re-delivers the user's past transactions through the same
  /// purchaseStream startListening() already subscribes to, each arriving
  /// with PurchaseStatus.restored, which _onPurchaseUpdate already routes
  /// through the exact same _verifyOnServer() path as a fresh purchase. No
  /// separate handling needed here — this just asks StoreKit to replay
  /// what the user already owns.
  ///
  /// Throws on failure (e.g. StoreKit unavailable) — callers show that as a
  /// message. A "nothing to restore" case is not an error: it simply
  /// results in no purchases arriving on the stream.
  static Future<bool> restorePurchases() async {
    if (!Platform.isIOS) {
      throw Exception('Восстановление покупок доступно только на iOS.');
    }
    startListening();
    await _iap.restorePurchases();
    await AppleEntitlement.refresh();
    if (AppleEntitlement.isActive) return true;
    // Nothing on this device yet: ask the App Store to sync (it may ask for
    // the Apple ID password), then look again. This is what Apple intends a
    // Restore button to do.
    try {
      await AppStore().sync();
      await _iap.restorePurchases();
    } on PlatformException catch (e) {
      // Closing the password prompt is not an error.
      print('[BILLING-iOS] App Store sync not completed: ${e.code} ${e.message}');
    }
    await AppleEntitlement.refresh();
    return AppleEntitlement.isActive;
  }

  /// Read-only price lookup for display — doesn't buy anything.
  static Future<ProductDetails?> queryProduct(String productId) async {
    if (!Platform.isIOS) return null;
    final response = await _iap.queryProductDetails({productId});
    if (response.productDetails.isEmpty) return null;
    return response.productDetails.first;
  }

  /// Throws on any failure (StoreKit unavailable, product not found in App
  /// Store Connect, purchase sheet dismissed) — callers show that as a
  /// message, same as the existing Stripe buttons' launchUrl failures.
  static Future<PurchaseResult> buy(String productId, {bool useWelcomeOffer = false}) async {
    if (!Platform.isIOS) {
      throw Exception('Покупки через App Store доступны только на iOS.');
    }
    // The paywall after the first quiz can open before the main screen has
    // started the listener, and an unheard purchase looked like a failure.
    startListening();
    final available = await _iap.isAvailable();
    if (!available) {
      throw BillingException('purchase_store_unavailable'.tr());
    }
    // A product lookup can fail transiently (store still loading, network
    // hiccup, sandbox slow to answer), so retry before reporting the product
    // as unavailable. Details of every failed attempt go to the log.
    ProductDetailsResponse? response;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        response = await _iap.queryProductDetails({productId});
      } catch (e) {
        print('[BILLING-iOS] queryProductDetails attempt $attempt threw: $e');
        response = null;
      }
      if (response != null &&
          response.error == null &&
          response.productDetails.isNotEmpty) {
        break;
      }
      print('[BILLING-iOS] product "$productId" attempt $attempt: '
          'notFound=${response?.notFoundIDs} error=${response?.error?.message}');
      if (attempt < 3) await Future.delayed(Duration(seconds: attempt * 2));
    }
    if (response == null || response.productDetails.isEmpty) {
      throw BillingException('purchase_product_unavailable'.tr());
    }

    final purchaseParam = PurchaseParam(productDetails: response.productDetails.first);

    // StoreKit can answer a purchase request with an OLD transaction for the
    // same product (for example a long-expired Sandbox subscription that was
    // never finished) instead of opening the payment sheet. That used to look
    // like "nothing happens" — the stale transaction was rejected by the
    // server and the error was swallowed. Now: the stale transaction is
    // finished (see _onPurchaseUpdate), and the purchase is requested once
    // more so the real payment sheet can appear. Whatever the outcome, the
    // user is told — a tap never ends silently.
    _PurchaseOutcome? outcome;
    for (var attempt = 1; attempt <= 2; attempt++) {
      _markUserAction();
      final completer = Completer<_PurchaseOutcome>();
      _awaitedOutcome = completer;
      _awaitedProductId = productId;
      try {
        await _iap.buyNonConsumable(purchaseParam: purchaseParam);
      } on PlatformException catch (e) {
        // Raw StoreKit errors (for example "PlatformException(unknown,
        // StoreKitError, Stacktrace: ...)" seen by App Review on iPad) must
        // never reach the user as text. Cancel and pending are not failures.
        print('[BILLING-iOS] buyNonConsumable failed: ${e.code} ${e.message} ${e.details}');
        _awaitedOutcome = null;
        if (e.code == 'storekit2_purchase_cancelled') {
          return PurchaseResult.cancelled;
        }
        if (e.code == 'storekit2_purchase_pending') {
          return PurchaseResult.pending;
        }
        throw BillingException('purchase_failed_try_again'.tr());
      }
      // The result of a purchase arrives through purchaseStream; give it a
      // few seconds to show up.
      outcome = await completer.future
          .timeout(const Duration(seconds: 8), onTimeout: () => _PurchaseOutcome.failed);
      _awaitedOutcome = null;
      if (outcome == _PurchaseOutcome.expired && attempt == 1) {
        print('[BILLING-iOS] StoreKit returned an expired old transaction; retrying once');
        continue;
      }
      break;
    }
    if (outcome == _PurchaseOutcome.applied) return PurchaseResult.active;
    // Expired twice, or no result at all: tell the user instead of staying silent.
    throw BillingException('purchase_failed_try_again'.tr());
  }

  static Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.error:
          print('[BILLING-iOS] purchase error: ${purchase.error}');
          _reportOutcome(purchase.productID, _PurchaseOutcome.failed);
          if (_userInitiated) {
            _showBillingSnackBar(
                'purchase_confirm_failed_generic'.tr());
          }
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // What StoreKit itself signed decides access on this device. The
          // server is only needed to copy it to an account, if there is one.
          final payload = purchase.verificationData.localVerificationData;
          await AppleEntitlement.refresh(extra: [payload]);
          final paidHere = AppleEntitlement.activeUntilFrom(
                  [payload], DateTime.now()) !=
              null;
          if (paidHere) {
            _reportOutcome(purchase.productID, _PurchaseOutcome.applied);
          }
          if (FirebaseAuth.instance.currentUser == null) {
            // Nothing to send anywhere without an account.
            await _finish(purchase);
            _reportOutcome(purchase.productID,
                paidHere ? _PurchaseOutcome.applied : _PurchaseOutcome.expired);
            break;
          }
          final outcome = await _verifyOnServer(purchase, silent: paidHere);
          // With StoreKit 2 every transaction handed over by purchase() or a
          // restore arrives as `restored`, and the plugin only flags
          // `purchased` ones as pendingCompletePurchase — so these were never
          // finished, piled up in StoreKit's queue, and were handed back on
          // every later purchase attempt instead of a fresh payment sheet.
          // Finish a transaction once the server has either applied it or
          // rejected it as expired. A transient failure (network) leaves it
          // unfinished so it is retried on the next launch.
          if (outcome != _PurchaseOutcome.failed) {
            await _finish(purchase);
          }
          _reportOutcome(purchase.productID, outcome);
          break;
        case PurchaseStatus.canceled:
          _reportOutcome(purchase.productID, _PurchaseOutcome.failed);
          break;
      }
    }
  }

  static Future<void> _finish(PurchaseDetails purchase) async {
    if (purchase.purchaseID == null) return;
    try {
      // The native finish never answers if it cannot find the transaction,
      // so never wait for it indefinitely.
      await _iap.completePurchase(purchase).timeout(const Duration(seconds: 5));
    } catch (e) {
      print('[BILLING-iOS] completePurchase failed for ${purchase.productID} ${purchase.purchaseID}: $e');
    }
  }

  /// Opens Apple's own "Redeem Offer Code" sheet (App Store offer codes for
  /// In-App Purchases — the only kind of code allowed to unlock paid access on
  /// iOS, Guideline 3.1.1). A redeemed code arrives through the normal
  /// purchase stream and is verified on the server like any other purchase.
  static Future<void> presentOfferCodeSheet() async {
    final addition = InAppPurchase.instance
        .getPlatformAddition<InAppPurchaseStoreKitPlatformAddition>();
    await addition.presentCodeRedemptionSheet();
  }

  /// Mirrors GooglePlayBillingService._verifyOnServer: server is the only
  /// thing that ever writes tariff/tariff_is_end to Firestore. The client
  /// never trusts its own read of the purchase as proof of entitlement —
  /// only Apple's own App Store Server API (queried server-side in
  /// verifyApplePurchase) is authoritative.
  static Future<_PurchaseOutcome> _verifyOnServer(PurchaseDetails purchase,
      {bool silent = false}) async {
    try {
      final callable = FirebaseFunctions.instance.httpsCallable('verifyApplePurchase');
      final result = await callable.call<Map<String, dynamic>>({
        // in_app_purchase_storekit defaults to StoreKit 2 (_useStoreKit2 =
        // true in that package), so this is the transaction's signed JWS
        // representation, not a legacy base64 App Store receipt — confirmed
        // 2026-09-14 after the legacy verifyReceipt-based Cloud Function
        // consistently rejected it as malformed (status 21002) on every
        // purchase attempt. The Cloud Function verifies it the same way
        // appleServerNotifications verifies Apple's own webhook payloads
        // (SignedDataVerifier from @apple/app-store-server-library), not
        // against the old verifyReceipt endpoint.
        'receiptData': purchase.verificationData.serverVerificationData,
        'productId': purchase.productID,
      });
      final tariffIsEnd = result.data['tariffIsEnd'] as String?;
      if (tariffIsEnd != null) {
        await CurrentUser.repo.setLocalUserData(
          currentTariff: TariffModel(
            name: 'Орион',
            nameInEn: 'Orion',
            nameInEs: 'Orion',
            endDate: DateTime.parse(tariffIsEnd),
            description: '',
            cost: 0,
            advantages: const [],
          ),
        );
      }
      return _PurchaseOutcome.applied;
    } catch (e) {
      // Server-side verification failing here (network, function error, or
      // — during local StoreKit Testing — the function not deployed yet at
      // all) doesn't lose the purchase; Apple still has it recorded on the
      // device. Worth a retry path (e.g. restorePurchases() on next app
      // start) rather than silently dropping it long-term, but out of
      // scope for this first pass.
      print('[BILLING-iOS] server verification failed: $e');
      // An old, already expired transaction is not a failure of the purchase
      // the user just made; buy() decides what to tell them.
      if (_isExpiredTransactionError(e)) return _PurchaseOutcome.expired;
      // [silent]: the content is already open on this device, so a failed
      // copy to the account is retried later without alarming the person.
      if (_userInitiated && !silent) {
        _showBillingSnackBar('purchase_confirm_failed_generic'.tr());
      }
      return _PurchaseOutcome.failed;
    }
  }
}
