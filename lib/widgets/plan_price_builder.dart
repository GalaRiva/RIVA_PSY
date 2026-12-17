import 'dart:io' show Platform;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/services/apple_billing_service.dart';
import '../core/services/google_play_billing_service.dart';

/// Loads a subscription's store product, with the price in the person's own
/// currency. Retries, because the store is sometimes slow to answer.
Future<ProductDetails?> loadStoreProduct(String productId) async {
  if (!Platform.isIOS && !Platform.isAndroid) return null;
  for (var attempt = 1; attempt <= 3; attempt++) {
    try {
      final product = Platform.isIOS
          ? await AppleBillingService.queryProduct(productId)
          : await GooglePlayBillingService.queryProduct(productId);
      if (product != null) return product;
    } catch (_) {}
    if (attempt < 3) await Future.delayed(Duration(seconds: attempt * 2));
  }
  return null;
}

// Guideline 3.1.2(a) / ADPLA Schedule 2 §3.8(b): the purchase control itself
// must show the subscription title, length and price. So the button cannot be
// used until the store price is on it: while it loads the button says so, and
// if the store does not answer, a tap tries again.
class PlanPriceBuilder extends StatefulWidget {
  final String productId;
  final bool yearly;
  final Widget Function(String text) builder;

  const PlanPriceBuilder({
    Key? key,
    required this.productId,
    required this.yearly,
    required this.builder,
  }) : super(key: key);

  @override
  State<PlanPriceBuilder> createState() => _PlanPriceBuilderState();
}

class _PlanPriceBuilderState extends State<PlanPriceBuilder> {
  static final Map<String, String> _cache = {};
  String? _price;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _price = _cache[widget.productId];
    if (_price == null) _load();
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    final product = await loadStoreProduct(widget.productId);
    if (product != null) _cache[widget.productId] = product.price;
    if (!mounted) return;
    setState(() {
      _price = product?.price;
      _failed = product == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final price = _price;
    if (price != null) {
      return widget.builder(
          (widget.yearly ? 'plan_yearly_with_price' : 'plan_monthly_with_price')
              .tr(namedArgs: {'price': price}).toUpperCase());
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _failed ? _load : null,
      child: Opacity(
        opacity: 0.6,
        child: AbsorbPointer(
          child: widget.builder(
              (_failed ? 'price_retry' : 'price_loading').tr().toUpperCase()),
        ),
      ),
    );
  }
}
