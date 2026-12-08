import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../book_repair/booking_state.dart' show prettySlot;
import '../checkout/payment_status_screen.dart';
import 'bookings_screen.dart';

// Repair ticket — design-html/19-ticket-detail.html (generator: _generators/gen_repairs.py).
// RN ServiceTicketDetail: the `serviceCallID` route param is "number_id"; the id is the last part.

const _cancelled = {'cancelled_by_partner', 'cancelled_by_customer', 'cancelled_by_admin'};

class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({super.key, required this.serviceCallID});
  final String serviceCallID;
  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  Map<String, dynamic>? info;
  String? error;
  bool paying = false, details = false;

  String get _id => widget.serviceCallID.split('_').last;
  String get _number => widget.serviceCallID.contains('_') ? widget.serviceCallID.substring(0, widget.serviceCallID.lastIndexOf('_')) : '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(apiProvider).getServiceCallDetail(serviceCallID: _id);
      if (mounted) setState(() { info = r.map; error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  /// ServiceCallItems: cancel one item with a required comment.
  Future<void> _cancelItem(Map<String, dynamic> item) async {
    final c = await askComment(context, title: 'Cancel this service item?');
    if (c == null || !mounted) return;
    try {
      await ref.read(apiProvider).updateServiceCallItemStatus(serviceCallID: _id, serviceCallItemID: item['id'], status: 'cancelled_by_customer', customerComments: c);
      if (!mounted) return;
      toast(context, 'Service Call status updated');
      _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  /// ServiceTickets.updateServiceCallStatus → cancelled_by_customer with a required comment (moved here from the list card).
  Future<void> _cancelTicket() async {
    final c = await askComment(context, title: 'Cancel this ticket?', confirmLabel: 'Okay');
    if (c == null || !mounted) return;
    try {
      await ref.read(apiProvider).updateServiceCall(serviceCallID: info!['id'], status: 'cancelled_by_customer', customerComments: c);
      if (!mounted) return;
      toast(context, 'Service Call status updated');
      _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  num get _payable => toNum(info?['total_amount']) - toNum(info?['total_discount']);
  bool get _showPay => info != null && (info!['payment_status'] != 'success' || info!['status'] == 'payment_pending') && _payable > 0;

  /// ServicePrice.createOrder — orderType "service_call".
  Future<void> _pay() async {
    final i = info!;
    setState(() => paying = true);
    final res = await payWithRazorpay(context, ref, {
      'serviceCallID': i['id'],
      'orderType': 'service_call',
      'discount': toNum(i['total_discount']),
      'amountBeforeDiscount': toNum(i['total_amount']),
      'orderAmount': _payable,
    });
    if (!mounted) return;
    setState(() => paying = false);
    if (res != null) {
      await context.push('/payment-status', extra: PaymentStatusArgs(kind: PaymentKind.service, body: res));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final number = str(info?['service_call_number'], _number);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          Expanded(
            child: info == null
                ? Column(children: [
                    _Header(number: number, extra: 16),
                    Expanded(child: error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading(message: 'Getting service details')),
                  ])
                : RefreshIndicator(color: AppColors.orange, onRefresh: _load, child: _body(info!, number)),
          ),
          if (_showPay)
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.line)),
                boxShadow: [BoxShadow(color: Color(0x0F0B1220), blurRadius: 18, offset: Offset(0, -6))],
              ),
              child: Row(children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('To pay', style: AppText.b(11.5, color: AppColors.ink3)),
                  Text(inr(_payable), style: AppText.h(19, height: 24)),
                ]),
                const SizedBox(width: 14),
                Expanded(child: AppButton('Pay now', leading: 'wallet', height: 50, loading: paying, onTap: _pay)),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _body(Map<String, dynamic> i, String number) {
    final items = asList(i['service_call_items']);
    final cust = i['customer_details'] is Map ? Map<String, dynamic>.from(i['customer_details']) : <String, dynamic>{};
    final branch = i['customer_branch_details'] is Map ? Map<String, dynamic>.from(i['customer_branch_details']) : <String, dynamic>{};
    final s = '${i['status'] ?? ''}';
    final done = s == 'completed';
    final paid = i['payment_status'] == 'success';
    final addr = [str(i['address'], ''), str(i['street'], '')].where((e) => e.isNotEmpty).join(', ');
    String day(Object? v) {
      final d = DateTime.tryParse('${v ?? ''}');
      return d == null ? '-' : DateFormat('EEE, d MMM').format(d);
    }

    String visit(Object? date, Object? time) => [day(date), if (str(time, '').isNotEmpty) prettySlot(str(time))].join(' · ');
    final hasTeam = str(i['partner_full_name'], '').isNotEmpty || str(i['engineer_full_name'], '').isNotEmpty || str(i['delivery_boy_full_name'], '').isNotEmpty;
    final active = items.where((x) => !_cancelled.contains('${x['status']}')).toList();
    final reviews = _Reviews(info: i, serviceCallID: _id, onDone: _load);

    return ListView(padding: EdgeInsets.zero, children: [
      _Header(number: number, extra: 16),
      // summary
      Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(str(i['task_title']), style: AppText.h(19, height: 25)),
          if (str(i['task_description'], '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(str(i['task_description']), style: AppText.b(13, color: AppColors.ink3, height: 19)),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(color: ticketTone(s).$1, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(status(s), style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w600)),
          ]),
          _Progress(s),
        ]),
      ),
      if (!done && str(i['service_otp'], '').isNotEmpty)
        _Block([
          _Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Service OTP', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
                Text('Share with the engineer when they arrive', style: AppText.b(12.5, color: AppColors.muted)),
              ]),
            ),
            Text(str(i['service_otp']), style: AppText.mono(18, color: AppColors.orange).copyWith(letterSpacing: 6)),
          ]),
        ], top: 0),
      if (done) reviews,
      if (!done)
        _Block([
          if (str(i['engineer_preferred_date'], '').isNotEmpty) _KV('Engineer visit', visit(i['engineer_preferred_date'], i['engineer_preferred_time'])),
          _KV('You asked for', visit(i['preferred_date'], i['preferred_time'])),
          if (str(i['delivery_boy_preferred_date'], '').isNotEmpty) _KV('Pickup', visit(i['delivery_boy_preferred_date'], i['delivery_boy_preferred_time'])),
          if (str(i['alternative_person_name'], '').isNotEmpty) ...[
            _KV('Contact person', str(i['alternative_person_name'])),
            _KV('Contact number', str(i['alternative_mobile'])),
          ],
        ], label: 'VISIT'),
      if (hasTeam)
        _Block([
          if (str(i['engineer_full_name'], '').isNotEmpty)
            _Person(
              name: str(i['engineer_full_name']),
              sub: [
                'Engineer',
                if (toNum(i['engineer_average_ratings']) > 0) '★ ${toNum(i['engineer_average_ratings']).toStringAsFixed(1)}',
                if (toNum(i['engineer_total_experience']) > 0) '${toNum(i['engineer_total_experience'])} yrs',
              ].join(' · '),
              avatar: str(i['engineer_avatar'], '').isEmpty ? null : CdnPath.url(CdnPath.engineerAvatar, i['engineer_avatar']),
            ),
          if (str(i['partner_full_name'], '').isNotEmpty)
            _Person(name: str(i['partner_full_name']), sub: ['Service partner', str(i['partner_unique_code'], '')].where((e) => e.isNotEmpty).join(' · '), partner: true),
          if (str(i['delivery_boy_full_name'], '').isNotEmpty)
            _Person(
              name: str(i['delivery_boy_full_name']),
              sub: ['Pickup & delivery', str(i['delivery_boy_unique_code'], '')].where((e) => e.isNotEmpty).join(' · '),
              avatar: str(i['delivery_boy_avatar'], '').isEmpty ? null : CdnPath.url(CdnPath.deliveryBoyAvatar, i['delivery_boy_avatar']),
            ),
        ], label: 'SERVICE TEAM'),
      if (addr.isNotEmpty)
        _Block([
          _Row(
            onTap: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addr)}'), mode: LaunchMode.externalApplication),
            children: [
              Expanded(child: Text(addr, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w500, height: 19))),
              const SizedBox(width: 12),
              Text('Map', style: AppText.b(13.5, color: AppColors.orange, w: FontWeight.w700)),
            ],
          ),
        ], label: 'ADDRESS'),
      if (items.isNotEmpty)
        _Block([
          for (final it in items)
            _Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text([str(it['product_category_name'], ''), str(it['brand_name'], '')].where((e) => e.isNotEmpty).join(' · '),
                      style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
                  Text(
                    [if (str(it['description'], '').isNotEmpty) str(it['description']), 'Qty ${str(it['quantity'], '1')}', if ('${it['status']}' != s) status(it['status'])].join(' · '),
                    style: AppText.b(12.5, color: AppColors.muted),
                  ),
                  if (canCancelTicket(it['status']))
                    GestureDetector(
                      onTap: () => _cancelItem(it),
                      child: Padding(padding: const EdgeInsets.only(top: 4), child: Text('Cancel item', style: AppText.b(12.5, color: AppColors.red, w: FontWeight.w600))),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Text(inr(it['total_amount']), style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
            ]),
        ], label: 'DEVICES'),
      _Block([
        if (active.length > 1)
          for (final it in active)
            _KV('${str(it['product_category_name'])} × ${str(it['quantity'], '1')}', inr(it['total_amount'])),
        _KV('Service cost', inr(i['total_amount'])),
        if (toNum(i['total_discount']) > 0) _KV('Discount', '−${inr(i['total_discount'])}', color: AppColors.green),
        _Row(children: [
          Expanded(child: Text(paid ? 'Paid ✓' : (i['payment_status'] == 'refunded' ? 'Refunded' : 'To pay'), style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700))),
          Text(inr(_payable), style: AppText.h(17)),
        ]),
      ], label: 'BILL'),
      _Gallery(groups: asList(i['service_call_images'])),
      if (!done) reviews,
      _Logs(logs: asList(i['service_call_logs'])),
      _Block([
        _Row(onTap: () => setState(() => details = !details), children: [
          Expanded(child: Text('Ticket details', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w500))),
          Transform.rotate(angle: details ? 1.5708 : 0, child: const AppIcon('right', size: 16, color: AppColors.line2, stroke: 2)),
        ]),
        if (details) ...[
          _KV('Name', str(cust['full_name'], 'Not provided')),
          _KV('Mobile', str(cust['mobile'], 'Not provided')),
          _KV('Email', str(cust['email'], 'Not provided')),
          if (str(cust['firm_name'], '').isNotEmpty) _KV('Firm', str(cust['firm_name'])),
          if (str(branch['firm_name'], '').isNotEmpty) _KV('Branch', '${branch['firm_name']} (${branch['address'] ?? ''})'),
          _KV('Request type', status(i['customer_call_type'])),
          _KV('Call type', status(i['call_type'])),
          if (str(i['amc_call_type'], '').isNotEmpty) _KV('AMC call type', status(i['amc_call_type'])),
          _KV('Payment method', enumPaymentMethod['${i['payment_method'] ?? ''}'] ?? '-'),
          _KV('Payment status', enumPaymentStatus['${i['payment_status'] ?? ''}'] ?? '-'),
          _KV('Created by', '${str(i['created_by_full_name'])} (${str(i['created_by_user_type'])})'),
          _KV('Created at', dateTime(i['created_at'])),
          _KV('Last updated', dateTime(i['updated_at'])),
          _KV('Admin remark', str(i['admin_comments'])),
        ],
        _Row(onTap: () => context.push('/support'), children: [
          const AppIcon('headset', size: 18, color: AppColors.ink3),
          const SizedBox(width: 12),
          Expanded(child: Text('Need help?', style: AppText.b(13.5, color: AppColors.ink3))),
          Text('Chat with support', style: AppText.b(13.5, color: AppColors.orange, w: FontWeight.w700)),
        ]),
      ]),
      if (canCancelTicket(s))
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TextButton(
            onPressed: _cancelTicket,
            style: TextButton.styleFrom(foregroundColor: AppColors.red, minimumSize: const Size.fromHeight(44)),
            child: Text('Cancel this ticket', style: AppText.b(13.5, color: AppColors.red, w: FontWeight.w600)),
          ),
        ),
      const SizedBox(height: 28),
    ]);
  }
}

/// Orange header: back, "Repair ticket", ticket number (tap to copy), support.
class _Header extends StatelessWidget {
  const _Header({required this.number, required this.extra});
  final String number;
  final double extra;

  static const _shadow = [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))];

  Widget _circ(String icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: _shadow),
          child: AppIcon(icon, size: 20, color: AppColors.ink, stroke: icon == 'back' ? 2 : 1.9),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, extra),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Row(children: [
          _circ('back', () => context.canPop() ? context.pop() : context.go('/bookings')),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Repair ticket', style: AppText.h(22, color: Colors.white, height: 27)),
              if (number.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: number));
                    toast(context, 'Ticket number copied');
                  },
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('#$number', style: AppText.mono(12.5, color: Colors.white.withValues(alpha: .88))),
                    const SizedBox(width: 5),
                    const AppIcon('doc', size: 13, color: Colors.white, stroke: 2),
                  ]),
                ),
            ]),
          ),
          _circ('headset', () => context.push('/support')),
        ]),
      );
}

/// Thin orange progress line: Booked · Assigned · Repairing · Done (nothing for cancelled).
class _Progress extends StatelessWidget {
  const _Progress(this.status);
  final String status;
  static const _steps = ['Booked', 'Assigned', 'Repairing', 'Done'];
  @override
  Widget build(BuildContext context) {
    final n = ticketStep(status);
    if (n < 0) return const SizedBox.shrink();
    final on = status == 'completed' ? 4 : n + 1;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(children: [
        for (var i = 0; i < 4; i++)
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                height: 3,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(color: i < on ? AppColors.orange : AppColors.line, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 6),
              Text(_steps[i], style: AppText.b(11, color: i < on ? AppColors.ink : AppColors.muted, w: i < on ? FontWeight.w600 : FontWeight.w500)),
            ]),
          ),
      ]),
    );
  }
}

/// Grey uppercase label + full-width white block; rows inside get thin dividers.
class _Block extends StatelessWidget {
  const _Block(this.rows, {this.label, this.top = 20});
  final List<Widget> rows;
  final String? label;
  final double top;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (label != null)
          Padding(
            padding: EdgeInsets.fromLTRB(16, top, 16, 8),
            child: Text(label!, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
          )
        else
          SizedBox(height: top),
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
          child: Column(children: [
            for (final (n, r) in rows.indexed)
              Container(
                margin: const EdgeInsets.only(left: 16),
                decoration: BoxDecoration(border: n > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                child: r,
              ),
          ]),
        ),
      ]);
}

class _Row extends StatelessWidget {
  const _Row({required this.children, this.onTap});
  final List<Widget> children;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.fromLTRB(0, 13, 16, 13), child: Row(children: children)),
      );
}

class _KV extends StatelessWidget {
  const _KV(this.k, this.v, {this.color});
  final String k, v;
  final Color? color;
  @override
  Widget build(BuildContext context) => _Row(children: [
        Text(k, style: AppText.b(13.5, color: AppColors.ink3)),
        const SizedBox(width: 12),
        Expanded(child: Text(v, textAlign: TextAlign.right, style: AppText.b(13.5, color: color ?? AppColors.ink, w: FontWeight.w600))),
      ]);
}

String _initials(String n) => n.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

/// Grey initials / photo avatar, or an office icon for the partner.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, this.url, this.partner = false});
  final String name;
  final String? url;
  final bool partner;
  @override
  Widget build(BuildContext context) {
    if (url != null) return ClipOval(child: NetImg(url!, width: 36, height: 36));
    return Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.bg2, shape: BoxShape.circle),
      child: partner ? const AppIcon('office', size: 16, color: AppColors.ink3) : Text(_initials(name), style: AppText.b(13, color: AppColors.ink3, w: FontWeight.w700)),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.name, required this.sub, this.avatar, this.partner = false, this.trailing});
  final String name, sub;
  final String? avatar;
  final bool partner;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => _Row(children: [
        _Avatar(name: name, url: avatar, partner: partner),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
            if (sub.isNotEmpty) Text(sub, style: AppText.b(12.5, color: AppColors.muted)),
          ]),
        ),
        ?trailing,
      ]);
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.groups});
  final List<Map<String, dynamic>> groups;
  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const SizedBox.shrink();
    return _Block([
      for (final g in groups)
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${enumServiceCallImage['${g['image_type'] ?? ''}'] ?? str(g['image_type'])} · ${dateTime(g['created_at'])}',
                style: AppText.b(12.5, color: AppColors.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final img in (g['images'] is List ? g['images'] as List : const []))
                GestureDetector(
                  onTap: () => showDialog(context: context, builder: (_) => Dialog(child: NetImg(CdnPath.url(CdnPath.serviceCallImages, img), fit: BoxFit.contain, radius: 12))),
                  child: NetImg(CdnPath.url(CdnPath.serviceCallImages, img), width: 72, height: 72, radius: 10),
                ),
            ]),
          ]),
        ),
    ], label: 'PHOTOS');
  }
}

class _Logs extends StatelessWidget {
  const _Logs({required this.logs});
  final List<Map<String, dynamic>> logs;
  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text('UPDATES', style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Column(children: [
          for (var n = 0; n < logs.length; n++)
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  width: 10,
                  child: Column(children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: n == 0 ? AppColors.orange : AppColors.line2, shape: BoxShape.circle),
                    ),
                    if (n < logs.length - 1) Expanded(child: Container(width: 1.5, margin: const EdgeInsets.only(top: 4), color: AppColors.line)),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(str(logs[n]['description']), style: AppText.b(13, color: AppColors.ink, w: FontWeight.w600)),
                      if (str(logs[n]['comment'], '').isNotEmpty) Text(str(logs[n]['comment']), style: AppText.b(12.5, color: AppColors.ink3)),
                      Text('${dateTime(logs[n]['created_at'])} · ${str(logs[n]['action_by_user_full_name'])}', style: AppText.b(11.5, color: AppColors.muted)),
                    ]),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

/// ServiceReview: rate partner / engineer / delivery boy (each once). One Submit sends all three, as RN did;
/// people already rated keep their saved rating/review.
class _Reviews extends ConsumerStatefulWidget {
  const _Reviews({required this.info, required this.serviceCallID, required this.onDone});
  final Map<String, dynamic> info;
  final String serviceCallID;
  final VoidCallback onDone;
  @override
  ConsumerState<_Reviews> createState() => _ReviewsState();
}

class _ReviewsState extends ConsumerState<_Reviews> {
  final rating = <String, int>{'partner': 0, 'engineer': 0, 'delivery_boy': 0};
  final review = {'partner': TextEditingController(), 'engineer': TextEditingController(), 'delivery_boy': TextEditingController()};
  bool busy = false;

  bool _rated(String key) => toNum(widget.info['${key}_ratings']) > 0;
  int _rating(String key) => _rated(key) ? toInt(widget.info['${key}_ratings']) : rating[key]!;
  String _review(String key) => _rated(key) ? str(widget.info['${key}_review'], '') : review[key]!.text;

  /// ServiceTicketDetail.handleRating — always sends all three.
  Future<void> _submit() async {
    final i = widget.info;
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).updateServiceCallReview({
        'serviceCallID': widget.serviceCallID,
        'partnerID': i['partner_id'] ?? 0,
        'partnerRating': _rating('partner'),
        'partnerReview': _review('partner'),
        'engineerID': i['engineer_id'] ?? 0,
        'engineerRating': _rating('engineer'),
        'engineerReview': _review('engineer'),
        'deliveryBoyID': i['delivery_boy_id'] ?? 0,
        'deliveryBoyRating': _rating('delivery_boy'),
        'deliveryBoyReview': _review('delivery_boy'),
      });
      if (mounted) toast(context, 'Thanks for your review');
      widget.onDone();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.info;
    final who = [
      ('engineer', 'Engineer', i['engineer_id'], i['engineer_full_name'], i['engineer_avatar'], CdnPath.engineerAvatar),
      ('partner', 'Service partner', i['partner_id'], i['partner_full_name'], null, null),
      ('delivery_boy', 'Pickup & delivery', i['delivery_boy_id'], i['delivery_boy_full_name'], i['delivery_boy_avatar'], CdnPath.deliveryBoyAvatar),
    ].where((w) => toInt(w.$3) != 0).toList();
    if (who.isEmpty) return const SizedBox.shrink();
    final open = who.where((w) => !_rated(w.$1)).toList();
    final canSubmit = open.any((w) => rating[w.$1]! > 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Block([
        for (final (key, role, _, name, avatar, path) in who)
          Column(children: [
            _Person(
              name: str(name, role),
              sub: [role, if (_rated(key) && _review(key).isNotEmpty) '“${_review(key)}”'].join(' · '),
              avatar: path != null && str(avatar, '').isNotEmpty ? CdnPath.url(path, avatar) : null,
              partner: key == 'partner',
              trailing: Stars(value: _rating(key), size: 20, onChanged: _rated(key) ? null : (v) => setState(() => rating[key] = v)),
            ),
            if (!_rated(key) && rating[key]! > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 16, 14),
                child: AppField(controller: review[key]!, hint: 'Tell us how it went (optional)', maxLines: 2),
              ),
          ]),
      ], label: open.isEmpty ? 'YOUR REVIEWS' : 'RATE YOUR SERVICE'),
      if (open.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: AppButton('Submit review', height: 48, loading: busy, onTap: canSubmit ? _submit : null),
        ),
    ]);
  }
}

class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.onChanged, this.size = 26});
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var s = 1; s <= 5; s++)
          GestureDetector(
            onTap: onChanged == null ? null : () => onChanged!(s),
            child: Padding(
              padding: EdgeInsets.only(left: s == 1 ? 0 : 4),
              child: AppIcon('star', size: size, color: s <= value ? AppColors.orange : AppColors.line2, stroke: 1.4, fill: s <= value ? AppColors.orange : Colors.white),
            ),
          ),
      ]);
}
