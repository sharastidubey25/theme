import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/kit.dart';
import '../checkout/payment_status_screen.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});
  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  Map<String, dynamic> info = {};
  final tx = <Map<String, dynamic>>[];
  int page = 1;
  bool hasNext = false, loading = true, more = false, paying = false;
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

  Future<void> _load(int p) async {
    setState(() {
      if (p == 1) {
        loading = true;
        error = null;
      } else {
        more = true;
      }
    });
    try {
      final d = (await ref.read(apiProvider).getWalletTransactions(page: p)).map;
      final t = d['transactions'] is Map ? d['transactions'] as Map : const {};
      if (!mounted) return;
      setState(() {
        if (p == 1) tx.clear();
        tx.addAll(asList(t['items']));
        info = d['information'] is Map ? Map<String, dynamic>.from(d['information'] as Map) : {};
        page = p;
        hasNext = t['paginator'] is Map && t['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
    }
  }

  /// Wallet.handleAddCredit → createOrder (orderType "wallet").
  Future<void> _addCredit() async {
    final c = TextEditingController();
    String? err;
    final amount = await showModalBottomSheet<num>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: SheetHandle()),
            Text('Add credit to wallet', style: AppText.h(19)),
            const SizedBox(height: 4),
            Text('Enter how much you want to add to the wallet', style: AppText.b(13, color: AppColors.ink3)),
            const SizedBox(height: 14),
            AppField(controller: c, hint: 'Enter amount', keyboard: TextInputType.number, digitsOnly: true, prefix: Text('₹  ', style: AppText.h(16)), error: err, autofocus: true),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [for (final v in [100, 500, 1000, 2000]) PillChip('₹$v', onTap: () => set(() => c.text = '$v'))]),
            const SizedBox(height: 16),
            AppButton('Add credit', onTap: () {
              final e = Validate.field(c.text, empty: 'Please enter cost') ?? (toNum(c.text) <= 0 ? 'Please enter cost' : null);
              if (e != null) return set(() => err = e);
              Navigator.pop(ctx, toNum(c.text));
            }),
          ]),
        ),
      ),
    );
    if (amount == null || !mounted) return;
    setState(() => paying = true);
    final res = await payWithRazorpay(context, ref, {
      'amcPlanID': 0,
      'orderType': 'wallet',
      'discount': 0,
      'duration': 1,
      'amountBeforeDiscount': amount,
      'orderAmount': amount,
    });
    if (!mounted) return;
    setState(() => paying = false);
    if (res != null) {
      await context.push('/payment-status', extra: PaymentStatusArgs(kind: PaymentKind.wallet, body: res));
      _load(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    // RN grouped transactions by local date.
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final t in tx) {
      groups.putIfAbsent(date(t['created_at']), () => []).add(t);
    }
    return PageFrame(
      title: 'Wallet',
      footer: FootBar(child: AppButton('Add wallet credit', leading: 'plus', loading: paying, onTap: _addCredit)),
      body: loading
          ? const Loading()
          : error != null
              ? ErrorRetry(message: error!, onRetry: () => _load(1))
              : RefreshIndicator(
                  onRefresh: () => _load(1),
                  child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(colors: [AppColors.ink, Color(0xFF16254A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Available FixPapa credit', style: AppText.b(13, color: AppColors.muted)),
                        const SizedBox(height: 6),
                        Text(inr(info['amount'] ?? 0), style: AppText.h(32, color: Colors.white)),
                        const SizedBox(height: 14),
                        Row(children: [
                          for (final (i, t) in [('bolt', 'Instant checkout'), ('refresh', 'Faster refund'), ('gift', 'Other benefits')])
                            Expanded(
                              child: Row(children: [
                                AppIcon(i, size: 15, color: AppColors.orange),
                                const SizedBox(width: 5),
                                Flexible(child: Text(t, style: AppText.b(11.5, color: Colors.white, w: FontWeight.w500))),
                              ]),
                            ),
                        ]),
                      ]),
                    ),
                    const FieldLabel('Transactions', top: 22),
                    if (tx.isEmpty) const EmptyState(icon: 'wallet', title: 'No transactions yet'),
                    for (final e in groups.entries) ...[
                      Padding(padding: const EdgeInsets.only(top: 8, bottom: 8), child: Text(e.key, style: AppText.b(12, color: AppColors.muted, w: FontWeight.w700))),
                      for (final t in e.value)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(color: toNum(t['start_balance']) < toNum(t['end_balance']) ? AppColors.greenSoft : AppColors.redSoft, shape: BoxShape.circle),
                              alignment: Alignment.center,
                              child: AppIcon(toNum(t['start_balance']) < toNum(t['end_balance']) ? 'plus' : 'minus', size: 18, color: toNum(t['start_balance']) < toNum(t['end_balance']) ? AppColors.green : AppColors.red, stroke: 2.4),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(str(t['description']), style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
                                Text('Available credit ${inr(t['end_balance'])}', style: AppText.b(12, color: AppColors.muted)),
                              ]),
                            ),
                            Text(
                              '${toNum(t['start_balance']) < toNum(t['end_balance']) ? '+' : '−'}${inr((toNum(t['end_balance']) - toNum(t['start_balance'])).abs())}',
                              style: AppText.b(13.5, color: toNum(t['start_balance']) < toNum(t['end_balance']) ? AppColors.green : AppColors.red, w: FontWeight.w700),
                            ),
                          ]),
                        ),
                    ],
                    if (more) const Padding(padding: EdgeInsets.all(12), child: Loading()),
                  ]),
                ),
    );
  }
}
