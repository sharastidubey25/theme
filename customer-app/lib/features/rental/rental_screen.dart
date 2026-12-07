import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/kit.dart';

// Rent landing (all categories) — design-html/12-rent.html (generator: _generators/gen_rent.py).

/// (rental category id, label, photo) — opens /rental/list?category=[id].
const _rentCats = [
  ('laptop', 'Laptops', 'rent-laptop.jpg'),
  ('desktop', 'Desktops', 'rent-desktop.jpg'),
  ('printer', 'Printers', 'rent-printer.jpg'),
  ('projector', 'Projectors', 'rent-projector.jpg'),
];

/// Per category from product/rental/all-product-filters: devices available (sum of brand counts) and lowest monthly price.
final rentalStatsProvider = FutureProvider.family<({int count, num lowest}), String>((ref, category) async {
  final d = (await ref.watch(apiProvider).getAllRentalProductFilters(category: category)).map;
  final count = asList(d['brand']).fold<int>(0, (s, b) => s + toInt(b['product_count']));
  final price = d['price'] is Map ? d['price'] as Map : const {};
  return (count: count, lowest: toNum(price['lowest']));
});

class RentalScreen extends ConsumerWidget {
  const RentalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = [for (final c in _rentCats) ref.watch(rentalStatsProvider(c.$1)).value];
    final loaded = stats.whereType<({int count, num lowest})>().toList();
    final total = loaded.fold<int>(0, (s, e) => s + e.count);
    final lows = loaded.map((e) => e.lowest).where((p) => p > 0).toList();
    final lowest = lows.isEmpty ? null : lows.reduce((a, b) => a < b ? a : b);
    final cartCount = (ref.watch(cartProvider).value ?? const []).length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(rentalStatsProvider);
            await Future.wait([for (final c in _rentCats) ref.read(rentalStatsProvider(c.$1).future).catchError((_) => (count: 0, lowest: 0))]);
          },
          child: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
            _Header(
              cartCount: cartCount,
              stats: [
                (loaded.length < _rentCats.length ? '–' : '$total', 'devices'),
                ('${_rentCats.length}', 'categories'),
                (lowest == null ? '–' : inr(lowest.round(), decimals: false), 'lowest / month'),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choose a category', style: AppText.h(18, height: 24)),
                const SizedBox(height: 2),
                Text('Tap to see every model and price', style: AppText.b(12.5, color: AppColors.ink3)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: LayoutBuilder(builder: (context, c) {
                final w = (c.maxWidth - 12) / 2;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  for (final (i, (id, label, photo)) in _rentCats.indexed) SizedBox(width: w, child: _CatCard(id: id, label: label, photo: photo, stats: stats[i])),
                ]);
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
              child: Text('How renting works', style: AppText.h(18, height: 24)),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(18)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (n, (icon, title, sub)) in const [
                  ('search', 'Pick a device', 'Choose specs & brand'),
                  ('cart', 'Add to cart', 'Pay month by month'),
                  ('truck', 'Delivered & set up', 'At home or office'),
                ].indexed)
                  Expanded(
                    child: Column(children: [
                      Stack(clipBehavior: Clip.none, children: [
                        Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: AppIcon(icon, size: 20, color: AppColors.orange, stroke: 2),
                        ),
                        Positioned(
                          right: -3,
                          top: -3,
                          child: Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                            child: Text('${n + 1}', style: AppText.b(10, color: Colors.white, w: FontWeight.w800)),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Text(title, textAlign: TextAlign.center, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(sub, textAlign: TextAlign.center, style: AppText.b(11, color: AppColors.ink3)),
                    ]),
                  ),
              ]),
            ),
            GestureDetector(
              onTap: () => context.push('/support'),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                    child: const AppIcon('headset', size: 22, color: AppColors.orange),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Need more units or another model?', style: AppText.h(14, color: Colors.white)),
                      const SizedBox(height: 3),
                      Text("Tell us what you need — we'll arrange it", style: AppText.b(12, color: AppColors.muted)),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                    child: const AppIcon('arrow', size: 16, color: Colors.white, stroke: 2.2),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                Expanded(child: _Link(icon: 'wrench', title: 'Book a repair', sub: 'Engineer visit', route: '/book')),
                const SizedBox(width: 10),
                Expanded(child: _Link(icon: 'shield', title: 'AMC plans', sub: 'Cover all devices', route: '/amc')),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// `.hdr` — orange header: back, title, cart, three live stat chips.
class _Header extends StatelessWidget {
  const _Header({required this.cartCount, required this.stats});
  final int cartCount;
  final List<(String, String)> stats;

  static const _shadow = [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))];

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 18),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              GestureDetector(
                onTap: () => context.canPop() ? context.pop() : context.go('/'),
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: _shadow),
                  child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Rent a device', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Monthly plans for home & office', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
                ]),
              ),
              GestureDetector(
                onTap: () => context.push('/cart'),
                child: Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: _shadow),
                    child: const AppIcon('cart', size: 20, color: AppColors.ink, stroke: 1.9),
                  ),
                  if (cartCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white, width: 1.5)),
                        child: Text(cartCount > 9 ? '9+' : '$cartCount', style: AppText.b(10, color: Colors.white, w: FontWeight.w700)),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final (i, (value, label)) in stats.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: .35)),
                    ),
                    child: Column(children: [
                      FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.h(17, color: Colors.white, height: 22))),
                      const SizedBox(height: 1),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: AppText.b(11, color: Colors.white.withValues(alpha: .9), w: FontWeight.w500))),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
        ]),
      );
}

/// `.cc` — category card: photo + "N available", name, "From ₹X/month", arrow.
class _CatCard extends StatelessWidget {
  const _CatCard({required this.id, required this.label, required this.photo, required this.stats});
  final String id, label, photo;
  final ({int count, num lowest})? stats;
  @override
  Widget build(BuildContext context) {
    final s = stats;
    return GestureDetector(
      onTap: () => context.push('/rental/list?category=$id'),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x0D0B1220), blurRadius: 14, offset: Offset(0, 5))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 112,
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/images/$photo', fit: BoxFit.cover),
              if (s != null) Positioned(left: 8, top: 8, child: Tag('${s.count} available', bg: Colors.white, fg: AppColors.ink)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(15, height: 20)),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: s == null || s.lowest <= 0
                        ? Text('Monthly plans', style: AppText.b(11.5, color: AppColors.ink3))
                        : Text.rich(TextSpan(style: AppText.b(11.5, color: AppColors.ink3), children: [
                            const TextSpan(text: 'From '),
                            TextSpan(text: inr(s.lowest.round(), decimals: false), style: AppText.b(11.5, color: AppColors.orange, w: FontWeight.w700)),
                            const TextSpan(text: '/month'),
                          ])),
                  ),
                ]),
              ),
              const SizedBox(width: 6),
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                child: const AppIcon('right', size: 15, color: AppColors.orange, stroke: 2.4),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// `.lk` — small link tile (repair / AMC).
class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.title, required this.sub, required this.route});
  final String icon, title, sub, route;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push(route),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(12)),
              child: AppIcon(icon, size: 18, color: AppColors.orange, stroke: 1.9),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w700)),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11, color: AppColors.ink3)),
              ]),
            ),
          ]),
        ),
      );
}
