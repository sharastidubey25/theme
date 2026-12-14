import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'addresses_common.dart';

// ============================================================== Addresses / Firm branches list — design-html/26-addresses.html (generator: _generators/gen_addresses.py)
final _addressListProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, AddressKind>((ref, k) async {
  final api = ref.watch(apiProvider);
  final r = k == AddressKind.address ? await api.getAllCustomerAddress() : await api.getAllCustomerBranch();
  return r.list;
});

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key, required this.kind});
  final AddressKind kind;

  bool get _branch => kind == AddressKind.branch;

  /// Addresses.updateCustomerAddressStatus / FirmBranches.updateBranchStatus.
  Future<void> _toggle(BuildContext context, WidgetRef ref, Map<String, dynamic> item) async {
    final deleted = '${item['is_deleted']}' == '1';
    final ok = await confirm(context, message: deleted ? 'Restore this ${_branch ? 'branch' : 'address'}?' : 'Remove this ${_branch ? 'branch' : 'address'}?', danger: !deleted);
    if (!ok || !context.mounted) return;
    try {
      final api = ref.read(apiProvider);
      final status = deleted ? 'active' : 'deleted';
      _branch ? await api.updateBranchStatus(branchID: item['id'], status: status) : await api.updateCustomerAddressStatus(addressID: item['id'], status: status);
      if (context.mounted) toast(context, _branch ? 'Branch status updated' : 'Address status updated');
      ref.invalidate(_addressListProvider(kind));
      ref.read(sessionProvider.notifier).refresh();
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, [Map<String, dynamic>? a]) async {
    await context.push(_branch ? '/branch' : '/address', extra: a);
    ref.invalidate(_addressListProvider(kind));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_addressListProvider(kind));
    final items = list.valueOrNull ?? const <Map<String, dynamic>>[];
    final active = [for (final a in items) if ('${a['is_deleted']}' != '1') a];
    final removed = [for (final a in items) if ('${a['is_deleted']}' == '1') a];
    final noun = _branch ? 'branch' : 'address';
    final plural = _branch ? 'branches' : 'addresses';
    Widget label(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(t, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
        );
    Widget block(List<Map<String, dynamic>> rows) => Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
          child: Column(children: [
            for (final (i, a) in rows.indexed)
              _AddressRow(
                a: a,
                branch: _branch,
                divider: i > 0,
                onEdit: () => _edit(context, ref, a),
                onToggle: () => _toggle(context, ref, a),
              ),
          ]),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Row(children: [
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
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_branch ? 'Firm branches' : 'Saved addresses', style: AppText.h(22, color: Colors.white, height: 27)),
                  if (list.hasValue) Text('${active.length} ${active.length == 1 ? noun : plural}', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.orange,
              onRefresh: () => ref.refresh(_addressListProvider(kind).future),
              child: list.when(
                loading: () => const Loading(),
                error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_addressListProvider(kind))),
                data: (_) => items.isEmpty
                    ? ListView(children: [
                        SizedBox(height: 360, child: EmptyState(icon: _branch ? 'office' : 'pin', title: _branch ? 'No branches yet' : 'No saved addresses', message: 'Add one to book faster.')),
                      ])
                    : ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 24), children: [
                        if (active.isNotEmpty) ...[label('ACTIVE'), block(active)],
                        if (removed.isNotEmpty) ...[label('REMOVED'), block(removed)],
                      ]),
              ),
            ),
          ),
          FootBar(child: AppButton(_branch ? 'Add new branch' : 'Add new address', leading: 'plus', onTap: () => _edit(context, ref))),
        ]),
      ),
    );
  }
}

/// Plain row: grey pin/office circle, title (+ Primary), address lines, Edit / Remove (or Restore) text links.
class _AddressRow extends StatelessWidget {
  const _AddressRow({required this.a, required this.branch, required this.divider, required this.onEdit, required this.onToggle});
  final Map<String, dynamic> a;
  final bool branch, divider;
  final VoidCallback onEdit, onToggle;
  @override
  Widget build(BuildContext context) {
    final deleted = '${a['is_deleted']}' == '1';
    final primary = !branch && '${a['is_default']}' == '1';
    final place = [str(a['city_name'], ''), str(a['state_name'], '')].where((e) => e.isNotEmpty).join(', ');
    final lines = [
      if (branch) str(a['address'], ''),
      [place, str(a['pincode'], '')].where((e) => e.isNotEmpty).join(' · '),
      if (branch && a['full_name'] != null) [str(a['full_name'], ''), if (str(a['mobile'], '').isNotEmpty) '+91 ${str(a['mobile'])}'].join(' · '),
      if (!branch && !deleted && fromUnix(a['created_at']) != null) 'Added ${date(a['created_at'])}',
    ].where((e) => e.isNotEmpty);
    Widget link(String t, VoidCallback onTap, {bool orange = false}) => GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.only(right: 18, top: 4, bottom: 4),
            child: Text(t, style: AppText.b(13, color: orange ? AppColors.orange : AppColors.ink3, w: orange ? FontWeight.w700 : FontWeight.w600)),
          ),
        );
    return Opacity(
      opacity: deleted ? .6 : 1,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(width: 16),
        Container(
          margin: const EdgeInsets.only(top: 14),
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.bg2, shape: BoxShape.circle),
          child: AppIcon(branch ? 'office' : 'pin', size: 18, color: AppColors.ink3),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(0, 14, 16, 10),
            decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(str(branch ? a['firm_name'] : a['address']), style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600, height: 19))),
                if (primary) ...[
                  const SizedBox(width: 8),
                  Padding(padding: const EdgeInsets.only(top: 2), child: Text('Primary', style: AppText.b(11.5, color: AppColors.orange, w: FontWeight.w600))),
                ],
              ]),
              for (final l in lines) Padding(padding: const EdgeInsets.only(top: 3), child: Text(l, style: AppText.b(12.5, color: AppColors.muted))),
              const SizedBox(height: 4),
              Row(children: [
                if (deleted)
                  link('Restore', onToggle, orange: true)
                else ...[
                  link('Edit', onEdit, orange: true),
                  link('Remove', onToggle),
                ],
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
