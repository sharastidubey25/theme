
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import '../checkout/cart_screen.dart';
import 'orders_common.dart';

// ============================================================== Order detail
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
  Widget build(BuildContext context) => PageFrame(
        title: 'Order detail',
        subtitle: widget.orderNumber,
        body: o == null ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading()) : _body(o!),
      );

  Widget _body(Map<String, dynamic> o) {
    final pay = o['order_payment_info'] is Map ? o['order_payment_info'] as Map : const {};
    final products = asList(o['order_products']);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        AppCard(
          child: Column(children: [
            KV('Order number', str(o['order_number'])),
            KV('Placed on', dateTime(o['created_at'])),
            KV('Order type', enumOrderTypeStatus['${o['order_type'] ?? ''}'] ?? '-'),
            KV('Payment mode', enumPaymentMethod['${pay['payment_method'] ?? ''}'] ?? '-'),
            KV('Transaction ID', str(o['razorpay_order_id'])),
            KV('Order status', enumOrderStatus['${o['payment_status'] ?? ''}'] ?? '-', vColor: enumOrderStatusColor['${o['payment_status']}']),
            const Divider(height: 18),
            KV('Total', inr(o['order_amount']), bold: true),
          ]),
        ),
        const FieldLabel('Order items', top: 20),
        for (final it in products) ...[_OrderItem(item: it), const SizedBox(height: 10)],
      ]),
    );
  }
}

class _OrderItem extends StatefulWidget {
  const _OrderItem({required this.item});
  final Map<String, dynamic> item;
  @override
  State<_OrderItem> createState() => _OrderItemState();
}

class _OrderItemState extends State<_OrderItem> {
  bool more = false;
  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    // AMC plan line
    if (toInt(it['service_call_id']) == 0 && toInt(it['product_id']) == 0 && toInt(it['rental_product_id']) == 0) {
      final a = jsonMap(it['order_product_amc_info']);
      return AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${str(a['plan_name'])} AMC plan', style: AppText.h(15)),
          KV('Price', inr(a['price'])),
          KV('Valid for', '${str(a['valid_for'])} month(s)'),
          KV('Free service calls', str(a['free_service_calls'])),
          KV('Devices covered', str(a['covered_device_units'])),
        ]),
      );
    }
    // Service-call payment line
    if (toInt(it['service_call_id']) != 0) {
      final s = jsonMap(it['order_product_service_call_info']);
      return AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(str(s['task_title']), style: AppText.h(15)),
          KV('Ticket', str(s['service_call_number'])),
          KV('Amount', inr(toNum(s['total_amount']) - toNum(s['total_discount']))),
          KV('Updated', dateTime(s['updated_at'])),
          const SizedBox(height: 8),
          AppButton('View service details', kind: BtnKind.outline, height: 40, onTap: () => context.push('/ticket?id=${s['service_call_number']}_${s['id']}')),
        ]),
      );
    }
    final info = jsonMap(it['full_product_info']);
    final rental = toInt(it['rental_product_id']) != 0;
    final timeline = asList(it['order_product_status']);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          rental
              ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/images/rent-laptop.jpg', width: 64, height: 64, fit: BoxFit.cover))
              : NetImg(firstImage(info), width: 64, height: 64, radius: 12, fit: BoxFit.contain),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rental ? '${str(info['brand'])} - ${str(info['category'])}' : str(info['product_name']), maxLines: 2, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
              if (rental && rentalSpecs(info).isNotEmpty) Text(rentalSpecs(info).join(' · '), style: AppText.b(11.5, color: AppColors.ink3)),
              const SizedBox(height: 4),
              Wrap(spacing: 6, children: [
                if (toNum(it['discount']) > 0) Text(inr(toNum(it['total_amount']) + toNum(it['discount'])), style: AppText.b(12, color: AppColors.muted, deco: TextDecoration.lineThrough)),
                Text(inr(it['total_amount']), style: AppText.h(14)),
                Text('· Qty ${str(it['quantity'], '1')}', style: AppText.b(12, color: AppColors.ink3)),
              ]),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          StatusChip(enumOrderStatus['${it['status'] ?? ''}'] ?? str(it['status']), color: enumOrderStatusColor['${it['status']}'] ?? AppColors.ink3),
          const Spacer(),
          Text('Updated ${dateTime(it['updated_at'])}', style: AppText.b(11.5, color: AppColors.muted)),
        ]),
        if (timeline.isNotEmpty) ...[
          const SizedBox(height: 6),
          LinkText(more ? 'View less' : 'View more', size: 12.5, onTap: () => setState(() => more = !more)),
          if (more)
            for (final s in timeline)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(margin: const EdgeInsets.only(top: 5), width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(enumOrderStatusDescription['${s['status'] ?? ''}'] ?? str(s['status']), style: AppText.b(12.5, color: AppColors.ink2)),
                      Text(date(s['updated_at']), style: AppText.b(11, color: AppColors.muted)),
                    ]),
                  ),
                ]),
              ),
        ],
      ]),
    );
  }
}
