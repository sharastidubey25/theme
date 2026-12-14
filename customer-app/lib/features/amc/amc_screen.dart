import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import '../book_repair/booking_state.dart';
import '../checkout/payment_status_screen.dart';
import '../shop/product_detail_screen.dart' show htmlToText;

final _amcPlansProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllAMCs()).list);

final _amcBrandsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllBrands(highlighted: 1)).list);

/// FAQs about AMC (master/faqs searched for "AMC").
final _amcFaqsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getFAQs(searchFilter: 'AMC')).list);

/// Company numbers shown under the header (from the old AMC screen).
const _stats = [('office', '1K+', 'B2B clients'), ('user', '2K+', 'B2C clients'), ('wrench', '850+', 'Engineers'), ('star', '14K+', 'Partners')];

Map<String, dynamic> _detailsOf(Map<String, dynamic> plan) => plan['plan_details'] is Map ? Map<String, dynamic>.from(plan['plan_details'] as Map) : <String, dynamic>{};

class AmcScreen extends ConsumerStatefulWidget {
  const AmcScreen({super.key});
  @override
  ConsumerState<AmcScreen> createState() => _AmcScreenState();
}

class _AmcScreenState extends ConsumerState<AmcScreen> {
  bool busy = false;

  /// AMC.createOrder — orderType "amc_plan", price × 1.18 (GST), duration = valid_for.
  Future<void> _choose(Map<String, dynamic> plan) async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    setState(() => busy = true);
    final res = await payWithRazorpay(context, ref, {
      'amcPlanID': plan['id'],
      'orderType': 'amc_plan',
      'discount': 0,
      'duration': plan['valid_for'],
      'amountBeforeDiscount': toNum(plan['price']) * 1.18,
      'orderAmount': toNum(plan['price']) * 1.18,
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (res != null) context.push('/payment-status', extra: PaymentStatusArgs(kind: PaymentKind.amc, body: res));
  }

  int sel = 0;

  Widget _label(String t, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(children: [
          Expanded(child: Text(t, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6))),
          if (action != null) GestureDetector(onTap: onAction, child: Text(action, style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(_amcPlansProvider);
    final brands = ref.watch(_amcBrandsProvider);
    final faqs = ref.watch(_amcFaqsProvider);
    final list = plans.valueOrNull ?? const <Map<String, dynamic>>[];
    final plan = list.isEmpty ? null : list[sel.clamp(0, list.length - 1)];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Stack(children: [
          Column(children: [
            const _Bar(),
            Expanded(
              child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                // header with the stats card floating over its bottom edge
                Stack(children: [
                  const Column(children: [_Header(), SizedBox(height: 62)]),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(0, 14, 0, 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [BoxShadow(color: Color(0x140B1220), blurRadius: 24, offset: Offset(0, 10))],
                      ),
                      child: IntrinsicHeight(
                        child: Row(children: [
                          for (final (i, (icon, v, l)) in _stats.indexed) ...[
                            if (i > 0) const VerticalDivider(width: 1, color: AppColors.line),
                            Expanded(
                              child: Column(children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                                  child: AppIcon(icon, size: 15, color: AppColors.orange, stroke: 2),
                                ),
                                const SizedBox(height: 6),
                                Text(v, style: AppText.h(17, height: 22)),
                                Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11, color: AppColors.ink3)),
                              ]),
                            ),
                          ],
                        ]),
                      ),
                    ),
                  ),
                ]),
                _label('CHOOSE A PLAN'),
                plans.when(
                  loading: () => const Padding(padding: EdgeInsets.all(40), child: Loading()),
                  error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_amcPlansProvider)),
                  data: (l) => l.isEmpty
                      ? const SizedBox(height: 200, child: EmptyState(icon: 'shield', title: 'No plans right now'))
                      : Column(children: [
                          // plan tabs
                          Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                            child: Row(children: [
                              for (final (i, p) in l.indexed)
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() => sel = i),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i == sel ? AppColors.orange : Colors.transparent, width: 2.5))),
                                      child: Text(str(p['plan_name']),
                                          maxLines: 1, overflow: TextOverflow.ellipsis,
                                          style: AppText.b(13.5, color: i == sel ? AppColors.orange : AppColors.ink3, w: i == sel ? FontWeight.w700 : FontWeight.w600)),
                                    ),
                                  ),
                                ),
                            ]),
                          ),
                          _PlanBlock(plan: l[sel.clamp(0, l.length - 1)], top: sel == 0),
                        ]),
                ),
                _label('BRANDS WE DEAL IN', action: 'View all ›', onAction: () => context.push('/brands')),
                brands.when(
                  loading: () => const SizedBox(height: 96),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (l) => SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                      itemCount: l.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (_, i) {
                        final b = l[i];
                        final name = str(b['brand_name']).trim();
                        return GestureDetector(
                          onTap: () => context.push('/products?brand=${Uri.encodeComponent(name)}&title=${Uri.encodeComponent(name)}'),
                          child: SizedBox(
                            width: 64,
                            child: Column(children: [
                              Container(
                                width: 64,
                                height: 64,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.line)),
                                child: ClipOval(child: NetImg(brandLogo(b), fit: BoxFit.contain, bg: Colors.white)),
                              ),
                              const SizedBox(height: 6),
                              Text(name.isEmpty ? '' : name[0].toUpperCase() + name.substring(1).toLowerCase(),
                                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11.5, color: AppColors.ink2)),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                faqs.when(
                  loading: () => const Padding(padding: EdgeInsets.all(24), child: Loading()),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (l) => l.isEmpty ? const SizedBox.shrink() : Column(children: [_label('FREQUENTLY ASKED'), _FaqList(items: l)]),
                ),
              ]),
            ),
            // sticky price + choose bar
            if (plan != null)
              Container(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                        Text(inr(plan['price'], decimals: false), style: AppText.h(19, height: 24)),
                        const SizedBox(width: 4),
                        Text('+ GST', style: AppText.b(12, color: AppColors.ink3)),
                      ]),
                      Text('${str(plan['plan_name'])} · ${plan['valid_for']} months', style: AppText.b(11.5, color: AppColors.muted)),
                    ]),
                  ),
                  AppButton('Choose ${str(plan['plan_name'])}', height: 50, expand: false, onTap: busy ? null : () => _choose(plan)),
                ]),
              ),
          ]),
          if (busy) const ColoredBox(color: Color(0x66FFFFFF), child: Loading(message: 'Preparing payment')),
        ]),
      ),
    );
  }
}

/// Fixed orange bar: back, title, subtitle; the rest of the header scrolls under it.
class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) => TopBar(
        child: Row(children: [
            GestureDetector(
              onTap: () => context.canPop() ? context.pop() : context.go('/'),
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
                Text('AMC plans', style: AppText.h(22, color: Colors.white, height: 27)),
                Text('Annual maintenance for your IT', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
              ]),
            ),
          ]),
      );
}

/// Orange header under the fixed bar: headline, "Non-comprehensive IT support".
class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 50),
        decoration: const BoxDecoration(gradient: orangeBar),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text('Exclusive discounts on AMC service packages', style: AppText.h(21, color: Colors.white, height: 27)),
          ),
          const SizedBox(height: 8),
          Row(children: [
            const AppIcon('shield', size: 14, color: Colors.white, stroke: 2),
            const SizedBox(width: 6),
            Text('Non-comprehensive IT support', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .92), w: FontWeight.w600)),
          ]),
        ]),
      );
}

String _firstNum(Object? v) => RegExp(r'\d+').firstMatch(str(v, ''))?.group(0) ?? str(v);

/// "within 12 Hours" → "12 hrs", "between 24-48 Hours" → "24–48 hrs".
String _visit(Object? v) {
  final n = RegExp(r'\d+').allMatches(str(v, '')).map((m) => m.group(0)!).toList();
  return n.isEmpty ? str(v) : '${n.join('–')} hrs';
}

/// "3 Months, Total duration 15 Months" → "incl. 3 months extra" ("0 Days" → "").
String _extra(Object? v) {
  final m = RegExp(r'(\d+)\s*(\w+)').firstMatch(str(v, ''));
  return m == null || m.group(1) == '0' ? '' : 'incl. ${m.group(1)} ${m.group(2)!.toLowerCase()} extra';
}

/// ✓/✗ rows in display order.
const _boolRows = [
  ('OnSiteSupport', 'On-site support'),
  ('DedicatedEngineer', 'Dedicated engineer'),
  ('HealthReport', 'Health report of all devices'),
  ('ReportHistory', 'Service report history'),
  ('MultiLocationInSameCity', 'Multiple locations in the same city'),
  ('DiscountOnRefurbished', 'Discount on refurbished products'),
];

/// The selected plan: name, price + GST, tenure, key numbers, ✓/✗ features, covered gadgets, extra call charge.
class _PlanBlock extends StatelessWidget {
  const _PlanBlock({required this.plan, required this.top});
  final Map<String, dynamic> plan;
  final bool top;
  @override
  Widget build(BuildContext context) {
    final d = _detailsOf(plan);
    final tenure = ['${plan['valid_for']} months', _extra(d['AdditionalTenure'])].where((e) => e.isNotEmpty).join(' · ');
    final nums = [(_firstNum(d['CoveredDevices']), 'devices'), (_firstNum(d['TotalServiceCalls']), 'service calls'), (_visit(d['EngineerVisitTime']), 'engineer visit')];
    Widget info(String label, String text) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.only(top: 12),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: AppText.b(11, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .4)),
            const SizedBox(height: 2),
            Text(text, style: AppText.b(12.5, color: AppColors.ink3, height: 18)),
          ]),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(str(plan['plan_name']), style: AppText.h(19)),
          if (top) ...[const SizedBox(width: 10), Text('Most coverage', style: AppText.b(12, color: AppColors.orange, w: FontWeight.w700))],
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(inr(plan['price'], decimals: false), style: AppText.h(30, height: 36)),
          const SizedBox(width: 6),
          Text('+ GST', style: AppText.b(13, color: AppColors.ink3)),
        ]),
        Text(tenure, style: AppText.b(12.5, color: AppColors.muted)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
          child: IntrinsicHeight(
            child: Row(children: [
              for (final (i, (v, l)) in nums.indexed) ...[
                if (i > 0) const VerticalDivider(width: 1, color: AppColors.line),
                Expanded(
                  child: Column(children: [
                    Text(v, style: AppText.h(16, height: 21)),
                    Text(l, style: AppText.b(11, color: AppColors.muted)),
                  ]),
                ),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 14),
        for (final (k, l) in _boolRows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              AppIcon('${d[k]}' == 'true' ? 'check' : 'x', size: 16, color: '${d[k]}' == 'true' ? AppColors.ink3 : AppColors.line2, stroke: 2.4),
              const SizedBox(width: 10),
              Expanded(child: Text(l, style: AppText.b(13.5, color: '${d[k]}' == 'true' ? AppColors.ink : AppColors.muted))),
            ]),
          ),
        if (str(d['CoveredGadgets'], '').isNotEmpty) info('COVERS', str(d['CoveredGadgets'])),
        if (str(d['AdditionalChargePerCall'], '').isNotEmpty) info('EXTRA CALL', '${inr(d['AdditionalChargePerCall'], decimals: false)} per call after the included calls'),
      ]),
    );
  }
}

/// FAQ rows in one white block: first 4, "View all n questions" shows the rest.
class _FaqList extends StatefulWidget {
  const _FaqList({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  State<_FaqList> createState() => _FaqListState();
}

class _FaqListState extends State<_FaqList> {
  bool all = false;
  @override
  Widget build(BuildContext context) {
    final l = all ? widget.items : widget.items.take(4).toList();
    return Container(
      decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
      child: Column(children: [
        for (final (i, f) in l.indexed) _Faq(q: str(f['title']), a: str(f['description']), divider: i > 0),
        if (widget.items.length > 4)
          InkWell(
            onTap: () => setState(() => all = !all),
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
              child: Text(all ? 'Show less' : 'View all ${widget.items.length} questions', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
            ),
          ),
      ]),
    );
  }
}

/// Tap-to-open FAQ row.
class _Faq extends StatefulWidget {
  const _Faq({required this.q, required this.a, required this.divider});
  final String q, a;
  final bool divider;
  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  bool open = false;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => setState(() => open = !open),
        child: Container(
          margin: const EdgeInsets.only(left: 16),
          padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
          decoration: BoxDecoration(border: widget.divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(widget.q, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600, height: 19))),
              const SizedBox(width: 10),
              AnimatedRotation(turns: open ? .5 : 0, duration: const Duration(milliseconds: 180), child: const AppIcon('down', size: 16, color: AppColors.muted, stroke: 2.2)),
            ]),
            if (open) ...[
              const SizedBox(height: 6),
              Text(htmlToText(widget.a), style: AppText.b(13, color: AppColors.ink3, height: 19)),
            ],
          ]),
        ),
      );
}
