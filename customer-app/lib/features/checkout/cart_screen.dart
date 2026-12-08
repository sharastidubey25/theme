import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../rental/rental_list_screen.dart' show rentalTitle;

// Cart — design-html/14-rent-cart.html (generator: _generators/gen_rent_cart.py): rentals grouped "On rent" with
// real photo, title, spec chips, price /month, units stepper + Remove; products grouped "Buying"; bill split.

/// Specs shown for rental cart rows (RN Cart rental branch).
List<String> rentalSpecs(Map info) =>
    ['processor', 'storage', 'ram', 'printer_type', 'printer_technology', 'projector_type', 'port'].map((k) => '${info[k] ?? ''}').where((v) => v.isNotEmpty && v != 'null').toList();

String _clean(Object? v) => str(v, '').replaceAll(RegExp('[​‎‏﻿]'), '').trim();

bool _isRental(Map item) => toInt(item['rental_product_id']) > 0;

/// One cart row (cart + checkout). Rentals: real photo + RENT tag, title, spec chips, price /month.
/// [footer] (cart only) sits under a divider: units stepper + Remove.
class CartLine extends StatelessWidget {
  const CartLine({super.key, required this.item, this.trailing, this.qty, this.footer});
  final Map<String, dynamic> item;
  final Widget? trailing, qty, footer;
  @override
  Widget build(BuildContext context) {
    final info = item['product_info'] is Map ? Map<String, dynamic>.from(item['product_info'] as Map) : <String, dynamic>{};
    final rental = _isRental(item);
    final p = cartLinePrice(item);
    final q = toNum(item['quantity']);
    final g = info['product_gallery'];
    final photo = CdnPath.url(CdnPath.productGallery, g is List ? g.map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).firstOrNull : null);
    final specs = rental
        ? [
            if (_clean(info['ram']).isNotEmpty) '${_clean(info['ram'])} RAM',
            if (_clean(info['storage']).isNotEmpty) '${_clean(info['storage'])} storage',
            for (final k in const ['printer_type', 'projector_type', 'port'])
              if (_clean(info[k]).isNotEmpty) _clean(info[k]),
          ].take(3).toList()
        : const <String>[];
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0A0B1220), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 92,
              height: 96,
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
              child: Stack(children: [
                Center(child: NetImg(photo, width: 76, height: 76, fit: BoxFit.contain, bg: AppColors.bg2)),
                if (rental) const Positioned(left: 6, top: 6, child: Tag('RENT', bg: AppColors.navy)),
              ]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (rental) Text('${_clean(info['brand'])} · ${_clean(info['category'])}', maxLines: 1, style: AppText.b(11, color: AppColors.muted, w: FontWeight.w600)),
                if (rental) const SizedBox(height: 2),
                Text(rental ? rentalTitle(info) : str(info['product_name']),
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(rental ? 14 : 13.5, color: AppColors.ink, w: rental ? FontWeight.w700 : FontWeight.w600, height: rental ? 19 : 18)),
                if (specs.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 5, runSpacing: 5, children: [
                    for (final s in specs)
                      Container(
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(6)),
                        child: Text(s, style: AppText.b(11, color: AppColors.ink3, w: FontWeight.w500)),
                      ),
                  ]),
                ],
                const SizedBox(height: 8),
                Wrap(spacing: 4, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.end, children: [
                  Text(inr(p.sellingPrice * q), style: AppText.h(16)),
                  if (rental) Text('/month', style: AppText.b(11.5, color: AppColors.ink3)),
                  if (rental && q > 1) Padding(padding: const EdgeInsets.only(left: 4), child: Text('${inr(p.sellingPrice)} × ${q.toInt()}', style: AppText.b(11, color: AppColors.muted))),
                  if (!rental && p.percent > 0) Text(inr(p.costPrice * q), style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough)),
                  if (!rental && p.percent > 0) Text('${p.percent}% off', style: AppText.b(11.5, color: AppColors.green, w: FontWeight.w700)),
                ]),
                if (qty != null) ...[const SizedBox(height: 8), qty!],
              ]),
            ),
            ?trailing,
          ]),
        ),
        if (footer != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
            child: footer,
          ),
      ]),
    );
  }
}

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool busy = false;

  /// Cart.addToCart(quantity) / removeFromCart (quantity 0).
  Future<void> _update(Map<String, dynamic> item, int quantity) async {
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(
            cartID: item['id'] ?? 0,
            masterProductID: item['master_product_id'] ?? 0,
            productID: item['product_id'] ?? 0,
            partnerID: item['partner_id'] ?? 0,
            rentalProductID: item['rental_product_id'] ?? 0,
            quantity: quantity,
          );
      if (mounted) toast(context, quantity == 0 ? 'Product removed from cart' : 'Product updated to cart');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message.isEmpty ? 'Unable to update the product. Please try again later!' : e.message, error: true);
    }
    ref.invalidate(cartProvider);
    if (mounted) setState(() => busy = false);
  }

  Widget _footer(Map<String, dynamic> it) {
    final q = toInt(it['quantity']);
    return Row(children: [
      _Qty(value: q, onMinus: busy ? null : () => _update(it, q - 1), onPlus: busy ? null : () => _update(it, q + 1)),
      const SizedBox(width: 8),
      Expanded(child: Text(q == 1 ? 'unit' : 'units', style: AppText.b(12, color: AppColors.ink3))),
      GestureDetector(
        onTap: busy ? null : () => _update(it, 0),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AppIcon('trash', size: 15, color: AppColors.red, stroke: 2),
            const SizedBox(width: 5),
            Text('Remove', style: AppText.b(12.5, color: AppColors.red, w: FontWeight.w600)),
          ]),
        ),
      ),
    ]);
  }

  Widget _group(String icon, String title, String note) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(10)),
            child: AppIcon(icon, size: 16, color: AppColors.orange, stroke: 2),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppText.h(16))),
          Text(note, style: AppText.b(12, color: AppColors.ink3)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final items = cart.value ?? const <Map<String, dynamic>>[];
    final rentals = items.where(_isRental).toList();
    final products = items.where((i) => !_isRental(i)).toList();
    final t = cartTotals(items);
    final units = items.fold<int>(0, (s, i) => s + toInt(i['quantity']));
    num gross(List<Map<String, dynamic>> l) => l.fold<num>(0, (s, i) => s + cartLinePrice(i).costPrice * toNum(i['quantity']));
    final rentUnits = rentals.fold<int>(0, (s, i) => s + toInt(i['quantity']));
    final total = t.subTotal - t.discount;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          _Header(sub: items.isEmpty ? (cart.isLoading ? 'Loading…' : 'No items yet') : '${items.length} item${items.length > 1 ? 's' : ''} · $units unit${units == 1 ? '' : 's'}'),
          Expanded(
            child: cart.isLoading && !cart.hasValue
                ? const Loading(message: 'Preparing your cart')
                : RefreshIndicator(
                    onRefresh: () => ref.refresh(cartProvider.future),
                    child: items.isEmpty
                        ? ListView(children: const [_Empty()])
                        : ListView(padding: const EdgeInsets.only(bottom: 20), children: [
                            if (rentals.isNotEmpty) ...[
                              _group('calendar', 'On rent', 'Monthly plans'),
                              for (final it in rentals) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: CartLine(item: it, footer: _footer(it))),
                              GestureDetector(
                                onTap: () => context.push('/rental'),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 16),
                                  height: 44,
                                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFCD9BD))),
                                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    const AppIcon('plus', size: 16, color: AppColors.orange, stroke: 2.4),
                                    const SizedBox(width: 6),
                                    Text('Rent another device', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                                  ]),
                                ),
                              ),
                            ],
                            if (products.isNotEmpty) ...[
                              _group('bag', 'Buying', '${products.length} item${products.length > 1 ? 's' : ''}'),
                              for (final it in products) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: CartLine(item: it, footer: _footer(it))),
                            ],
                            Container(
                              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(14)),
                              child: Row(children: [
                                const AppIcon('truck', size: 20, color: AppColors.orange, stroke: 2),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text.rich(TextSpan(style: AppText.b(12.5, color: AppColors.ink2, height: 17), children: [
                                    TextSpan(text: rentals.isNotEmpty ? 'Delivered & set up' : 'Delivered', style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w700)),
                                    const TextSpan(text: ' at the address you choose at checkout'),
                                  ])),
                                ),
                              ]),
                            ),
                            Container(
                              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(18)),
                              child: Column(children: [
                                if (rentals.isNotEmpty) KV('Rent per month ($rentUnits unit${rentUnits == 1 ? '' : 's'})', inr(gross(rentals))),
                                if (products.isNotEmpty) KV(rentals.isEmpty ? 'Sub total' : 'Products', inr(gross(products))),
                                KV('Discount', '- ${inr(t.discount)}', vColor: AppColors.green),
                                const Divider(height: 18),
                                Row(children: [Text('Total', style: AppText.h(16)), const Spacer(), Text(inr(total), style: AppText.h(16))]),
                              ]),
                            ),
                          ]),
                  ),
          ),
          if (items.isNotEmpty) PriceFoot(k: 'Total', v: inr(total), button: AppButton('Proceed to checkout', icon: 'arrow', onTap: busy ? null : () => context.push('/checkout'))),
        ]),
      ),
    );
  }
}

/// Orange header: back + "Your cart" + item / unit count.
class _Header extends StatelessWidget {
  const _Header({required this.sub});
  final String sub;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 16),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Row(children: [
          GestureDetector(
            onTap: () => context.canPop() ? context.pop() : context.go('/'),
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))]),
              child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Your cart', style: AppText.h(22, color: Colors.white, height: 27)),
              Text(sub, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
            ]),
          ),
        ]),
      );
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 56, 28, 24),
        child: Column(children: [
          Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
            child: const AppIcon('cart', size: 44, color: AppColors.orange),
          ),
          const SizedBox(height: 18),
          Text('Your cart is empty', style: AppText.h(20)),
          const SizedBox(height: 6),
          Text('Rent a laptop, desktop, printer or projector on a monthly plan — or shop products.',
              textAlign: TextAlign.center, style: AppText.b(13, color: AppColors.ink3, height: 19)),
          const SizedBox(height: 22),
          AppButton('Rent a device', leading: 'calendar', onTap: () => context.push('/rental')),
          const SizedBox(height: 10),
          AppButton('Shop products', kind: BtnKind.outline, leading: 'bag', onTap: () => context.push('/products')),
        ]),
      );
}

class _Qty extends StatelessWidget {
  const _Qty({required this.value, this.onMinus, this.onPlus});
  final int value;
  final VoidCallback? onMinus, onPlus;
  @override
  Widget build(BuildContext context) => Container(
        height: 32,
        decoration: BoxDecoration(border: Border.all(color: AppColors.line, width: 1.5), borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(visualDensity: VisualDensity.compact, onPressed: onMinus, icon: const AppIcon('minus', size: 15, color: AppColors.ink, stroke: 2.2)),
          Text('$value', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: onPlus, icon: const AppIcon('plus', size: 15, color: AppColors.ink, stroke: 2.2)),
        ]),
      );
}

class BillCard extends StatelessWidget {
  const BillCard({super.key, required this.subTotal, required this.discount, this.coupon = 0});
  final num subTotal, discount, coupon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          KV('Sub total', inr(subTotal)),
          KV('Discount', '- ${inr(discount)}', vColor: AppColors.green),
          if (coupon > 0) KV('Coupon', '- ${inr(coupon)}', vColor: AppColors.green),
          const Divider(height: 18),
          Row(children: [Text('Total', style: AppText.h(16)), const Spacer(), Text(inr(subTotal - discount - coupon), style: AppText.h(16))]),
        ]),
      );
}
