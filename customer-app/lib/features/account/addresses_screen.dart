import 'package:flutter/material.dart';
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

// ============================================================== Addresses / Firm branches list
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_addressListProvider(kind));
    return PageFrame(
      title: _branch ? 'Firm branches' : 'Addresses',
      footer: FootBar(
        child: AppButton(_branch ? 'Add firm branch' : 'Add address', leading: 'plus', onTap: () async {
          await context.push(_branch ? '/branch' : '/address');
          ref.invalidate(_addressListProvider(kind));
        }),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(_addressListProvider(kind).future),
        child: list.when(
          loading: () => const Loading(),
          error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_addressListProvider(kind))),
          data: (items) => items.isEmpty
              ? ListView(children: [EmptyState(icon: _branch ? 'office' : 'pin', title: _branch ? 'No branches yet' : 'No saved addresses', message: 'Add one to book faster.')])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final a = items[i];
                    final deleted = '${a['is_deleted']}' == '1';
                    return Opacity(
                      opacity: deleted ? .55 : 1,
                      child: AppCard(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(11)),
                            alignment: Alignment.center,
                            child: AppIcon(_branch ? 'office' : 'pin', size: 18, color: AppColors.ink3),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (_branch) Text(str(a['firm_name']), style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700)),
                              Text(str(a['address']), style: AppText.b(_branch ? 13 : 14.5, color: AppColors.ink, w: _branch ? FontWeight.w500 : FontWeight.w700)),
                              const SizedBox(height: 3),
                              Text('${str(a['city_name'])}, ${str(a['state_name'])} · ${str(a['pincode'])}', style: AppText.b(12.5, color: AppColors.ink3)),
                              if (_branch && a['full_name'] != null)
                                Text('${str(a['full_name'])} · ${str(a['mobile'])}', style: AppText.b(12, color: AppColors.ink3)),
                              const SizedBox(height: 6),
                              Wrap(spacing: 6, children: [
                                if (!_branch) Tag('${a['is_default']}' == '1' ? 'Primary address' : 'Other address', bg: '${a['is_default']}' == '1' ? AppColors.greenSoft : AppColors.bg2, fg: '${a['is_default']}' == '1' ? AppColors.green : AppColors.ink3),
                                if (deleted) const Tag('Removed', bg: AppColors.redSoft, fg: AppColors.red),
                                Tag('Added ${date(a['created_at'])}', bg: AppColors.bg2, fg: AppColors.muted),
                              ]),
                            ]),
                          ),
                          Column(children: [
                            RoundIconButton('edit', size: 34, iconSize: 16, onTap: () async {
                              await context.push(_branch ? '/branch' : '/address', extra: a);
                              ref.invalidate(_addressListProvider(kind));
                            }),
                            const SizedBox(height: 8),
                            RoundIconButton(deleted ? 'refresh' : 'trash', size: 34, iconSize: 16, color: deleted ? AppColors.green : AppColors.red, onTap: () => _toggle(context, ref, a)),
                          ]),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
