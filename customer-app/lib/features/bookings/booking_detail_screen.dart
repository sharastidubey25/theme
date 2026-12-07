import 'package:flutter/material.dart';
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
import '../checkout/payment_status_screen.dart';
import 'bookings_screen.dart';

/// RN ServiceTicketDetail: the `serviceCallID` route param is "number_id"; the id is the last part.
class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({super.key, required this.serviceCallID});
  final String serviceCallID;
  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  Map<String, dynamic>? info;
  String? error;
  bool paying = false;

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

  /// ServicePrice.createOrder — orderType "service_call".
  Future<void> _pay() async {
    final i = info!;
    setState(() => paying = true);
    final res = await payWithRazorpay(context, ref, {
      'serviceCallID': i['id'],
      'orderType': 'service_call',
      'discount': toNum(i['total_discount']),
      'amountBeforeDiscount': toNum(i['total_amount']),
      'orderAmount': toNum(i['total_amount']) - toNum(i['total_discount']),
    });
    if (!mounted) return;
    setState(() => paying = false);
    if (res != null) {
      await context.push('/payment-status', extra: PaymentStatusArgs(kind: PaymentKind.service, body: res));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Service ticket',
        subtitle: _number.isEmpty ? null : _number,
        body: info == null
            ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading(message: 'Getting service details'))
            : RefreshIndicator(onRefresh: _load, child: _body(info!)),
      );

  Widget _body(Map<String, dynamic> i) {
    final items = asList(i['service_call_items']);
    final cust = i['customer_details'] is Map ? Map<String, dynamic>.from(i['customer_details']) : <String, dynamic>{};
    final branch = i['customer_branch_details'] is Map ? Map<String, dynamic>.from(i['customer_branch_details']) : <String, dynamic>{};
    final payable = toNum(i['total_amount']) - toNum(i['total_discount']);
    final addr = '${i['address'] ?? ''}${'${i['street'] ?? ''}'.isNotEmpty ? ', ${i['street']}' : ''}';
    String ymd(Object? v) {
      final d = DateTime.tryParse('${v ?? ''}');
      return d == null ? '-' : DateFormat('dd MMM, yyyy').format(d);
    }

    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
      // hero
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(str(i['task_title']), style: AppText.h(18))),
            StatusChip(status(i['status']), color: statusColor(i['status'])),
          ]),
          const SizedBox(height: 6),
          Text(str(i['task_description'], 'No extra details'), style: AppText.b(13, color: AppColors.ink3, height: 18)),
          if ('${i['service_otp'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Service OTP  ', style: AppText.b(12.5, color: AppColors.ink3)),
                Text('${i['service_otp']}', style: AppText.mono(16, color: AppColors.orange)),
              ]),
            ),
          ],
        ]),
      ),
      _Section('Visit', [
        KV('Preferred date', ymd(i['preferred_date'])),
        KV('Preferred time', str(i['preferred_time'])),
        if ('${i['engineer_preferred_date'] ?? ''}'.isNotEmpty) KV('Engineer visit date', ymd(i['engineer_preferred_date'])),
        if ('${i['engineer_preferred_time'] ?? ''}'.isNotEmpty) KV('Engineer visit time', str(i['engineer_preferred_time'])),
        if ('${i['delivery_boy_preferred_date'] ?? ''}'.isNotEmpty) KV('Pickup date', ymd(i['delivery_boy_preferred_date'])),
        if ('${i['delivery_boy_preferred_time'] ?? ''}'.isNotEmpty) KV('Pickup time', str(i['delivery_boy_preferred_time'])),
        if ('${i['alternative_person_name'] ?? ''}'.isNotEmpty) ...[
          KV('Contact person', str(i['alternative_person_name'])),
          KV('Contact number', str(i['alternative_mobile'])),
        ],
      ]),
      _Section('Address', [
        Text(str(addr), style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600, height: 19)),
        const SizedBox(height: 10),
        AppButton('Open in Maps', kind: BtnKind.outline, leading: 'map', height: 42, onTap: () {
          launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(addr)}'), mode: LaunchMode.externalApplication);
        }),
      ]),
      if ('${i['partner_full_name'] ?? ''}'.isNotEmpty || '${i['engineer_full_name'] ?? ''}'.isNotEmpty || '${i['delivery_boy_full_name'] ?? ''}'.isNotEmpty)
        _Section('Your service team', [
          if ('${i['partner_full_name'] ?? ''}'.isNotEmpty) _Person(title: 'Partner', name: '${i['partner_full_name']}', code: str(i['partner_unique_code'])),
          if ('${i['engineer_full_name'] ?? ''}'.isNotEmpty)
            _Person(
              title: 'Engineer',
              name: '${i['engineer_full_name']}',
              code: str(i['engineer_unique_code']),
              avatar: CdnPath.url(CdnPath.engineerAvatar, i['engineer_avatar']),
              meta: '${toNum(i['engineer_average_ratings'])} rating · ${toNum(i['engineer_total_experience'])} yr experience',
            ),
          if ('${i['delivery_boy_full_name'] ?? ''}'.isNotEmpty)
            _Person(title: 'Delivery', name: '${i['delivery_boy_full_name']}', code: str(i['delivery_boy_unique_code']), avatar: CdnPath.url(CdnPath.deliveryBoyAvatar, i['delivery_boy_avatar'])),
        ]),
      _Section('Service items', [
        for (final it in items)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${str(it['product_category_name'])} · ${str(it['brand_name'])}', style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700))),
                StatusChip(status(it['status']), color: statusColor(it['status'])),
              ]),
              const SizedBox(height: 4),
              KV('Description', str(it['description'])),
              KV('Quantity', str(it['quantity'], '1')),
              KV('Total cost', inr(it['total_amount'])),
              KV('Created at', dateTime(it['created_at'])),
              KV('Updated at', dateTime(it['updated_at'])),
              if (canCancelTicket(it['status'])) ...[
                const SizedBox(height: 8),
                AppButton('Cancel item', kind: BtnKind.danger, height: 40, onTap: () => _cancelItem(it)),
              ],
            ]),
          ),
      ]),
      _Section('Service cost', [
        for (final it in items.where((x) => !const {'cancelled_by_partner', 'cancelled_by_customer', 'cancelled_by_admin'}.contains('${x['status']}')))
          KV('${str(it['product_category_name'])} × ${str(it['quantity'], '1')}', inr(it['total_amount'])),
        const Divider(height: 18),
        KV('Total service cost', inr(i['total_amount'])),
        KV('Discount', inr(i['total_discount'])),
        KV('Payable amount', inr(payable), bold: true),
        const SizedBox(height: 8),
        if (i['payment_status'] == 'success') const StatusChip('Payment done', color: AppColors.green),
        if (i['payment_status'] == 'refunded') const StatusChip('Payment refunded', color: AppColors.amber),
        if ((i['payment_status'] != 'success' || i['status'] == 'payment_pending') && payable > 0) ...[
          const SizedBox(height: 8),
          AppButton('Pay now · ${inr(payable)}', loading: paying, onTap: _pay),
        ],
      ]),
      _Section('Details', [
        KV('Name', str(cust['full_name'], 'Not provided')),
        KV('Mobile', str(cust['mobile'], 'Not provided')),
        KV('Email', str(cust['email'], 'Not provided')),
        if ('${cust['firm_name'] ?? ''}'.isNotEmpty) KV('Firm', '${cust['firm_name']}'),
        if ('${branch['firm_name'] ?? ''}'.isNotEmpty) KV('Branch', '${branch['firm_name']} (${branch['address'] ?? ''})'),
        KV('Request type', status(i['customer_call_type'])),
        KV('Call type', status(i['call_type'])),
        if ('${i['amc_call_type'] ?? ''}'.isNotEmpty) KV('AMC call type', status(i['amc_call_type'])),
        KV('Payment method', enumPaymentMethod['${i['payment_method'] ?? ''}'] ?? '-'),
        KV('Payment status', enumPaymentStatus['${i['payment_status'] ?? ''}'] ?? '-'),
        KV('Created by', '${str(i['created_by_full_name'])} (${str(i['created_by_user_type'])})'),
        KV('Created at', dateTime(i['created_at'])),
        KV('Last updated', dateTime(i['updated_at'])),
        KV('Admin remark', str(i['admin_comments'])),
      ]),
      _Gallery(groups: asList(i['service_call_images'])),
      _Reviews(info: i, serviceCallID: _id, onDone: _load),
      _Logs(logs: asList(i['service_call_logs'])),
    ]);
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: AppText.h(15)),
            const SizedBox(height: 8),
            ...children,
          ]),
        ),
      );
}

class _Person extends StatelessWidget {
  const _Person({required this.title, required this.name, required this.code, this.avatar, this.meta});
  final String title, name, code;
  final String? avatar, meta;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          ClipOval(
            child: avatar == null
                ? Container(width: 42, height: 42, color: AppColors.orangeSoft, alignment: Alignment.center, child: const AppIcon('user', size: 20, color: AppColors.orange))
                : NetImg(avatar!, width: 42, height: 42),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w600)),
              Text('$name ($code)', style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
              if (meta != null) Text(meta!, style: AppText.b(12, color: AppColors.ink3)),
            ]),
          ),
        ]),
      );
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.groups});
  final List<Map<String, dynamic>> groups;
  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) return const SizedBox.shrink();
    return _Section('Service gallery', [
      for (final g in groups) ...[
        Text('${enumServiceCallImage['${g['image_type'] ?? ''}'] ?? str(g['image_type'])} · ${dateTime(g['created_at'])}', style: AppText.b(12, color: AppColors.ink3, w: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final img in (g['images'] is List ? g['images'] as List : const []))
            GestureDetector(
              onTap: () => showDialog(context: context, builder: (_) => Dialog(child: NetImg(CdnPath.url(CdnPath.serviceCallImages, img), fit: BoxFit.contain, radius: 12))),
              child: NetImg(CdnPath.url(CdnPath.serviceCallImages, img), width: 76, height: 76, radius: 12),
            ),
        ]),
        const SizedBox(height: 12),
      ],
    ]);
  }
}

class _Logs extends StatelessWidget {
  const _Logs({required this.logs});
  final List<Map<String, dynamic>> logs;
  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const SizedBox.shrink();
    return _Section('Service call logs', [
      for (var n = 0; n < logs.length; n++)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 16,
            child: Column(children: [
              Container(margin: const EdgeInsets.only(top: 4), width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle)),
              if (n < logs.length - 1) Container(width: 2, height: 56, color: AppColors.line),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(logs[n]['description']), style: AppText.b(13, color: AppColors.ink, w: FontWeight.w600)),
                if ('${logs[n]['comment'] ?? ''}'.isNotEmpty) Text('${logs[n]['comment']}', style: AppText.b(12.5, color: AppColors.ink3)),
                Text('${dateTime(logs[n]['created_at'])} · ${str(logs[n]['action_by_user_full_name'])} (${str(logs[n]['action_by'])})', style: AppText.b(11.5, color: AppColors.muted)),
              ]),
            ),
          ),
        ]),
    ]);
  }
}

/// ServiceReview: rate partner / engineer / delivery boy once each.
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

  /// ServiceTicketDetail.handleRating — always sends all three.
  Future<void> _submit() async {
    final i = widget.info;
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).updateServiceCallReview({
        'serviceCallID': widget.serviceCallID,
        'partnerID': i['partner_id'] ?? 0,
        'partnerRating': rating['partner'],
        'partnerReview': review['partner']!.text,
        'engineerID': i['engineer_id'] ?? 0,
        'engineerRating': rating['engineer'],
        'engineerReview': review['engineer']!.text,
        'deliveryBoyID': i['delivery_boy_id'] ?? 0,
        'deliveryBoyRating': rating['delivery_boy'],
        'deliveryBoyReview': review['delivery_boy']!.text,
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
      ('partner', 'Partner', i['partner_id']),
      ('engineer', 'Engineer', i['engineer_id']),
      ('delivery_boy', 'Delivery boy', i['delivery_boy_id']),
    ].where((w) => toInt(w.$3) != 0).toList();
    if (who.isEmpty) return const SizedBox.shrink();
    return _Section('Service reviews', [
      for (final (key, label, _) in who) ...[
        Text(label, style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w700)),
        const SizedBox(height: 6),
        if (toNum(i['${key}_ratings']) > 0) ...[
          Stars(value: toInt(i['${key}_ratings'])),
          if ('${i['${key}_review'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${i['${key}_review']}', style: AppText.b(13, color: AppColors.ink3))),
        ] else ...[
          Stars(value: rating[key]!, onChanged: (v) => setState(() => rating[key] = v)),
          const SizedBox(height: 8),
          AppField(controller: review[key]!, hint: 'Please enter your review', maxLines: 3),
          const SizedBox(height: 8),
          AppButton("Submit $label's review", height: 44, loading: busy, onTap: rating[key] == 0 ? null : _submit),
        ],
        const SizedBox(height: 14),
      ],
    ]);
  }
}

class Stars extends StatelessWidget {
  const Stars({super.key, required this.value, this.onChanged, this.size = 26});
  final int value;
  final ValueChanged<int>? onChanged;
  final double size;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var s = 1; s <= 5; s++)
          GestureDetector(
            onTap: onChanged == null ? null : () => onChanged!(s),
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: AppIcon('star', size: size, color: s <= value ? AppColors.orange : AppColors.line2, stroke: 1.4, fill: s <= value ? AppColors.orange : Colors.white),
            ),
          ),
      ]);
}
