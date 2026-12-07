
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import 'orders_common.dart';

// ============================================================== Orders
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
  Widget build(BuildContext context) => PageFrame(
        title: 'Orders',
        header: SizedBox(
          height: 60,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            scrollDirection: Axis.horizontal,
            itemCount: _orderStatuses.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final (id, l) = _orderStatuses[i];
              final c = counts[id];
              return PillChip(l, selected: status == id, count: c == null ? null : toInt(c), onTap: () {
                status = id;
                _load(1);
              });
            },
          ),
        ),
        body: loading
            ? const Loading()
            : error != null
                ? ErrorRetry(message: error!, onRetry: () => _load(1))
                : RefreshIndicator(
                    onRefresh: () => _load(1),
                    child: items.isEmpty
                        ? ListView(children: const [EmptyState(icon: 'bag', title: 'No orders here', message: 'Orders you place will appear here.')])
                        : ListView.separated(
                            controller: scroll,
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                            itemCount: items.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final o = items[i];
                              final products = asList(o['order_products']);
                              return AppCard(
                                onTap: () => context.push('/order?number=${o['order_number']}'),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    Expanded(child: Text(str(o['order_number']), style: AppText.mono(13))),
                                    StatusChip(enumOrderStatus['${o['payment_status'] ?? ''}'] ?? '-', color: enumOrderStatusColor['${o['payment_status']}'] ?? AppColors.ink3),
                                  ]),
                                  const SizedBox(height: 8),
                                  for (final p in products.take(3))
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Row(children: [
                                        if (toInt(p['rental_product_id']) == 0 && jsonMap(p['full_product_info']).isNotEmpty) ...[
                                          NetImg(firstImage(jsonMap(p['full_product_info'])), width: 36, height: 36, radius: 8, fit: BoxFit.contain),
                                          const SizedBox(width: 8),
                                        ],
                                        Expanded(
                                          child: Text(
                                            str(jsonMap(p['full_product_info'])['product_name'], enumOrderTypeStatus['${o['order_type']}'] ?? 'Order item'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppText.b(13, color: AppColors.ink2),
                                          ),
                                        ),
                                      ]),
                                    ),
                                  const Divider(height: 14),
                                  KV('Placed on', dateTime(o['created_at'])),
                                  KV('Order type', enumOrderTypeStatus['${o['order_type'] ?? ''}'] ?? '-', vColor: enumOrderTypeStatusColor['${o['order_type']}']),
                                  KV('Payment mode', enumPaymentMethod['${o['payment_method'] ?? ''}'] ?? '-'),
                                  KV('Total', inr(o['order_amount']), bold: true),
                                  const SizedBox(height: 8),
                                  AppButton('Track order', kind: BtnKind.dark, height: 40, icon: 'arrow', onTap: () => context.push('/order?number=${o['order_number']}')),
                                ]),
                              );
                            },
                          ),
                  ),
      );
}
