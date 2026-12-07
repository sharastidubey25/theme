import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import '../book_repair/booking_state.dart';
import '../checkout/payment_status_screen.dart';

final _amcPlansProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllAMCs()).list);

final _amcBrandsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllBrands(highlighted: 1)).list);

/// FAQs about AMC (master/faqs searched for "AMC").
final _amcFaqsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getFAQs(searchFilter: 'AMC')).list);

/// Company numbers shown under the header (from the old AMC screen).
const _stats = [('1K+', 'B2B clients'), ('2K+', 'B2C clients'), ('850+', 'Engineers'), ('14K+', 'Partners'), ('500+', 'Brands')];

Map<String, dynamic> _detailsOf(Map<String, dynamic> plan) => plan['plan_details'] is Map ? Map<String, dynamic>.from(plan['plan_details'] as Map) : <String, dynamic>{};

/// "Upto 100 Unites" → "Up to 100 devices".
String _devices(Object? v) => str(v).replaceAll(RegExp(r'Upto', caseSensitive: false), 'Up to').replaceAll(RegExp(r'Unites?|Units?', caseSensitive: false), 'devices');

/// Plan detail keys RN rendered as ✓/✗ instead of "key : value".
const _boolKeys = {'OnSiteSupport', 'DiscountOnRefurbished', 'HealthReport', 'ReportHistory', 'MultiLocationInSameCity', 'DedicatedEngineer'};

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

  void _details(Map<String, dynamic> plan) {
    final d = _detailsOf(plan);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .85),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), children: [
              Text('${plan['plan_name']} plan', style: AppText.h(20)),
              const SizedBox(height: 6),
              Text(inr(plan['price'], decimals: false), style: AppText.h(28, color: AppColors.orange)),
              Text('Excluding taxes · ${plan['valid_for']} month(s)', style: AppText.b(12.5, color: AppColors.ink3)),
              const Divider(height: 28),
              for (final k in d.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _boolKeys.contains(k)
                        ? AppIcon(('${d[k]}' == 'true') ? 'check' : 'x', size: 18, color: ('${d[k]}' == 'true') ? AppColors.green : AppColors.red, stroke: 2.4)
                        : const AppIcon('check', size: 18, color: AppColors.green, stroke: 2.4),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(_boolKeys.contains(k) ? (enumAMCPlans[k] ?? k) : '${enumAMCPlans[k] ?? k}: ${d[k]}', style: AppText.b(13.5, color: AppColors.ink2, height: 19)),
                    ),
                  ]),
                ),
            ]),
          ),
          FootBar(
            child: Row(children: [
              Expanded(child: AppButton('Close', kind: BtnKind.ghost, onTap: () => Navigator.pop(ctx))),
              const SizedBox(width: 10),
              Expanded(child: AppButton('Choose plan', onTap: () {
                Navigator.pop(ctx);
                _choose(plan);
              })),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(_amcPlansProvider);
    final brands = ref.watch(_amcBrandsProvider);
    final faqs = ref.watch(_amcFaqsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(children: [
          ListView(padding: const EdgeInsets.only(bottom: 32), children: [
            const _Header(),
            const SizedBox(height: 16),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _stats.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => Container(
                  width: 104,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(16)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_stats[i].$1, style: AppText.h(20, color: AppColors.orange)),
                    Text(_stats[i].$2, style: AppText.b(12, color: AppColors.ink2, w: FontWeight.w500)),
                  ]),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 26, 16, 0),
              child: SectionHeader('Prepaid plans', sub: 'Service packages · non-comprehensive IT support'),
            ),
            plans.when(
              loading: () => const Padding(padding: EdgeInsets.all(40), child: Loading()),
              error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_amcPlansProvider)),
              data: (list) => SizedBox(
                height: 328,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _PlanCard(plan: list[i], top: i == 0, onChoose: () => _choose(list[i]), onDetails: () => _details(list[i])),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
              child: SectionHeader('Brands we deal in', action: 'View all', onAction: () => context.push('/brands')),
            ),
            brands.when(
              loading: () => const SizedBox(height: 100),
              error: (_, _) => const SizedBox.shrink(),
              data: (l) => SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                  itemCount: l.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, i) {
                    final b = l[i];
                    return GestureDetector(
                      onTap: () => context.push('/products?brand=${Uri.encodeComponent('${b['brand_name']}')}&title=${Uri.encodeComponent('${b['brand_name']}')}'),
                      child: SizedBox(
                        width: 68,
                        child: Column(children: [
                          Container(
                            width: 68,
                            height: 68,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.line),
                              boxShadow: const [BoxShadow(color: Color(0x120B1220), blurRadius: 16, offset: Offset(0, 6))],
                            ),
                            child: ClipOval(child: NetImg(brandLogo(b), fit: BoxFit.contain, bg: Colors.white)),
                          ),
                          const SizedBox(height: 8),
                          Text(str(b['brand_name']).trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w500)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ),
            const Padding(padding: EdgeInsets.fromLTRB(16, 24, 16, 0), child: SectionHeader('Frequently asked questions')),
            faqs.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Loading()),
              error: (_, _) => const SizedBox.shrink(),
              data: (l) => _FaqList(items: l),
            ),
          ]),
          if (busy) const ColoredBox(color: Color(0x66FFFFFF), child: Loading(message: 'Preparing payment')),
        ]),
      ),
    );
  }
}

/// Light-orange header: back, title, headline, tag, tilted AMC photo.
class _Header extends StatelessWidget {
  const _Header();
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFF1E6), Color(0xFFFFDDC2)])),
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            GestureDetector(
              onTap: () => context.canPop() ? context.pop() : context.go('/'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFFD3B0))),
                alignment: Alignment.center,
                child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
              ),
            ),
            const SizedBox(width: 12),
            Text('AMC plans', style: AppText.h(17)),
          ]),
          SizedBox(
            height: 150,
            child: Stack(children: [
              Positioned(
                right: 0,
                top: 16,
                child: Transform.rotate(
                  angle: 0.05,
                  child: Container(
                    width: 132,
                    height: 112,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 18, offset: Offset(0, 8))],
                    ),
                    child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.asset('assets/images/banners/amc.jpg', fit: BoxFit.cover)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Exclusive discounts\non AMC service\npackages', style: AppText.h(22, height: 28)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Text('Non-comprehensive IT support', style: AppText.b(12, color: AppColors.orange, w: FontWeight.w600)),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      );
}

/// One plan in the sideways row: name, price + GST, tenure, 4 key features, Choose / details.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.top, required this.onChoose, required this.onDetails});
  final Map<String, dynamic> plan;
  final bool top;
  final VoidCallback onChoose, onDetails;
  @override
  Widget build(BuildContext context) {
    final d = _detailsOf(plan);
    final dedicated = '${d['DedicatedEngineer']}' == 'true';
    final feats = <(bool, String)>[
      (true, _devices(d['CoveredDevices'])),
      (true, str(d['TotalServiceCalls'])),
      (true, 'Engineer visit ${str(d['EngineerVisitTime']).toLowerCase()}'),
      (dedicated, dedicated ? 'Dedicated engineer' : 'No dedicated engineer'),
    ];
    return Container(
      width: 252,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: top ? AppColors.orangeSoft : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: top ? AppColors.orange : AppColors.line, width: top ? 1.6 : 1),
        boxShadow: const [BoxShadow(color: Color(0x0F0B1220), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(str(plan['plan_name']), style: AppText.h(18))),
          if (top)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(8)),
              child: Text('Most coverage', style: AppText.b(10.5, color: Colors.white, w: FontWeight.w700)),
            ),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(inr(plan['price'], decimals: false), style: AppText.h(26)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('+ GST', style: AppText.b(12, color: AppColors.ink3))),
        ]),
        Text('${plan['valid_for']} months', style: AppText.b(12.5, color: AppColors.ink3, w: FontWeight.w500)),
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.line),
        const SizedBox(height: 12),
        for (final (ok, t) in feats)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AppIcon(ok ? 'check' : 'x', size: 16, color: ok ? AppColors.green : AppColors.muted, stroke: 2.6),
              const SizedBox(width: 8),
              Expanded(child: Text(t, maxLines: 2, style: AppText.b(12.5, color: ok ? AppColors.ink2 : AppColors.muted, height: 17))),
            ]),
          ),
        const Spacer(),
        AppButton('Choose plan', height: 44, onTap: onChoose),
        const SizedBox(height: 8),
        Center(child: LinkText('View all details', size: 12.5, onTap: onDetails)),
      ]),
    );
  }
}

/// FAQ card: first 4 questions, "View all n questions" expands the rest.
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        for (final f in l) _Faq(q: str(f['title']), a: str(f['description'])),
        if (widget.items.length > 4)
          GestureDetector(
            onTap: () => setState(() => all = !all),
            child: Container(
              margin: const EdgeInsets.only(top: 4),
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(19), border: Border.all(color: AppColors.line2)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(all ? 'Show less' : 'View all ${widget.items.length} questions', style: AppText.b(13, color: AppColors.ink, w: FontWeight.w600)),
                const SizedBox(width: 6),
                RotatedBox(quarterTurns: all ? 2 : 0, child: const AppIcon('down', size: 15, color: AppColors.ink, stroke: 2.2)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Tap-to-open FAQ row.
class _Faq extends StatefulWidget {
  const _Faq({required this.q, required this.a});
  final String q, a;
  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  bool open = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => setState(() => open = !open),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: open ? Colors.white : AppColors.bg2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: open ? const Color(0xFFFFD3B0) : AppColors.bg2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(widget.q, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600, height: 19)))),
              const SizedBox(width: 10),
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: AppIcon(open ? 'minus' : 'plus', size: 14, color: AppColors.orange, stroke: 2.6),
              ),
            ]),
            if (open && widget.a.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(widget.a.replaceAll(RegExp(r'<[^>]*>'), '').trim(), style: AppText.b(13, color: AppColors.ink3, height: 19)),
            ],
          ]),
        ),
      );
}
