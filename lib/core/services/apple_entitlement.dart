import 'dart:convert';
import 'dart:io' show Platform;

import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The subscription this Apple ID owns, read straight from StoreKit on the
/// device. It needs no account and no server, which is what App Store
/// Guideline 5.1.1(v) asks for: paid content must open right after the
/// purchase, with registration optional.
///
/// Kept apart from the account tariff (CurrentUser.user.currentTariff) on
/// purpose: signing in, signing out or syncing an account never removes what
/// the Apple ID has paid for.
class AppleEntitlement {
  static const Set<String> productIds = {
    'riva_psy_orion_monthly',
    'riva_psy_orion_yearly',
  };

  static const String _prefsKey = 'apple_entitlement_until';

  /// End of the paid period, or null when nothing is owned.
  static DateTime? activeUntil;

  static bool get isActive =>
      activeUntil != null && activeUntil!.isAfter(DateTime.now());

  /// The latest paid-until date among StoreKit's signed transaction payloads
  /// (the JSON of `Transaction.jsonRepresentation`). Refunded (revoked),
  /// expired and foreign products are ignored.
  static DateTime? activeUntilFrom(Iterable<String?> payloads, DateTime now) {
    DateTime? best;
    for (final payload in payloads) {
      if (payload == null || payload.isEmpty) continue;
      try {
        final data = jsonDecode(payload) as Map<String, dynamic>;
        if (!productIds.contains(data['productId'])) continue;
        if (data['revocationDate'] != null) continue;
        final expires = data['expiresDate'];
        if (expires is! num) continue;
        final until = DateTime.fromMillisecondsSinceEpoch(expires.toInt());
        if (!until.isAfter(now)) continue;
        if (best == null || until.isAfter(best)) best = until;
      } catch (_) {
        // An unreadable payload never grants access.
      }
    }
    return best;
  }

  /// Last known value, so paid content is already open on a cold start before
  /// StoreKit answers.
  static Future<void> loadCached() async {
    if (!Platform.isIOS) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(_prefsKey);
      if (millis != null) {
        activeUntil = DateTime.fromMillisecondsSinceEpoch(millis);
      }
    } catch (_) {}
  }

  /// Re-reads what the Apple ID owns. Never shows a sign-in prompt.
  /// [extra] carries a transaction that StoreKit has just delivered, so it
  /// counts even before it appears in the full list.
  static Future<void> refresh({Iterable<String?> extra = const []}) async {
    if (!Platform.isIOS) return;
    final payloads = <String?>[...extra];
    var listed = false;
    try {
      final all = await SK2Transaction.transactions()
          .timeout(const Duration(seconds: 5));
      payloads.addAll(all.map((t) => t.jsonRepresentation));
      listed = true;
    } catch (e) {
      print('[BILLING-iOS] reading transactions failed: $e');
    }
    final until = activeUntilFrom(payloads, DateTime.now());
    // A failed read must not take away access that is still valid.
    if (until == null && !listed) return;
    activeUntil = until;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (until == null) {
        await prefs.remove(_prefsKey);
      } else {
        await prefs.setInt(_prefsKey, until.millisecondsSinceEpoch);
      }
    } catch (_) {}
  }
}
