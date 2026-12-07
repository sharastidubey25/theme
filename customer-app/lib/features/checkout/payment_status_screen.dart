import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../rental/rental_list_screen.dart' show rentalTitle;

// Payment status — design-html/16-rent-order-success.html (generator: _generators/gen_rent_success.py):
// green (success) / amber (pending, failed) hero, order card, ordered items (rentals /month), deliver-to,
// "What happens next" for placed orders, View order + Back to home, help line.

enum PaymentKind { order, amc, wallet, service }

class PaymentStatusArgs {
  const PaymentStatusArgs({required this.kind, required this.body, this.items = const [], this.deliverTo});
  final PaymentKind kind;

  /// verify-order-status response (RN `postParams`); the Razorpay order is in `data`.
  final Map<String, dynamic> body;

  /// Cart lines that were ordered (checkout only; the cart is cleared after paying).
  final List<Map<String, dynamic>> items;

  /// Delivery address picked at checkout.
  final ({String name, String line})? deliverTo;
}

/// Port of OrderStatus / AMCBookingStatus / WalletPaymentStatus / ServicePaymentStatus.
class PaymentStatusScreen extends StatelessWidget {
  const PaymentStatusScreen({super.key, required this.args});
  final PaymentStatusArgs args;

  @override
  Widget build(BuildContext context) {
    final o = args.body['data'] is Map ? Map<String, dynamic>.from(args.body['data'] as Map) : <String, dynamic>{};
    final ps = '${o['payment_status'] ?? ''}';
    final ok = ps == 'success';
    final failed = ps == 'failed' || ps == 'cancelled';
    final notes = o['notes'] is Map ? o['notes'] as Map : const {};
    final orderNo = '${notes['orderNumber'] ?? ''}';
    final wallet = args.kind == PaymentKind.wallet;
    final order = args.kind == PaymentKind.order;
    final amount = toNum(o['amount']) / 100;
    final rentals = args.items.where((i) => toInt(i['rental_product_id']) > 0).toList();
    final allRent = args.items.isNotEmpty && rentals.length == args.items.length;
    final (cta, route) = switch (args.kind) {
      PaymentKind.wallet => ('Go to wallet', '/wallet'),
      PaymentKind.order || PaymentKind.amc => ('View order', '/order?number=$orderNo'),
      PaymentKind.service => ('Back to ticket', ''),
    };
    final title = ok
        ? (wallet ? 'Money added!' : (args.kind == PaymentKind.service ? 'Payment received!' : 'Order placed!'))
        : (failed ? 'Payment failed' : 'Payment pending');
    final sub = ok
        ? (wallet
            ? 'Your wallet balance has been updated.'
            : order
                ? 'Your ${allRent ? 'rental ' : ''}order is confirmed. Track it any time from My orders.'
                : 'Thank you — your payment went through.')
        : (wallet ? 'We haven\'t received the payment yet. Check your wallet again in a little while.' : 'We haven\'t received the payment yet. Your order is saved — check its status in My orders.');
    final tone = ok ? AppColors.green : (failed ? AppColors.red : AppColors.amber);
    final soft = ok ? AppColors.greenSoft : (failed ? AppColors.redSoft : AppColors.amberSoft);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: ListView(padding: EdgeInsets.zero, children: [
          // hero
          Container(
            padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 18, 24, 26),
            decoration: BoxDecoration(gradient: LinearGradient(colors: [soft, Colors.white], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
            child: Column(children: [
              Container(
                width: 112,
                height: 112,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: soft, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 8)),
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
                  child: AppIcon(ok ? 'check' : (failed ? 'x' : 'clock'), size: 36, color: Colors.white, stroke: 3),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: AppText.h(24, height: 30)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(sub, textAlign: TextAlign.center, style: AppText.b(13.5, color: AppColors.ink3, height: 19)),
              ),
              if (ok && amount > 0) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const AppIcon('lock', size: 14, color: AppColors.green, stroke: 2),
                    const SizedBox(width: 6),
                    Text('Paid ', style: AppText.b(13, color: AppColors.ink3)),
                    Text(inr(amount), style: AppText.h(15)),
                  ]),
                ),
              ],
            ]),
          ),
          // order card
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
            child: Column(children: [
              for (final (i, row) in <(String, Widget)>[
                if (!wallet && orderNo.isNotEmpty)
                  (
                    'Order number',
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(orderNo, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w700)),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: orderNo));
                          toast(context, 'Order number copied');
                        },
                        child: Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(7)),
                          child: const AppIcon('doc', size: 13, color: AppColors.orange, stroke: 2),
                        ),
                      ),
                    ]),
                  ),
                (wallet ? 'Added at' : 'Placed at', _v(dateTime(o['created_at']))),
                if (!ok || wallet) ('Amount', _v(inr(amount))),
                ('Payment', _v(enumPaymentStatus[ps] ?? str(ps), color: enumPaymentStatusColor[ps] ?? tone)),
                if (ok) ('Transaction ID', _v(str(o['id']))),
              ].indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(border: i > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                  child: Row(children: [
                    Text(row.$1, style: AppText.b(13, color: AppColors.ink3)),
                    const SizedBox(width: 10),
                    Expanded(child: Align(alignment: Alignment.centerRight, child: row.$2)),
                  ]),
                ),
            ]),
          ),
          if (!ok && !wallet)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(14)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const AppIcon('info', size: 18, color: AppColors.amber, stroke: 2),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('If money was deducted from your account, it will show up on the order once the bank confirms it.',
                      style: AppText.b(12.5, color: AppColors.ink2, height: 18)),
                ),
              ]),
            ),
          // ordered items
          if (ok && args.items.isNotEmpty) ...[
            _Section(allRent ? 'On rent' : 'Items', note: rentals.isNotEmpty ? 'Rental period 1 month' : '${args.items.length} item${args.items.length > 1 ? 's' : ''}'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
              child: Column(children: [for (final (i, it) in [...rentals, ...args.items.where((x) => !rentals.contains(x))].indexed) _ItemRow(item: it, divider: i > 0)]),
            ),
          ],
          if (ok && args.deliverTo != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(16)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const AppIcon('pin', size: 18, color: AppColors.orange, stroke: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('DELIVER TO', style: AppText.b(11, color: AppColors.muted, w: FontWeight.w600)),
                    if (args.deliverTo!.name.isNotEmpty) Text(args.deliverTo!.name, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700)),
                    Text(args.deliverTo!.line, style: AppText.b(12.5, color: AppColors.ink2, height: 17)),
                  ]),
                ),
              ]),
            ),
          // what happens next
          if (ok && order) ...[
            const _Section('What happens next'),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
              child: Column(children: [
                _Step('Order placed', time(o['created_at']), done: true, last: false),
                const _Step('Order accepted', 'We confirm stock & your address', done: false, last: false),
                _Step(rentals.isNotEmpty ? 'Delivered & set up' : 'Delivered', 'At your delivery address', done: false, last: true),
              ]),
            ),
          ],
          // actions
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
            child: Column(children: [
              AppButton(cta, icon: 'arrow', onTap: () {
                if (route.isEmpty) {
                  context.pop();
                } else {
                  context.go('/');
                  context.push(route);
                }
              }),
              const SizedBox(height: 10),
              AppButton('Back to home', kind: BtnKind.ghost, height: 50, onTap: () => context.go('/')),
            ]),
          ),
          GestureDetector(
            onTap: () {
              context.go('/');
              context.push('/support');
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const AppIcon('headset', size: 15, color: AppColors.ink3, stroke: 2),
                const SizedBox(width: 6),
                Flexible(child: Text(ok ? (rentals.isNotEmpty ? 'Questions about your rental? ' : 'Questions about your order? ') : 'Need help with a payment? ', style: AppText.b(12.5, color: AppColors.ink3))),
                Text('Get help', style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  static Widget _v(String s, {Color? color}) =>
      Text(s, textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: color ?? AppColors.ink, w: FontWeight.w600));

  /// "11:42 AM" today, else the full date-time.
  static String time(Object? at) {
    final d = DateTime.tryParse('${at ?? ''}')?.toLocal();
    if (d == null) return dateTime(at);
    final n = DateTime.now();
    if (d.year != n.year || d.month != n.month || d.day != n.day) return dateTime(at);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return 'Today, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, {this.note});
  final String title;
  final String? note;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: AppText.h(16))),
          if (note != null) Text(note!, style: AppText.b(12, color: AppColors.ink3)),
        ]),
      );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.divider});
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
            Text(rental ? '${str(info['brand'], '').trim()} · ${str(info['category'], '')} · $q unit${q == 1 ? '' : 's'}' : 'Qty $q',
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

class _Step extends StatelessWidget {
  const _Step(this.title, this.sub, {required this.done, required this.last});
  final String title, sub;
  final bool done, last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 22,
            child: Column(children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? AppColors.green : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: done ? AppColors.green : AppColors.line, width: 2),
                ),
                child: done ? const AppIcon('check', size: 12, color: Colors.white, stroke: 3) : null,
              ),
              if (!last) Expanded(child: Container(width: 2, constraints: const BoxConstraints(minHeight: 22), color: AppColors.line)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.b(13.5, color: done ? AppColors.ink : AppColors.ink3, w: done ? FontWeight.w700 : FontWeight.w600)),
                const SizedBox(height: 2),
                Text(sub, style: AppText.b(12, color: AppColors.muted)),
              ]),
            ),
          ),
        ]),
      );
}
