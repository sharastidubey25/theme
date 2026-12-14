import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import 'booking_state.dart';

/// master/sub-services?serviceFilter=(serviceID) (RN SelectDateTime.submitDetails).
final subServiceProvider = FutureProvider.family<Map<String, dynamic>?, (String, String)>((ref, k) async {
  final r = await ref.watch(apiProvider).getAllSubServices(serviceFilter: k.$1);
  for (final s in r.list) {
    if ('${s['id']}' == k.$2) return s;
  }
  return null;
});

/// RN: `calculatedCost = minimum_service_price * Number(`1.${cgst + sgst}`)`.
/// Kept verbatim so the amount sent to the API is identical to the RN app.
num rnTaxedCost(num price, num tax) => price * (num.tryParse('1.${tax.toInt()}') ?? 1);

class BookReviewScreen extends ConsumerStatefulWidget {
  const BookReviewScreen({super.key});
  @override
  ConsumerState<BookReviewScreen> createState() => _BookReviewScreenState();
}

class _BookReviewScreenState extends ConsumerState<BookReviewScreen> {
  bool tnc = false;
  String? tncError;
  bool busy = false;

  void _editTo(String path) {
    // pop back down the stack to the step being edited (state lives in bookingProvider)
    final router = GoRouter.of(context);
    while (router.canPop() && router.routerDelegate.currentConfiguration.uri.path != path) {
      router.pop();
    }
  }

  Future<void> _confirm() async {
    if (!tnc) return setState(() => tncError = 'Please accept the terms and condition first');
    if (!await ensureLoggedIn(context, ref, title: 'Log in to book', sub: 'One-time code by SMS. No password needed.')) return;
    if (!mounted) return;
    setState(() => busy = true);
    await ref.read(sessionProvider.notifier).refresh();
    final d = ref.read(bookingProvider);
    final user = ref.read(sessionProvider);
    final api = ref.read(apiProvider);
    if (user == null) return setState(() => busy = false);
    try {
      // SelectDateTime.submitDetails — identical payload.
      final sub = (await api.getAllSubServices(serviceFilter: d.serviceID)).list.where((s) => '${s['id']}' == '${d.subServiceID}').firstOrNull ?? {};
      final tax = toNum(sub['cgst']) + toNum(sub['sgst']);
      final cost = rnTaxedCost(toNum(sub['minimum_service_price']), tax);
      final date = DateFormat('yyyy-MM-dd').format(d.preferredDate!);
      final unixDate = d.preferredDate!.millisecondsSinceEpoch ~/ 1000; // RN DateInputBox value
      final partner = user.partnerId;
      final items = [
        {
          'serviceID': d.serviceID,
          'subServiceID': d.subServiceID,
          'productCategoryID': d.productCategoryID,
          'brandID': d.brandID,
          'description': sub['sub_service_name'],
          'preferredDate': unixDate,
          'preferredTime': d.preferredTime,
          'carbonCredit': sub['carbon_credit'] ?? 0,
          'quantity': 1,
          'cgst': sub['cgst'] ?? 0,
          'sgst': sub['sgst'] ?? 0,
          'basicServiceCharges': sub['minimum_service_price'] ?? 0,
          'totalAmount': cost,
          'paymentMethod': 'cash',
        }
      ];
      final params = <String, Object?>{
        'customerAccountType': user.raw['customer_account_type'] ?? 'individual',
        'partnerID': user.raw['partner_id'] ?? 0,
        'firmName': user.raw['firm_name'] ?? '',
        'branchID': d.branchID,
        'addressID': d.addressID,
        'address': d.address,
        'street': d.street,
        'formattedAddress': d.formattedAddress,
        'compoundAddress': d.compoundAddress,
        'taskTitle': d.taskTitle,
        'taskDescription': d.taskDescription,
        'lat': d.lat,
        'long': d.long,
        'countryID': 101,
        'stateID': d.stateID,
        'cityID': d.cityID,
        'totalAmount': cost,
        'totalDiscount': 0,
        'pincode': d.pincode,
        'customerCallType': (partner != 0 && '$partner' != '0' && '$partner' != '') ? 'partner_customer' : 'fixpapa_direct',
        'callType': user.amcStatus == 'active' ? 'amc' : 'normal',
        'amcCallType': '',
        'preferredDate': date,
        'preferredTime': d.preferredTime,
        'alternativeMobile': d.alternativeMobile,
        'alternativePersonName': d.alternativePersonName,
        'serviceCallItems': items,
      };
      final res = await api.createServiceCall(params);
      final id = res.map['serviceCallID'];
      // The booking is saved from here on: a failed photo upload must not send the customer back to Confirm (second booking).
      if (d.images.isNotEmpty) {
        try {
          await api.uploadServiceCallImages(serviceCallID: id, paths: List.of(d.images));
        } catch (_) {
          if (mounted) toast(context, 'Booking saved, but the photos were not uploaded', error: true);
        }
      }
      if (!mounted) return;
      final summary = {
        'serviceCallID': id,
        'device': d.deviceLabel,
        'problem': '${d.service?['service_name'] ?? ''}'.trim(),
        'when': '${DateFormat('EEE, d MMM').format(d.preferredDate!)} · ${prettySlot(d.preferredTime)}',
      };
      d.reset();
      context.go('/book/done', extra: summary);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(bookingProvider);
    if (d.service == null || d.preferredDate == null) {
      return const Scaffold(body: SafeArea(child: EmptyState(icon: 'info', title: 'Booking incomplete', message: 'Please start again.')));
    }
    final sub = ref.watch(subServiceProvider(('${d.serviceID}', '${d.subServiceID}')));
    final s = sub.valueOrNull;
    final base = s == null ? d.price : toNum(s['minimum_service_price']);
    final cg = toNum(s?['cgst'] ?? d.service?['cgst']), sg = toNum(s?['sgst'] ?? d.service?['sgst']);
    final total = rnTaxedCost(base, cg + sg);
    final gst = total - base;
    final issue = [d.taskTitle, if (d.images.isNotEmpty) '${d.images.length} photo${d.images.length > 1 ? 's' : ''}'].join(' · ');
    final when = '${DateFormat('EEE, d MMM').format(d.preferredDate!)} · ${prettySlot(d.preferredTime)}';
    return BookScaffold(
      step: 3,
      footer: PriceFoot(k: 'Total', v: inr2(total), button: AppButton('Confirm booking', icon: 'check', loading: busy, onTap: _confirm)),
      children: [
        const BookTitle('Review & confirm'),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            InfoRow(icon: d.art == 'desktop' ? 'desktop' : (d.art == 'printer' ? 'printer' : (d.art == 'cctv' ? 'cctv' : 'laptop')), k: 'Device', v: d.deviceLabel, action: 'Edit', onAction: () => _editTo('/book'), divider: false),
            InfoRow(icon: 'wrench', k: 'Problem', v: '${d.service?['service_name'] ?? ''}'.trim(), action: 'Edit', onAction: () => _editTo('/book/problem')),
            InfoRow(icon: 'doc', k: 'Issue', v: issue, action: 'Edit', onAction: () => _editTo('/book/issue')),
            InfoRow(icon: 'pin', k: 'Address', v: d.addressLine, action: 'Edit', onAction: () => _editTo('/book/address')),
            InfoRow(icon: 'calendar', k: 'Visit', v: when, action: 'Edit', onAction: () => _editTo('/book/when')),
            if (d.alternativePersonName.isNotEmpty || d.alternativeMobile.isNotEmpty)
              InfoRow(icon: 'user', k: 'Contact at visit', v: [d.alternativePersonName, d.alternativeMobile].where((x) => x.isNotEmpty).join(' · ')),
          ]),
        ),
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            _billRow('${s?['sub_service_name'] ?? d.service?['primary_sub_service_name'] ?? 'Diagnosis'} charge'.trim(), inr2(base)),
            const SizedBox(height: 10),
            _billRow('GST (CGST ${cg.toInt()}% + SGST ${sg.toInt()}%)', inr2(gst)),
            const SizedBox(height: 10),
            Container(height: 1, color: AppColors.disabled),
            const SizedBox(height: 10),
            Row(children: [Text('Total', style: AppText.h(16)), const Spacer(), Text(inr2(total), style: AppText.h(16))]),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const AppIcon('wallet', size: 16, color: AppColors.green, stroke: 2),
          const SizedBox(width: 8),
          Text('Pay by cash after the visit', style: AppText.b(12.5, color: AppColors.green, w: FontWeight.w600)),
        ]),
        const SizedBox(height: 14),
        CheckBoxRow(
          value: tnc,
          error: tncError,
          onChanged: (v) => setState(() { tnc = v; tncError = null; }),
          child: Text.rich(TextSpan(style: AppText.b(12.5, color: AppColors.ink3), children: [
            const TextSpan(text: 'I have read and accept the '),
            WidgetSpan(child: LinkText('Terms & Conditions', size: 12.5, onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl)))),
          ])),
        ),
      ],
    );
  }

  Widget _billRow(String k, String v) => Row(children: [
        Expanded(child: Text(k, style: AppText.b(13.5, color: AppColors.ink3))),
        Text(v, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
      ]);
}
