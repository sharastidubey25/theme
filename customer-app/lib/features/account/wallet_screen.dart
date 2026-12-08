import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/payments/razorpay_flow.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/kit.dart';
import '../checkout/payment_status_screen.dart';

/// Wallet — design-html/24-wallet.html (generator: _generators/gen_wallet.py).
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
    final amount = await showModalBottomSheet<num>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => const _AddMoneySheet(),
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
      final d = fromUnix(t['created_at']);
      groups.putIfAbsent(d == null ? '-' : DateFormat('dd MMM yyyy').format(d).toUpperCase(), () => []).add(t);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          _Header(balance: loading && info.isEmpty ? null : info['amount'] ?? 0),
          Expanded(
            child: loading
                ? const Loading()
                : error != null
                    ? ErrorRetry(message: error!, onRetry: () => _load(1))
                    : RefreshIndicator(
                        color: AppColors.orange,
                        onRefresh: () => _load(1),
                        child: ListView(controller: scroll, physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 24), children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                            child: Text('TRANSACTIONS', style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
                          ),
                          if (tx.isEmpty)
                            const SizedBox(height: 260, child: EmptyState(icon: 'wallet', title: 'No transactions yet', message: 'Money you add, spend or get back appears here.')),
                          for (final e in groups.entries) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                              child: Text(e.key, style: AppText.b(11.5, color: AppColors.ink3, w: FontWeight.w600)),
                            ),
                            Container(
                              decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                              child: Column(children: [for (final (i, t) in e.value.indexed) _TxRow(t: t, divider: i > 0)]),
                            ),
                          ],
                          if (more) const Padding(padding: EdgeInsets.all(12), child: Loading()),
                        ]),
                      ),
          ),
          FootBar(child: AppButton('Add money', leading: 'plus', loading: paying, onTap: _addCredit)),
        ]),
      ),
    );
  }
}

/// Orange header: back, "Wallet", available credit, benefits line.
class _Header extends StatelessWidget {
  const _Header({required this.balance});
  final Object? balance;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 22),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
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
            Text('Wallet', style: AppText.h(22, color: Colors.white, height: 27)),
          ]),
          const SizedBox(height: 20),
          Text('Available credit', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
          const SizedBox(height: 2),
          Text(balance == null ? '—' : inr(balance), style: AppText.h(34, color: Colors.white, height: 42)),
          const SizedBox(height: 4),
          Text('Instant checkout · Faster refunds · Extra benefits', style: AppText.b(12, color: Colors.white.withValues(alpha: .88))),
        ]),
      );
}

/// Transaction row: grey +/− circle, description, "Balance ₹x · time", amount (green credit / ink debit).
class _TxRow extends StatelessWidget {
  const _TxRow({required this.t, required this.divider});
  final Map<String, dynamic> t;
  final bool divider;
  @override
  Widget build(BuildContext context) {
    final start = toNum(t['start_balance']), end = toNum(t['end_balance']);
    final up = start < end;
    final at = fromUnix(t['created_at']);
    return Row(children: [
      const SizedBox(width: 16),
      Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.bg2, shape: BoxShape.circle),
        child: AppIcon(up ? 'plus' : 'minus', size: 16, color: AppColors.ink3, stroke: 2.2),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(0, 13, 16, 13),
          decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(str(t['description']), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(['Balance ${inr(end, decimals: false)}', if (at != null) DateFormat('hh:mm a').format(at)].join(' · '), style: AppText.b(12, color: AppColors.muted)),
              ]),
            ),
            const SizedBox(width: 10),
            Text('${up ? '+' : '−'}${inr((end - start).abs(), decimals: false)}', style: AppText.b(14, color: up ? AppColors.green : AppColors.ink, w: FontWeight.w700)),
          ]),
        ),
      ),
    ]);
  }
}

/// Add money sheet: big amount field (orange underline), quick amounts, "Add ₹X".
class _AddMoneySheet extends StatefulWidget {
  const _AddMoneySheet();
  @override
  State<_AddMoneySheet> createState() => _AddMoneySheetState();
}

class _AddMoneySheetState extends State<_AddMoneySheet> {
  final c = TextEditingController();
  String? err;

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _submit() {
    final e = Validate.field(c.text, empty: 'Please enter an amount') ?? (toNum(c.text) <= 0 ? 'Please enter an amount' : null);
    if (e != null) return setState(() => err = e);
    Navigator.pop(context, toNum(c.text));
  }

  @override
  Widget build(BuildContext context) {
    final amt = toNum(c.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Center(child: SheetHandle()),
        Text('Add money', style: AppText.h(19)),
        const SizedBox(height: 4),
        Text('Money is added instantly and can be used at checkout.', style: AppText.b(13, color: AppColors.muted)),
        const SizedBox(height: 16),
        TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          onChanged: (_) => setState(() => err = null),
          onSubmitted: (_) => _submit(),
          style: AppText.h(34, height: 42),
          cursorColor: AppColors.orange,
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: AppText.h(34, color: AppColors.line2, height: 42),
            prefixIcon: Padding(padding: const EdgeInsets.only(right: 6, top: 6), child: Text('₹', style: AppText.b(22, color: AppColors.ink3, w: FontWeight.w600))),
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            errorText: err,
            isDense: true,
            contentPadding: const EdgeInsets.only(bottom: 8),
            enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.orange, width: 2)),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.orange, width: 2)),
            errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.red, width: 2)),
            focusedErrorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.red, width: 2)),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          for (final (i, v) in const [100, 500, 1000, 2000].indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  c.text = '$v';
                  err = null;
                }),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: amt == v ? AppColors.orange : AppColors.line)),
                  child: Text(inr(v, decimals: false), style: AppText.b(13, color: amt == v ? AppColors.orange : AppColors.ink2, w: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 20),
        AppButton(amt > 0 ? 'Add ${inr(amt, decimals: false)}' : 'Add money', onTap: _submit),
      ]),
    );
  }
}
