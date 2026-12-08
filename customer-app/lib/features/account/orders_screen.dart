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
import '../../shared/widgets/kit.dart';
import '../shop/product_detail_screen.dart' show splitProductName;
import 'orders_common.dart';

// ============================================================== Orders — design-html/21-orders.html (generator: _generators/gen_orders.py)
const _orderStatuses = [('pending', 'Pending'), ('in_progress', 'In Progress'), ('completed', 'Completed'), ('cancelled', 'Cancelled'), ('returned', 'Returned')];

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});
  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String status = 'pending';
  Map<String, dynamic> counts = {};
  final items = <Map<String, dynamic>>[];
  int page = 1;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 300 && hasNext && !more) _load(page + 1);
    });
    _load(1);
  }

  /// Orders.getAllOrders: order-count, then all-orders.
  Future<void> _load(int p) async {
    setState(() {
      if (p == 1) {
        loading = true;
        error = null;
      } else {
        more = true;
      }
    });
    final api = ref.read(apiProvider);
    try {
      counts = (await api.getAllOrdersCount()).map;
      final d = (await api.getAllOrders(page: p, statusFilter: status)).map;
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        page = p;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          // orange header
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, top + 6, 16, 18),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Row(children: [
              GestureDetector(
                onTap: () => context.canPop() ? context.pop() : context.go('/account'),
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('My orders', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Purchases, rentals & AMC plans', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
            ]),
          ),
          // status tabs
          Container(
            height: 46,
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              for (final (id, l) in _orderStatuses)
                InkWell(
                  onTap: () {
                    if (status == id) return;
                    status = id;
                    _load(1);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: status == id ? AppColors.orange : Colors.transparent, width: 2.5))),
                    child: Row(children: [
                      Text(l, style: AppText.b(13, color: status == id ? AppColors.orange : AppColors.ink3, w: status == id ? FontWeight.w700 : FontWeight.w600)),
                      if (counts[id] != null) ...[
                        const SizedBox(width: 5),
                        Text('${toInt(counts[id])}', style: AppText.b(11.5, color: status == id ? AppColors.orange : AppColors.muted, w: FontWeight.w600)),
                      ],
                    ]),
                  ),
                ),
            ]),
          ),
          Expanded(
            child: loading
                ? const Loading()
                : error != null
                    ? ErrorRetry(message: error!, onRetry: () => _load(1))
                    : RefreshIndicator(
                        color: AppColors.orange,
                        onRefresh: () => _load(1),
                        child: ListView(controller: scroll, physics: const AlwaysScrollableScrollPhysics(), padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
                          if (items.isEmpty)
                            const SizedBox(height: 320, child: EmptyState(icon: 'bag', title: 'No orders here', message: 'Orders you place will appear here.'))
                          else
                            for (final o in items) _OrderCard(o: o),
                          if (more) const Padding(padding: EdgeInsets.all(16), child: Loading()),
                          GestureDetector(
                            onTap: () => context.push('/support'),
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('Problem with an order?', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
                                    Text('Returns, refunds or delivery', style: AppText.b(12.5, color: AppColors.muted)),
                                  ]),
                                ),
                                Text('Chat with support ›', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                              ]),
                            ),
                          ),
                        ]),
                      ),
          ),
        ]),
      ),
    );
  }
}

/// Status dot colour: red cancelled, green done, amber requests/returns, orange otherwise (no blue).
Color orderTone(String s) {
  if (s == 'cancelled') return AppColors.red;
  if (const {'delivered', 'refunded', 'completed', 'exchanged'}.contains(s)) return AppColors.green;
  if (s.contains('requested') || s.contains('initiated') || s == 'returned') return AppColors.amber;
  return AppColors.orange;
}

/// Clean order card: dot + status · date, photo + first item / +N more / #number, divider, total + View order.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.o});
  final Map<String, dynamic> o;
  @override
  Widget build(BuildContext context) {
    final products = asList(o['order_products']);
    final type = '${o['order_type'] ?? ''}';
    final info = products.isEmpty ? <String, dynamic>{} : jsonMap(products.first['full_product_info']);
    final hasPhoto = products.isNotEmpty && toInt(products.first['rental_product_id']) == 0 && info.isNotEmpty;
    final name = str(info['product_name'], '').isNotEmpty ? splitProductName(info['product_name']).$1 : (enumOrderTypeStatus[type] ?? 'Order');
    final st = '${o['payment_status'] ?? ''}';
    final day = fromUnix(o['created_at']);
    final extra = products.length - 1;
    void open() => context.push('/order?number=${o['order_number']}');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 12),
              Row(children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(color: orderTone(st), shape: BoxShape.circle)),
                const SizedBox(width: 7),
                Expanded(child: Text(enumOrderStatus[st] ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600))),
                if (day != null) Text(DateFormat('dd MMM').format(day), style: AppText.b(12, color: AppColors.muted)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
                  child: hasPhoto
                      ? NetImg(firstImage(info), width: 52, height: 52, fit: BoxFit.contain, bg: AppColors.bg2)
                      : AppIcon(type == 'amc_plan' ? 'shield' : type == 'service_call' ? 'wrench' : 'bag', size: 26, color: AppColors.ink3),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w600)),
                    if (extra > 0) ...[
                      const SizedBox(height: 3),
                      Text('+$extra more item${extra > 1 ? 's' : ''}', style: AppText.b(12, color: AppColors.muted)),
                    ],
                    const SizedBox(height: 3),
                    Text('#${str(o['order_number'])}', style: AppText.b(12, color: AppColors.muted)),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(0, 11, 0, 12),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
                child: Row(children: [
                  Expanded(child: Text(inr(o['order_amount'], decimals: false), style: AppText.h(15.5))),
                  Text('View order ›', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
