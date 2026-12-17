import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:riva_psy/core/services/apple_entitlement.dart';

String tx({
  String productId = 'riva_psy_orion_yearly',
  DateTime? expires,
  DateTime? revoked,
}) =>
    jsonEncode({
      'productId': productId,
      if (expires != null) 'expiresDate': expires.millisecondsSinceEpoch,
      if (revoked != null) 'revocationDate': revoked.millisecondsSinceEpoch,
    });

void main() {
  final now = DateTime(2026, 12, 17);
  final inMonth = DateTime(2027, 1, 17);
  final inYear = DateTime(2027, 12, 17);

  DateTime? until(List<String?> payloads) =>
      AppleEntitlement.activeUntilFrom(payloads, now);

  test('an active subscription opens access until its end', () {
    expect(until([tx(expires: inYear)]), inYear);
  });

  test('the latest of several transactions wins', () {
    expect(
        until([
          tx(productId: 'riva_psy_orion_monthly', expires: inMonth),
          tx(expires: inYear),
        ]),
        inYear);
  });

  test('expired, refunded and foreign purchases give nothing', () {
    expect(
        until([
          tx(expires: DateTime(2026, 11, 1)),
          tx(expires: inYear, revoked: DateTime(2026, 12, 1)),
          tx(productId: 'something_else', expires: inYear),
          tx(),
        ]),
        isNull);
  });

  test('unreadable or missing payloads never open access', () {
    expect(until([null, '', 'not json', '[1]']), isNull);
  });
}
