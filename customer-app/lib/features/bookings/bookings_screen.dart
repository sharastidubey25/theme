import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';

// My repairs — design-html/18-my-repairs.html (generator: _generators/gen_repairs.py).

/// RN ServiceTickets status filter.
const ticketStatuses = [
  ('pending', 'Pending'),
  ('in_progress', 'In progress'),
  ('completed', 'Completed'),
  ('reopen_by_customer', 'Re-opened'),
  ('cancelled', 'Cancelled'),
];

/// Statuses where RN hid "Cancel Ticket".
bool canCancelTicket(Object? status) =>
    !const {'completed', 'payment_pending', 'cancelled_by_admin', 'cancelled_by_partner', 'cancelled_by_customer'}.contains('$status');

Color statusColor(Object? s) => enumStatusColor['$s'] ?? AppColors.ink3;

/// Progress step 0 Booked · 1 Assigned · 2 Repairing · 3 Done; -1 = cancelled. Same as step() in gen_repairs.py.
int ticketStep(Object? status) {
  final s = '${status ?? ''}';
  if (s.startsWith('cancelled')) return -1;
  if (s == 'pending' || s == 'reopen_by_customer') return 0;
  if (const {'in_progress', 'pickup_requested_by_engineer', 'pickup_by_engineer', 'escalated_by_engineer'}.contains(s)) return 2;
  if (s == 'payment_pending' || s == 'completed') return 3;
  return 1;
}

/// Pill colours (text, background). Same as tone() in gen_repairs.py.
(Color, Color) ticketTone(Object? status) {
  final s = '${status ?? ''}';
  if (s.startsWith('cancelled')) return (AppColors.red, AppColors.redSoft);
  if (s == 'completed') return (AppColors.green, AppColors.greenSoft);
  if (const {'payment_pending', 'reopen_by_customer', 'escalated_by_engineer', 'engineer_not_available'}.contains(s)) return (AppColors.amber, AppColors.amberSoft);
  if (s == 'pending') return (AppColors.orange, AppColors.orangeSoft);
  return (AppColors.orange, AppColors.orangeSoft); // assigned / in progress — orange too
}

/// Device icon from a title / category name. Same as device() in gen_repairs.py.
String ticketDeviceIcon(Object? text) {
  final t = '${text ?? ''}'.toLowerCase();
  for (final k in const ['laptop', 'desktop', 'printer', 'cctv', 'monitor', 'server']) {
    if (t.contains(k)) return k;
  }
  return 'wrench';
}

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
      return const SignedOutView(icon: 'wrench', title: 'Your repairs live here', message: 'Log in to book repairs and track every service ticket.', from: '/bookings');
    }
    final individual = ref.watch(sessionProvider)?.isIndividual ?? true;
    final label = ticketStatuses.firstWhere((s) => s.$1 == status, orElse: () => ticketStatuses.first).$2.toLowerCase();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          _Header(
            open: (_count('pending') ?? 0) + (_count('in_progress') ?? 0),
            completed: _count('completed') ?? 0,
          ),
          _Tabs(
            status: status,
            countOf: _count,
            onTab: (id) {
              if (status == id) return;
              status = id;
              _load(1);
            },
          ),
          if (!individual && branches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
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
          Expanded(
            child: RefreshIndicator(
              color: AppColors.orange,
              onRefresh: () => _load(1),
              child: loading
                  ? const Loading(message: 'Getting your tickets')
                  : error != null
                      ? ListView(children: [ErrorRetry(message: error!, onRetry: () => _load(1))])
                      : items.isEmpty
                          ? ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [_Empty(label: label)])
                          : ListView(
                              controller: scroll,
                              padding: const EdgeInsets.only(bottom: 24),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                  child: Text.rich(
                                    TextSpan(children: [
                                      TextSpan(text: '${items.length}${hasNext ? '+' : ''} tickets', style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w700)),
                                      TextSpan(text: ' · newest first', style: AppText.b(12.5, color: AppColors.ink3)),
                                    ]),
                                  ),
                                ),
                                Container(
                                  decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                                  child: Column(children: [for (final (n, t) in items.indexed) _TicketRow(t: t, first: n == 0)]),
                                ),
                                if (more) const Padding(padding: EdgeInsets.all(16), child: Loading()),
                                const SizedBox(height: 16),
                                GestureDetector(
                                  onTap: () => context.push('/support'),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 16),
                                    height: 52,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
                                    child: Row(children: [
                                      const AppIcon('headset', size: 18, color: AppColors.ink3),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text('Need help with a repair?', style: AppText.b(13, color: AppColors.ink3))),
                                      Text('Chat with support', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                                      const SizedBox(width: 4),
                                      const AppIcon('right', size: 15, color: AppColors.orange, stroke: 2.2),
                                    ]),
                                  ),
                                ),
                              ],
                            ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Orange header: title + open/completed counts, Book repair.
class _Header extends StatelessWidget {
  const _Header({required this.open, required this.completed});
  final int open, completed;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('My repairs', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('$open open · $completed completed', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
                ]),
              ),
              GestureDetector(
                onTap: () => context.push('/book'),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(19),
                    boxShadow: const [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))],
                  ),
                  child: Row(children: [
                    const AppIcon('plus', size: 16, color: AppColors.orange, stroke: 2.4),
                    const SizedBox(width: 5),
                    Text('Book repair', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                  ]),
                ),
              ),
            ]),
          ),
        ]),
      );
}

/// White status tab bar under the header: orange text + underline + count badge on the selected tab.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.status, required this.countOf, required this.onTab});
  final String status;
  final int? Function(String) countOf;
  final ValueChanged<String> onTab;

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          scrollDirection: Axis.horizontal,
          children: [
            for (final (id, label) in ticketStatuses)
              Builder(builder: (_) {
                final on = status == id;
                final n = countOf(id) ?? 0;
                return InkWell(
                  onTap: () => onTab(id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? AppColors.orange : Colors.transparent, width: 2.5))),
                    child: Row(children: [
                      Text(label, style: AppText.b(13, color: on ? AppColors.orange : AppColors.ink3, w: on ? FontWeight.w700 : FontWeight.w600)),
                      if (n > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: on ? AppColors.orange : AppColors.bg2, borderRadius: BorderRadius.circular(10)),
                          child: Text('$n', style: AppText.b(11, color: on ? Colors.white : AppColors.ink3, w: FontWeight.w700)),
                        ),
                      ],
                    ]),
                  ),
                );
              }),
          ],
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
          child: const AppIcon('wrench', size: 40, color: AppColors.orange, stroke: 1.6),
        ),
        const SizedBox(height: 16),
        Text('No $label repairs', style: AppText.h(18), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          label == 're-opened'
              ? 'If a fixed device gives trouble again, you can re-open its ticket and it will show up here.'
              : 'Book a repair and track every step of it here.',
          textAlign: TextAlign.center,
          style: AppText.b(13, color: AppColors.ink3, height: 19),
        ),
        const SizedBox(height: 18),
        AppButton('Book a repair', leading: 'plus', height: 48, expand: false, onTap: () => context.push('/book')),
      ]);
}

/// One ticket as a simple list row: grey device icon, title, number · date, status dot + label ("Pay now" when due).
class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.t, required this.first});
  final Map<String, dynamic> t;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final s = '${t['status'] ?? ''}';
    final day = fromUnix(t['created_at']);
    return InkWell(
      onTap: () => context.push('/ticket?id=${t['service_call_number']}_${t['id']}'),
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
            child: AppIcon(ticketDeviceIcon(t['task_title']), size: 20, color: AppColors.ink3),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
              decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: AppColors.line))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(t['task_title']), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700, height: 19)),
                    const SizedBox(height: 2),
                    Text(
                      ['#${str(t['service_call_number'])}', if (day != null) DateFormat('dd MMM').format(day)].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.b(12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Row(children: [
                      Container(width: 7, height: 7, decoration: BoxDecoration(color: ticketTone(s).$1, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(status(s), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600))),
                      if (s == 'payment_pending') Text('Pay now', style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700)),
                    ]),
                  ]),
                ),
                const SizedBox(width: 8),
                const AppIcon('right', size: 18, color: AppColors.line2, stroke: 2),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
