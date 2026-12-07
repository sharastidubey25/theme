import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';
import 'device_common.dart';

double _tileW(BuildContext c, {int cols = 3}) => (MediaQuery.sizeOf(c).width - 40 - 10 * (cols - 1)) / cols;

// ============================================================== 02 · Select the brand
class BookBrandScreen extends ConsumerStatefulWidget {
  const BookBrandScreen({super.key});
  @override
  ConsumerState<BookBrandScreen> createState() => _BookBrandScreenState();
}

class _BookBrandScreenState extends ConsumerState<BookBrandScreen> {
  String q = '';

  void _continue() {
    final d = ref.read(bookingProvider);
    if (d.brand == null) return toast(context, 'Select a brand', error: true);
    context.push('/book/problem');
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(bookingProvider);
    final brands = ref.watch(categoryBrandsProvider('${d.productCategoryID}'));
    final noun = d.categoryName.toUpperCase() == d.categoryName || d.categoryName.contains('-') ? d.categoryName : d.categoryName.toLowerCase();
    return BookScaffold(
      step: 0,
      footer: FootBar(hint: const WarrantyHint(), child: AppButton('Continue', icon: 'arrow', onTap: d.brand == null ? null : _continue)),
      children: [
        // `.chosen`
        Container(
          margin: const EdgeInsets.only(top: 16),
          height: 76,
          padding: const EdgeInsets.fromLTRB(8, 0, 14, 0),
          decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            DeviceArt(d.art, width: 64),
            const SizedBox(width: 12),
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Device', style: AppText.b(11.5, color: AppColors.orange, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${d.categoryName} repair', style: AppText.h(16)),
              ]),
            ),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.pop(),
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(children: [
                    const AppIcon('edit', size: 13, color: AppColors.ink2, stroke: 2),
                    const SizedBox(width: 5),
                    Text('Change', style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        const BookTitle('Select the brand'),
        const SizedBox(height: 16),
        SearchBox(hint: 'Search $noun brands', onChanged: (v) => setState(() => q = v)),
        const SizedBox(height: 16),
        brands.when(
          loading: () => const Padding(padding: EdgeInsets.only(top: 60), child: Loading()),
          error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(categoryBrandsProvider('${d.productCategoryID}'))),
          data: (list) {
            final shown = list.where((b) => '${b['brand_name']}'.toLowerCase().contains(q.toLowerCase())).toList();
            if (list.isEmpty) return const EmptyState(icon: 'box', title: 'No brands yet', message: 'We are adding brands for this device soon.');
            final w = _tileW(context);
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final b in shown)
                _BrandTile(
                  width: w,
                  brand: b,
                  selected: d.brand != null && '${d.brand!['brand_id']}' == '${b['brand_id']}',
                  onTap: () => d.setBrand(b),
                ),
            ]);
          },
        ),
      ],
    );
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile({required this.width, required this.brand, required this.selected, required this.onTap});
  final double width;
  final Map<String, dynamic> brand;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: width,
          height: 92,
          decoration: BoxDecoration(
            color: selected ? AppColors.orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
          ),
          child: Stack(children: [
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 62, height: 30, child: NetImg(brandLogo(brand), fit: BoxFit.contain, bg: Colors.transparent)),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('${brand['brand_name']}'.trim(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12, color: selected ? AppColors.ink : AppColors.ink3, w: FontWeight.w600)),
                ),
              ]),
            ),
            if (selected)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const AppIcon('check', size: 12, color: Colors.white, stroke: 3),
                ),
              ),
          ]),
        ),
      );
}
