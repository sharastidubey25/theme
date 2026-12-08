import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../checkout/cart_screen.dart';
import '../shop/product_detail_screen.dart' show splitProductName;
import 'orders_common.dart';
import 'orders_screen.dart' show orderTone;

// ============================================================== Order detail — design-html/22-order-detail.html (generator: _generators/gen_order_detail.py)
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderNumber});
  final String orderNumber;
  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Map<String, dynamic>? o;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(apiProvider).getOrderDetail(orderNumber: widget.orderNumber);
      if (mounted) setState(() { o = r.map; error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.bg2,
          body: Column(children: [
            _Header(number: widget.orderNumber),
            Expanded(child: o == null ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading()) : _body(o!)),
          ]),
        ),
      );

  Widget _body(Map<String, dynamic> o) {
    final pay = o['order_payment_info'] is Map ? o['order_payment_info'] as Map : const {};
    final products = asList(o['order_products']);
    final st = '${o['payment_status'] ?? ''}';
    final placed = fromUnix(o['created_at']);
    final txn = str(o['razorpay_order_id'], '');
    return RefreshIndicator(
      color: AppColors.orange,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          // summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Dot(status: st, label: enumOrderStatus[st] ?? '-'),
              const SizedBox(height: 8),
              Text(inr(o['order_amount']), style: AppText.h(26, height: 32)),
              const SizedBox(height: 4),
              Text(
                [if (placed != null) 'Placed ${DateFormat('dd MMM yyyy, hh:mm a').format(placed)}', '${products.length} item${products.length == 1 ? '' : 's'}'].join(' · '),
                style: AppText.b(12.5, color: AppColors.muted),
              ),
            ]),
          ),
          if (products.isNotEmpty) ...[
            const _Label('ITEMS'),
            _Block([for (final it in products) _OrderItem(item: it)]),
          ],
          const _Label('PAYMENT'),
          _Block([
            _KV('Order type', enumOrderTypeStatus['${o['order_type'] ?? ''}'] ?? '-'),
            _KV('Payment mode', enumPaymentMethod['${pay['payment_method'] ?? ''}'] ?? '-'),
            if (txn.isNotEmpty) _KV('Transaction ID', txn, mono: true),
            _KV('Total paid', inr(o['order_amount']), bold: true),
          ]),
          InkWell(
            onTap: () => context.push('/support'),
            child: Container(
              margin: const EdgeInsets.only(top: 16),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Problem with this order?', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
                    Text('Returns, refunds or delivery', style: AppText.b(12.5, color: AppColors.muted)),
                  ]),
                ),
                Text('Chat with support ›', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Orange header: back, "Order details", order number (tap to copy), support.
class _Header extends StatelessWidget {
  const _Header({required this.number});
  final String number;
  Widget _circ(String icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: AppIcon(icon, size: icon == 'back' ? 20 : 19, color: AppColors.ink, stroke: icon == 'back' ? 2 : 1.9),
        ),
      );
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Row(children: [
          _circ('back', () => context.canPop() ? context.pop() : context.go('/orders')),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Order details', style: AppText.h(22, color: Colors.white, height: 27)),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: number));
                  toast(context, 'Order number copied');
                },
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('#$number', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                  const SizedBox(width: 5),
                  AppIcon('doc', size: 13, color: Colors.white.withValues(alpha: .88), stroke: 2),
                ]),
              ),
            ]),
          ),
          _circ('headset', () => context.push('/support')),
        ]),
      );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(text, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
      );
}

/// White block; rows get a thin divider inset by 16 from the left.
class _Block extends StatelessWidget {
  const _Block(this.rows);
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Column(children: [
          for (final (i, r) in rows.indexed)
            Container(
              margin: const EdgeInsets.only(left: 16),
              decoration: BoxDecoration(border: i > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
              child: r,
            ),
        ]),
      );
}

class _KV extends StatelessWidget {
  const _KV(this.k, this.v, {this.mono = false, this.bold = false});
  final String k, v;
  final bool mono, bold;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 13, 16, 13),
        child: Row(children: [
          Text(k, style: AppText.b(13.5, color: AppColors.ink3)),
          const SizedBox(width: 16),
          Expanded(
            child: SelectableText(
              v,
              textAlign: TextAlign.right,
              maxLines: 1,
              style: bold ? AppText.h(15) : mono ? AppText.mono(12.5) : AppText.b(13.5, color: AppColors.ink, w: FontWeight.w500),
            ),
          ),
        ]),
      );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.status, required this.label});
  final String status, label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: orderTone(status), shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600))),
      ]);
}

/// One line of the order: product / rental (with Track → history), repair payment, or AMC plan.
class _OrderItem extends StatefulWidget {
  const _OrderItem({required this.item});
  final Map<String, dynamic> item;
  @override
  State<_OrderItem> createState() => _OrderItemState();
}

class _OrderItemState extends State<_OrderItem> {
  bool more = false;

  Widget _tile(Widget child) => Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
        child: child,
      );

  Widget _row(Widget tile, List<Widget> body) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tile,
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: body)),
        ]),
      );

  Widget _title(String t) => Text(t, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600));
  Widget _sub(String t) => Padding(padding: const EdgeInsets.only(top: 4), child: Text(t, style: AppText.b(12, color: AppColors.muted)));
  Widget _price(Object? v) => Text(inr(v), style: AppText.h(14));

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    // AMC plan line
    if (toInt(it['service_call_id']) == 0 && toInt(it['product_id']) == 0 && toInt(it['rental_product_id']) == 0) {
      final a = jsonMap(it['order_product_amc_info']);
      return _row(_tile(const AppIcon('shield', size: 24, color: AppColors.ink3)), [
        _title('${str(a['plan_name'])} AMC plan'),
        _sub('${str(a['valid_for'])} months · ${str(a['free_service_calls'])} free visits · ${str(a['covered_device_units'])} devices'),
        const SizedBox(height: 4),
        _price(a['price']),
      ]);
    }
    // repair (service call) payment line
    if (toInt(it['service_call_id']) != 0) {
      final s = jsonMap(it['order_product_service_call_info']);
      return _row(_tile(const AppIcon('wrench', size: 24, color: AppColors.ink3)), [
        _title(str(s['task_title'])),
        _sub('Repair ticket #${str(s['service_call_number'])}'),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: _price(toNum(s['total_amount']) - toNum(s['total_discount']))),
          GestureDetector(
            onTap: () => context.push('/ticket?id=${s['service_call_number']}_${s['id']}'),
            child: Text('View ticket ›', style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700)),
          ),
        ]),
      ]);
    }
    // product / rental line
    final info = jsonMap(it['full_product_info']);
    final rental = toInt(it['rental_product_id']) != 0;
    final history = asList(it['order_product_status']);
    final st = '${it['status'] ?? ''}';
    final name = rental ? [str(info['brand'], ''), str(info['category'], '')].where((e) => e.isNotEmpty).join(' ') : splitProductName(info['product_name']).$1;
    return _row(
      _tile(rental
          ? Image.asset('assets/images/rent-laptop.jpg', width: 56, height: 56, fit: BoxFit.cover)
          : NetImg(firstImage(info), width: 46, height: 46, fit: BoxFit.contain, bg: AppColors.bg2)),
      [
        _title(name.isEmpty ? 'Order item' : name),
        if (rental && rentalSpecs(info).isNotEmpty) _sub(rentalSpecs(info).take(3).join(' · ')),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          _price(it['total_amount']),
          if (toNum(it['discount']) > 0) ...[
            const SizedBox(width: 6),
            Text(inr(toNum(it['total_amount']) + toNum(it['discount'])), style: AppText.b(12, color: AppColors.muted, deco: TextDecoration.lineThrough)),
          ],
          const SizedBox(width: 6),
          Text('· Qty ${str(it['quantity'], '1')}', style: AppText.b(12, color: AppColors.muted)),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(child: _Dot(status: st, label: enumOrderStatus[st] ?? str(st))),
          if (history.isNotEmpty)
            GestureDetector(
              onTap: () => setState(() => more = !more),
              child: Text(more ? 'Hide updates' : 'Track', style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700)),
            ),
        ]),
        if (more && history.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final (i, h) in history.indexed)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  width: 9,
                  child: Column(children: [
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                    ),
                    if (i < history.length - 1) Expanded(child: Container(width: 1.5, color: AppColors.orange)),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(enumOrderStatusDescription['${h['status'] ?? ''}'] ?? str(h['status']), style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w600)),
                      Text(date(h['updated_at']), style: AppText.b(11, color: AppColors.muted)),
                    ]),
                  ),
                ),
              ]),
            ),
        ],
      ],
    );
  }
}
