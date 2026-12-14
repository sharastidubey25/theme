import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';
import 'device_common.dart';

/// master/product-categories?categoryType=service (RN SelectProductCategory).
final repairCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final r = await ref.watch(apiProvider).getAllProductCategories(categoryType: 'service');
  return r.list;
});

// ============================================================== 01 · What needs fixing?
class BookCategoryScreen extends ConsumerStatefulWidget {
  const BookCategoryScreen({super.key, this.categoryId});

  /// Deep link from Home / Brands ("productCategoryID" in RN).
  final String? categoryId;
  @override
  ConsumerState<BookCategoryScreen> createState() => _BookCategoryScreenState();
}

class _BookCategoryScreenState extends ConsumerState<BookCategoryScreen> {
  String q = '';
  bool _deepLinked = false;

  Future<void> _pick(Map<String, dynamic> c) async {
    ref.read(bookingProvider).setCategory(c);
    await openBrandStep(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(repairCategoriesProvider);
    if (!_deepLinked && widget.categoryId != null && cats.hasValue) {
      _deepLinked = true;
      final hit = cats.value!.where((c) => '${c['id']}' == widget.categoryId).toList();
      if (hit.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _pick(hit.first));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          const _Bar(),
          Expanded(child: ListView(padding: EdgeInsets.only(bottom: 28 + MediaQuery.paddingOf(context).bottom), children: [
          _RepairHeader(onSearch: (v) => setState(() => q = v)),
          cats.when(
            loading: () => const Padding(padding: EdgeInsets.only(top: 80), child: Loading()),
            error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(repairCategoriesProvider)),
            data: (list) {
              final shown = list.where((c) => '${c['product_category_name']}'.toLowerCase().contains(q.toLowerCase())).toList();
              if (shown.isEmpty) return const EmptyState(icon: 'search', title: 'No device found', message: 'Try another name.');
              Widget grid(List<Map<String, dynamic>> l) => _DeviceGrid(items: l, onPick: _pick);
              // While searching show one flat grid; otherwise "Most booked" (first 6 by display order) + the rest.
              if (q.isNotEmpty || shown.length <= 6) return Padding(padding: const EdgeInsets.only(top: 18), child: grid(shown));
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.fromLTRB(16, 20, 16, 0), child: SectionHeader('Most booked')),
                grid(shown.take(6).toList()),
                const Padding(padding: EdgeInsets.fromLTRB(16, 22, 16, 0), child: SectionHeader('More devices')),
                grid(shown.skip(6).toList()),
              ]);
            },
          ),
          Container(height: 8, color: AppColors.bg2, margin: const EdgeInsets.only(top: 24)),
          const _RepairPromises(),
        ])),
        ]),
      ),
    );
  }
}

/// Fixed orange bar: back, title, step; the rest of the header scrolls under it.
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
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text('Book a repair', style: AppText.h(17, color: Colors.white))),
          Text('Step 1 of 4', style: AppText.b(12.5, color: const Color(0xD9FFFFFF), w: FontWeight.w600)),
        ]),
      );
}

/// Orange header under the fixed bar: step progress, title, search, offer strip.
class _RepairHeader extends StatelessWidget {
  const _RepairHeader({required this.onSearch});
  final ValueChanged<String> onSearch;
  static const _steps = ['Device', 'Issue', 'Visit', 'Confirm'];
  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xD9FFFFFF);
    return Container(
      decoration: const BoxDecoration(gradient: orangeBar),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < 4; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: Container(height: 4, decoration: BoxDecoration(color: i == 0 ? Colors.white : Colors.white38, borderRadius: BorderRadius.circular(2)))),
          ],
        ]),
        const SizedBox(height: 7),
        Row(children: [
          for (var i = 0; i < 4; i++)
            Expanded(child: Text(_steps[i], style: AppText.b(11, color: i == 0 ? Colors.white : white70, w: i == 0 ? FontWeight.w700 : FontWeight.w500))),
        ]),
        const SizedBox(height: 18),
        Text('What needs fixing?', style: AppText.h(24, color: Colors.white, height: 30)),
        const SizedBox(height: 4),
        Text('Pick your device. Engineer visits at your doorstep.', style: AppText.b(13.5, color: white70)),
        const SizedBox(height: 14),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 14, offset: Offset(0, 4))],
          ),
          child: Row(children: [
            const AppIcon('search', size: 20, color: AppColors.ink3, stroke: 2),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: onSearch,
                style: AppText.b(14.5, color: AppColors.ink),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'Search device, e.g. printer',
                  hintStyle: AppText.b(14.5, color: AppColors.ink3),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const AppIcon('tag', size: 18, color: Colors.white, stroke: 2),
            const SizedBox(width: 8),
            Expanded(child: Text('Get 20% off on your first repair', style: AppText.b(13.5, color: Colors.white, w: FontWeight.w600))),
            const AppIcon('right', size: 16, color: Colors.white, stroke: 2.2),
          ]),
        ),
      ]),
    );
  }
}

/// 3-column device grid in the home category style: grey tile + illustration, optional "2 hrs" badge, label below.
class _DeviceGrid extends StatelessWidget {
  const _DeviceGrid({required this.items, required this.onPick});
  final List<Map<String, dynamic>> items;
  final ValueChanged<Map<String, dynamic>> onPick;
  static const _fast = ['laptop', 'desktop', 'printer'];
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(builder: (context, c) {
          final w = ((c.maxWidth - 2 * 10) / 3).floorToDouble();
          return Wrap(spacing: 10, runSpacing: 16, children: [
            for (final cat in items)
              Builder(builder: (context) {
                final name = '${cat['product_category_name']}';
                final art = deviceArtFor(name);
                return GestureDetector(
                  onTap: () => onPick(cat),
                  child: SizedBox(
                    width: w,
                    child: Column(children: [
                      SizedBox(
                        height: w * .78 + 8,
                        child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                          Container(
                            width: w,
                            height: w * .78,
                            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                            alignment: Alignment.center,
                            child: DeviceArt(art, width: w * .62),
                          ),
                          if (_fast.contains(art))
                            Positioned(
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.greenSoft)),
                                child: Text('2 hrs', style: AppText.b(10.5, color: AppColors.green, w: FontWeight.w700)),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: 7),
                      Text(shortCategory(name), textAlign: TextAlign.center, maxLines: 2, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w500, height: 17)),
                    ]),
                  ),
                );
              }),
          ]);
        }),
      );
}

/// "Why book with FixPapa" row under the grid.
class _RepairPromises extends StatelessWidget {
  const _RepairPromises();
  static const _items = [
    ('clock', 'Engineer in 2 hrs', 'Pick a slot that suits you'),
    ('wallet', 'Pay after the visit', 'Only once your device is checked'),
    ('shield', '90-day warranty', 'On every repair we do'),
  ];
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionHeader('Why book with FixPapa'),
          for (final (icon, t, sub) in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: AppIcon(icon, size: 20, color: AppColors.orange, stroke: 2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(sub, style: AppText.b(12, color: AppColors.ink3)),
                  ]),
                ),
              ]),
            ),
        ]),
      );
}

/// Opens the brand step, or skips it when the category has a single brand (design: Apple).
Future<void> openBrandStep(BuildContext context, WidgetRef ref) async {
  final d = ref.read(bookingProvider);
  List<Map<String, dynamic>> brands = const [];
  try {
    brands = await ref.read(categoryBrandsProvider('${d.productCategoryID}').future);
  } catch (_) {}
  if (!context.mounted) return;
  if (brands.length == 1) {
    d.setBrand(brands.first, skipped: true);
    context.push('/book/problem');
  } else {
    context.push('/book/brand');
  }
}
