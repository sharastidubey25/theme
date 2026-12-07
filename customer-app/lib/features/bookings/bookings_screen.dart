import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';

/// RN ServiceTickets status filter.
const ticketStatuses = [
  ('pending', 'Pending'),
  ('in_progress', 'In Progress'),
  ('completed', 'Completed'),
  ('reopen_by_customer', 'Re-opened'),
  ('cancelled', 'Cancelled'),
];

/// Statuses where RN hid "Cancel Ticket".
bool canCancelTicket(Object? status) =>
    !const {'completed', 'payment_pending', 'cancelled_by_admin', 'cancelled_by_partner', 'cancelled_by_customer'}.contains('$status');

Color statusColor(Object? s) => enumStatusColor['$s'] ?? AppColors.ink3;

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key, this.initialStatus});
  final String? initialStatus;
  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  late String status = widget.initialStatus ?? 'pending';
  String branch = '';
  final items = <Map<String, dynamic>>[];
  Map<String, dynamic> counts = {};
  List<Map<String, dynamic>> branches = [];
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
    if (ref.read(isLoggedInProvider)) _init();
  }

  @override
  void didUpdateWidget(covariant TicketsScreen old) {
    super.didUpdateWidget(old);
    if (widget.initialStatus != null && widget.initialStatus != old.initialStatus) {
      status = widget.initialStatus!;
      _load(1);
    }
  }

  Future<void> _init() async {
    final u = ref.read(sessionProvider);
    if (u != null && !u.isIndividual) {
      try {
        final r = await ref.read(apiProvider).getAllCustomerBranch();
        branches = r.list;
      } catch (_) {}
    }
    await _load(1);
  }

  /// ServiceTickets.getAllServiceCalls: counts first, then the page.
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
      final c = await api.getAllServiceCallCounts(branchFilter: branch);
      counts = c.map;
      final r = await api.getAllServiceCalls(page: p, statusFilter: status, branchFilter: branch);
      final d = r.map;
      final list = asList(d['items']);
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(list);
        page = p;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { loading = more = false; error = e.message; });
    }
  }

  /// ServiceTickets.updateServiceCallStatus → cancelled_by_customer with a required comment.
  Future<void> _cancel(Map<String, dynamic> t) async {
    final c = await askComment(context, title: 'Cancel this ticket?', confirmLabel: 'Okay');
    if (c == null || !mounted) return;
    try {
      await ref.read(apiProvider).updateServiceCall(serviceCallID: t['id'], status: 'cancelled_by_customer', customerComments: c);
      if (!mounted) return;
      toast(context, 'Service Call status updated');
      _load(1);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  int? _count(String id) {
    final v = counts[id] ?? counts['${id}_count'] ?? counts['total_$id'];
    return v == null ? null : toInt(v);
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = ref.watch(isLoggedInProvider);
    ref.listen(isLoggedInProvider, (a, b) {
      if (b && !(a ?? false)) _init();
    });
    if (!loggedIn) {
      return const SignedOutView(icon: 'wrench', title: 'Your bookings live here', message: 'Log in to book repairs and track every service ticket.', from: '/bookings');
    }
    final individual = ref.watch(sessionProvider)?.isIndividual ?? true;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(children: [
              Expanded(child: Text('Bookings', style: AppText.h(24))),
              AppButton('Book repair', leading: 'plus', height: 40, expand: false, onTap: () => context.push('/book')),
            ]),
          ),
          if (!individual && branches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: SelectField<Map<String, dynamic>>(
                icon: 'office',
                items: [{'id': '', 'label': 'All branches'}, ...branches.map((b) => {'id': '${b['id']}', 'label': '${b['firm_name']} (${b['address']})'})],
                labelOf: (b) => '${b['label']}',
                valueOf: (b) => b['id'],
                value: branch,
                hint: 'Select Branch',
                onChanged: (b) {
                  branch = '${b['id']}';
                  _load(1);
                },
              ),
            ),
          SizedBox(
            height: 60,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              scrollDirection: Axis.horizontal,
              itemCount: ticketStatuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (id, label) = ticketStatuses[i];
                return PillChip(label, selected: status == id, count: _count(id), onTap: () {
                  if (status == id) return;
                  status = id;
                  _load(1);
                });
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(1),
              child: loading
                  ? const Loading(message: 'Getting your tickets')
                  : error != null
                      ? ListView(children: [ErrorRetry(message: error!, onRetry: () => _load(1))])
                      : items.isEmpty
                          ? ListView(children: [
                              EmptyState(
                                icon: 'wrench',
                                title: 'No ${ticketStatuses.firstWhere((s) => s.$1 == status).$2.toLowerCase()} tickets',
                                message: 'Book a repair and track it here.',
                                action: 'Book a repair',
                                onAction: () => context.push('/book'),
                              ),
                            ])
                          : ListView.separated(
                              controller: scroll,
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                              itemCount: items.length + (more ? 1 : 0),
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (_, i) => i >= items.length ? const Padding(padding: EdgeInsets.all(16), child: Loading()) : _TicketCard(t: items[i], onCancel: () => _cancel(items[i])),
                            ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.t, required this.onCancel});
  final Map<String, dynamic> t;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    final id = '${t['service_call_number']}_${t['id']}';
    final loc = '${t['address'] ?? ''}${(t['street'] ?? '').toString().isNotEmpty ? ', ${t['street']}' : ''}';
    return AppCard(
      onTap: () => context.push('/ticket?id=$id'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const AppIcon('wrench', size: 19, color: AppColors.orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(t['task_title']), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(str(t['service_call_number']), style: AppText.mono(11.5, color: AppColors.ink3)),
            ]),
          ),
          const SizedBox(width: 8),
          StatusChip(status(t['status']), color: statusColor(t['status'])),
        ]),
        const SizedBox(height: 10),
        const Divider(height: 1),
        const SizedBox(height: 6),
        KV('Requested on', dateTime(t['created_at'])),
        KV('Service provider', str(t['partner_full_name'], 'Not Assigned')),
        KV('Location', str(loc)),
        KV('Updated on', dateTime(t['updated_at'])),
        const SizedBox(height: 10),
        Row(children: [
          if (canCancelTicket(t['status'])) ...[
            Expanded(child: AppButton('Cancel ticket', kind: BtnKind.danger, height: 42, onTap: onCancel)),
            const SizedBox(width: 10),
          ],
          Expanded(child: AppButton('View ticket', kind: BtnKind.dark, height: 42, icon: 'arrow', onTap: () => context.push('/ticket?id=$id'))),
        ]),
      ]),
    );
  }
}
