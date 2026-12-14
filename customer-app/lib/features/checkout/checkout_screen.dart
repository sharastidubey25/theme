import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../rental/rental_list_screen.dart' show rentalTitle;
import 'payment_status_screen.dart';

final _checkoutAddressesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllCustomerAddress(statusFilter: 'active')).list);
final _checkoutBranchesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllCustomerBranch(statusFilter: 'active')).list);

typedef _Pick = ({Object id, String type});

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});
  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  _Pick? shipping, billing;
  bool sameAsShipping = true;
  bool busy = false;

  /// Checkout.createOrder — order items and totals built exactly like RN.
  Future<void> _pay(List<Map<String, dynamic>> cart, _Pick? ship) async {
    shipping = ship;
    final bill = sameAsShipping ? shipping : billing;
    if (shipping == null || bill == null) {
      return showAlert(context, title: 'Address Error', message: 'Please select shipping and billing address');
    }
    final t = cartTotals(cart);
    const couponDiscount = 0;
    final orderItems = <Map<String, dynamic>>[];
    for (final item in cart) {
      final sel = Map<String, dynamic>.from(selectedOffer(item))..remove('description');
      final info = Map<String, dynamic>.from(item['product_info'] is Map ? item['product_info'] as Map : {});
      for (final k in ['product_highlights', 'description', 'product_description', 'is_deleted', 'created_at', 'created_by', 'created_by_user_type', 'updated_at', 'updated_by', 'updated_by_user_type']) {
        info.remove(k);
      }
      final q = toNum(item['quantity']);
      orderItems.add({
        'id': item['id'],
        'customer_id': item['customer_id'],
        'master_product_id': item['master_product_id'],
        'product_id': item['product_id'],
        'partner_id': item['partner_id'],
        'rental_product_id': item['rental_product_id'],
        'quantity': item['quantity'],
        'duration': 1,
        'product_info': info,
        'selected_product_offer': sel,
        'unit_amount': sel['selling_price'],
        'total_amount': (toNum(sel['selling_price']) - toNum(sel['discount'])) * q,
        'discount': toNum(sel['discount']) * q,
        'amount_before_discount': toNum(sel['selling_price']) * q,
      });
    }
    setState(() => busy = true);
    final res = await payWithRazorpay(context, ref, {
      'orderType': 'e_commerce',
      'couponInfo': <String, Object>{},
      'discount': t.discount + couponDiscount,
      'amountBeforeDiscount': t.subTotal,
      'orderAmount': t.subTotal - (t.discount + couponDiscount),
      'orderItems': orderItems,
      'billingAddressID': bill.id,
      'shippingAddressID': shipping!.id,
      'shippingAddressType': shipping!.type,
      'billingAddressType': bill.type,
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (res != null) {
      // Snapshot what was ordered + where it goes before the cart is cleared (for the success screen).
      final ship = shipping!;
      final pool = ship.type == 'branch' ? ref.read(_checkoutBranchesProvider).valueOrNull : ref.read(_checkoutAddressesProvider).valueOrNull;
      final a = (pool ?? const <Map<String, dynamic>>[]).where((x) => '${x['id']}' == '${ship.id}').firstOrNull;
      final deliverTo = a == null
          ? null
          : (
              name: str(ship.type == 'branch' ? a['firm_name'] : a['full_name'], ''),
              line: [a['address'], a['city_name'], a['state_name']].map((v) => str(v, '')).where((v) => v.isNotEmpty).join(', ') +
                  (str(a['pincode'], '').isEmpty ? '' : ' ${str(a['pincode'], '')}'),
            );
      ref.invalidate(cartProvider);
      context.pushReplacement('/payment-status', extra: PaymentStatusArgs(kind: PaymentKind.order, body: res, items: List.of(cart), deliverTo: deliverTo));
    }
  }

  /// Address / branch radio card: name (+ Default), address lines, phone.
  Widget _option(_Pick p, Map<String, dynamic> a, bool selected, ValueChanged<_Pick> onPick) {
    final branch = p.type == 'branch';
    final name = branch ? str(a['firm_name'], '') : str(a['full_name'], '');
    final place = [a['city_name'], a['state_name']].map((v) => str(v, '')).where((v) => v.isNotEmpty).join(', ');
    final line2 = [place, str(a['pincode'], '')].where((v) => v.isNotEmpty).join(' ');
    final phone = str(a['mobile'], '');
    return GestureDetector(
      onTap: () => onPick(p),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orangeSoft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: selected ? const Color(0xFFFCD9BD) : AppColors.line)),
            child: AppIcon(branch ? 'office' : 'pin', size: 18, color: selected ? AppColors.orange : AppColors.ink3, stroke: 2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(name.isEmpty ? (branch ? 'Branch' : 'Address') : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700))),
                if ('${a['is_default']}' == '1') ...[const SizedBox(width: 6), const Tag('Default', bg: AppColors.ink)],
              ]),
              const SizedBox(height: 1),
              Text(str(a['address'], ''), style: AppText.b(12.5, color: AppColors.ink2, height: 17)),
              if (line2.isNotEmpty) Text(line2, style: AppText.b(12.5, color: AppColors.ink2, height: 17)),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(children: [
                  const AppIcon('phone', size: 12, color: AppColors.muted, stroke: 2),
                  const SizedBox(width: 4),
                  Text(phone, style: AppText.b(11.5, color: AppColors.ink3)),
                ]),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(top: 6), child: RadioDot(selected)),
        ]),
      ),
    );
  }

  List<(_Pick, Map<String, dynamic>)> _options(List<Map<String, dynamic>> addresses, List<Map<String, dynamic>> branches, bool individual) => [
        if (!individual) for (final b in branches) ((id: b['id'] as Object, type: 'branch'), b),
        for (final a in addresses) ((id: a['id'] as Object, type: 'address'), a),
      ];

  Widget _picker(_Pick? value, ValueChanged<_Pick> onPick, List<(_Pick, Map<String, dynamic>)> options, bool individual) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (options.isEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('No saved address yet.', style: AppText.b(13, color: AppColors.muted))),
          for (final (p, a) in options) _option(p, a, value?.id == p.id && value?.type == p.type, onPick),
          Row(children: [
            Expanded(
              child: _AddButton('Add new address', () async {
                await context.push('/checkout/address?type=address');
                ref.invalidate(_checkoutAddressesProvider);
              }),
            ),
            if (!individual) ...[
              const SizedBox(width: 10),
              Expanded(
                child: _AddButton('Add new branch', () async {
                  await context.push('/checkout/address?type=branch');
                  ref.invalidate(_checkoutBranchesProvider);
                }),
              ),
            ],
          ]),
        ]),
      );

  Widget _section(int n, String title, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Row(children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
            child: Text('$n', style: AppText.b(12, color: Colors.white, w: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: AppText.h(16))),
          if (action != null) LinkText(action, onTap: onAction),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final addresses = ref.watch(_checkoutAddressesProvider).valueOrNull ?? const [];
    final branches = ref.watch(_checkoutBranchesProvider).valueOrNull ?? const [];
    final individual = ref.watch(sessionProvider)?.isIndividual ?? true;
    final t = cartTotals(cart);
    final options = _options(addresses, branches, individual);
    // Pre-select the default address (else the only one) until the user picks.
    final fallback = options.where((o) => '${o.$2['is_default']}' == '1').firstOrNull ?? (options.length == 1 ? options.first : null);
    final ship = shipping ?? fallback?.$1;
    bool isRental(Map i) => toInt(i['rental_product_id']) > 0;
    final rentals = cart.where(isRental).toList();
    final products = cart.where((i) => !isRental(i)).toList();
    num gross(List<Map<String, dynamic>> l) => l.fold<num>(0, (s, i) => s + cartLinePrice(i).costPrice * toNum(i['quantity']));
    final units = cart.fold<int>(0, (s, i) => s + toInt(i['quantity']));
    final rentUnits = rentals.fold<int>(0, (s, i) => s + toInt(i['quantity']));
    final toPay = t.subTotal - t.discount;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          _Header(sub: cart.isEmpty ? 'No items' : '${cart.length} item${cart.length > 1 ? 's' : ''} · $units unit${units == 1 ? '' : 's'}'),
          Expanded(
            child: cart.isEmpty
                ? const EmptyState(icon: 'cart', title: 'Your cart is empty')
                : ListView(padding: const EdgeInsets.only(bottom: 20), children: [
                    _section(1, 'Deliver to'),
                    _picker(ship, (p) => setState(() => shipping = p), options, individual),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: CheckBoxRow(
                        value: sameAsShipping,
                        onChanged: (v) => setState(() => sameAsShipping = v),
                        child: Text('Billing address same as delivery', style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w500)),
                      ),
                    ),
                    if (!sameAsShipping) ...[
                      Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Text('Billing address', style: AppText.h(15))),
                      _picker(billing, (p) => setState(() => billing = p), options, individual),
                    ],
                    _section(2, products.isEmpty ? 'Rental summary' : 'Order summary', action: 'Edit', onAction: () => context.canPop() ? context.pop() : context.push('/cart')),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                      child: Column(children: [
                        for (final (i, it) in [...rentals, ...products].indexed) _SummaryRow(item: it, divider: i > 0),
                        if (rentals.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: const BoxDecoration(color: AppColors.orangeSoft, border: Border(top: BorderSide(color: AppColors.line))),
                            child: Row(children: [
                              const AppIcon('calendar', size: 16, color: AppColors.orange, stroke: 2),
                              const SizedBox(width: 8),
                              Text.rich(TextSpan(style: AppText.b(12.5, color: AppColors.ink2), children: [
                                const TextSpan(text: 'Rental period '),
                                TextSpan(text: '1 month', style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w700)),
                                const TextSpan(text: ' per unit'),
                              ])),
                            ]),
                          ),
                      ]),
                    ),
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(18)),
                      child: Column(children: [
                        if (rentals.isNotEmpty) KV('Rent for 1 month ($rentUnits unit${rentUnits == 1 ? '' : 's'})', inr(gross(rentals))),
                        if (products.isNotEmpty) KV(rentals.isEmpty ? 'Sub total' : 'Products', inr(gross(products))),
                        KV('Discount', '- ${inr(t.discount)}', vColor: AppColors.green),
                        const Divider(height: 18),
                        Row(children: [Text('To pay', style: AppText.h(16)), const Spacer(), Text(inr(toPay), style: AppText.h(16))]),
                      ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Row(children: [
                        const AppIcon('lock', size: 14, color: AppColors.green, stroke: 2),
                        const SizedBox(width: 6),
                        Text('Secure payment by Razorpay', style: AppText.b(12, color: AppColors.ink3)),
                      ]),
                    ),
                  ]),
          ),
          if (cart.isNotEmpty) PriceFoot(k: 'To pay', v: inr(toPay), button: AppButton('Pay securely', leading: 'lock', loading: busy, onTap: () => _pay(cart, ship))),
        ]),
      ),
    );
  }
}

/// Orange header: back, "Checkout", item / unit count, steps Cart ✓ · Checkout · Payment.
class _Header extends StatelessWidget {
  const _Header({required this.sub});
  final String sub;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 16),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Column(children: [
          Row(children: [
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
                Text('Checkout', style: AppText.h(22, color: Colors.white, height: 27)),
                Text(sub, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: .35)),
            ),
            child: Row(children: [
              for (final (i, label) in const ['Cart', 'Checkout', 'Payment'].indexed) ...[
                if (i > 0) Expanded(child: Container(height: 1.5, margin: const EdgeInsets.symmetric(horizontal: 8), color: Colors.white.withValues(alpha: .5))),
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i < 2 ? Colors.white : null,
                    shape: BoxShape.circle,
                    border: Border.all(color: i < 2 ? Colors.white : Colors.white.withValues(alpha: .7), width: 1.5),
                  ),
                  child: i == 0
                      ? const AppIcon('check', size: 11, color: AppColors.orange, stroke: 3)
                      : Text('${i + 1}', style: AppText.b(10.5, color: i == 1 ? AppColors.orange : Colors.white, w: FontWeight.w800)),
                ),
                const SizedBox(width: 6),
                Text(label, style: AppText.b(12, color: i == 1 ? Colors.white : Colors.white.withValues(alpha: .8), w: i == 1 ? FontWeight.w700 : FontWeight.w600)),
              ],
            ]),
          ),
        ]),
      );
}

class _AddButton extends StatelessWidget {
  const _AddButton(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFCD9BD))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const AppIcon('plus', size: 16, color: AppColors.orange, stroke: 2.4),
            const SizedBox(width: 6),
            Text(label, style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
          ]),
        ),
      );
}

/// Compact summary row: photo, title, "brand · category · n units" (rental) or "Qty n", price (/month for rentals).
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.item, required this.divider});
  final Map<String, dynamic> item;
  final bool divider;
  @override
  Widget build(BuildContext context) {
    final info = item['product_info'] is Map ? Map<String, dynamic>.from(item['product_info'] as Map) : <String, dynamic>{};
    final rental = toInt(item['rental_product_id']) > 0;
    final q = toInt(item['quantity']);
    final p = cartLinePrice(item);
    final g = info['product_gallery'];
    final photo = CdnPath.url(CdnPath.productGallery, g is List ? g.map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).firstOrNull : null);
    final units = '$q unit${q == 1 ? '' : 's'}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
          child: NetImg(photo, width: 42, height: 42, fit: BoxFit.contain, bg: AppColors.bg2),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rental ? rentalTitle(info) : str(info['product_name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(rental ? '${str(info['brand'], '').trim()} · ${str(info['category'], '')} · $units' : 'Qty $q',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11.5, color: AppColors.ink3)),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(inr(p.sellingPrice * q), style: AppText.h(14)),
          if (rental) Text('/month', style: AppText.b(10.5, color: AppColors.ink3)),
        ]),
      ]),
    );
  }
}
