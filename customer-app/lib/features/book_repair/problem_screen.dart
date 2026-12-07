import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';

/// master/services?productCategoryID= (RN SelectService).
final categoryServicesProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, id) async {
  final r = await ref.watch(apiProvider).getAllServices(productCategoryID: id);
  final l = r.list..sort((a, b) => toInt(a['display_order']).compareTo(toInt(b['display_order'])));
  return l;
});

// ============================================================== 03 · What's the problem?
class BookProblemScreen extends ConsumerWidget {
  const BookProblemScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(bookingProvider);
    final services = ref.watch(categoryServicesProvider('${d.productCategoryID}'));
    return BookScaffold(
      step: 0,
      footer: PriceFoot(
        k: 'Diagnosis charge',
        v: d.service == null ? '—' : inr(d.price),
        button: AppButton('Continue', icon: 'arrow', onTap: d.service == null ? null : () => context.push('/book/issue')),
      ),
      children: [
        const MiniDevice(),
        const BookTitle("What's the problem?", sub: 'Final repair cost is shared after diagnosis.', top: 16),
        const SizedBox(height: 14),
        services.when(
          loading: () => const Padding(padding: EdgeInsets.only(top: 60), child: Loading()),
          error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(categoryServicesProvider('${d.productCategoryID}'))),
          data: (list) {
            if (list.isEmpty) return const EmptyState(icon: 'wrench', title: 'No services yet', message: 'Please pick another device.');
            return Column(children: [
              for (final s in list) ...[
                _ProblemOption(service: s, selected: d.service != null && '${d.service!['id']}' == '${s['id']}', onTap: () => d.setService(s)),
                const SizedBox(height: 8),
              ],
            ]);
          },
        ),
      ],
    );
  }
}

class _ProblemOption extends StatelessWidget {
  const _ProblemOption({required this.service, required this.selected, required this.onTap});
  final Map<String, dynamic> service;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final name = '${service['service_name']}'.trim();
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.orangeSoft : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: selected ? Colors.white : AppColors.bg2, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: AppIcon(serviceIcon(name), size: 21, color: selected ? AppColors.orange : AppColors.ink3),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w600))),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(inr(service['minimum_service_price']), style: AppText.h(15)),
            const SizedBox(height: 2),
            Text('${service['primary_sub_service_name'] ?? ''}'.trim().toLowerCase(), style: AppText.b(10.5, color: AppColors.muted)),
          ]),
        ]),
      ),
    );
  }
}
