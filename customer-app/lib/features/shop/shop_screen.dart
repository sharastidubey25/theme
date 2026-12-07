import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/kit.dart';
import '../home/home_screen.dart';
import 'product_card.dart';

/// Shop tab — entry points the RN app spread across the drawer and home:
/// Open Box Deal, Refurbished, Rental, Brands, Deal of the day, product categories.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  static const _cats = [
    ('laptop', 'Laptop', 'Laptop'),
    ('desktop', 'Desktop', 'Desktops'),
    ('monitor', 'Monitor', 'Monitor'),
    ('server', 'Servers', 'Servers'),
    ('cctv', 'CCTV', 'cctv'),
    ('printer', 'All products', ''),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deals = ref.watch(homeProductsProvider('deal_of_the_day'));
    final cart = ref.watch(cartProvider).value ?? const [];
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(children: [
              Expanded(child: Text('Shop', style: AppText.h(24))),
              RoundIconButton('heart', onTap: () => context.push('/wishlist')),
              const SizedBox(width: 10),
              RoundIconButton('cart', badge: cart.isNotEmpty, onTap: () => context.push('/cart')),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 0), child: SearchBox(hint: 'Search laptops, printers…', onTap: () => context.push('/search'))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(children: [
              Expanded(child: _Tile(title: 'Refurbished', sub: 'Up to 86% off', tag: 'CERTIFIED', color: AppColors.orange, img: 'assets/images/photo-laptops.jpg', route: '/refurbished')),
              const SizedBox(width: 12),
              Expanded(child: _Tile(title: 'Open box deals', sub: 'Like new, for less', tag: 'DEAL', color: AppColors.green, img: 'assets/images/photo-desktop.jpg', route: '/products?type=openbox&title=Open%20Box%20Deal')),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              Expanded(child: _Tile(title: 'Rent a device', sub: 'Monthly plans', tag: 'RENT', color: AppColors.blue, img: 'assets/images/rent-laptop.jpg', route: '/rental')),
              const SizedBox(width: 12),
              Expanded(child: _Tile(title: 'Brand new', sub: 'Latest arrivals', tag: 'NEW', color: AppColors.ink, img: 'assets/images/photo-projector.jpg', route: '/products?type=new&title=New%20products')),
            ]),
          ),
          const SizedBox(height: 28),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SectionHeader('Shop by category')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: LayoutBuilder(builder: (context, c) {
              final w = (c.maxWidth - 20) / 3;
              return Wrap(spacing: 10, runSpacing: 10, children: [
                for (final (art, label, cat) in _cats)
                  Material(
                    color: AppColors.bg2,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => context.push(cat.isEmpty ? '/products' : '/products?category=${Uri.encodeComponent(cat)}&title=${Uri.encodeComponent(label)}'),
                      child: SizedBox(
                        width: w,
                        height: 96,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          cat.isEmpty ? const AppIcon('bag', size: 34, color: AppColors.orange) : DeviceArt(art, width: 56),
                          const SizedBox(height: 6),
                          Text(label, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
              ]);
            }),
          ),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SectionHeader('Deal of the day', sub: 'Prices drop at midnight', action: 'See all', onAction: () => context.push('/products?type=deal_of_the_day&title=Deal%20of%20the%20day')),
          ),
          deals.when(
            loading: () => const SizedBox(height: 252, child: Loading()),
            error: (_, _) => const SizedBox.shrink(),
            data: (l) => l.isEmpty ? const SizedBox.shrink() : ProductRail(items: l),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: AppCard(
              onTap: () => context.push('/brands'),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: const AppIcon('shield', size: 22, color: AppColors.orange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('All brands', style: AppText.h(15)),
                    Text('Shop by brand or check your warranty', style: AppText.b(12, color: AppColors.ink3)),
                  ]),
                ),
                const AppIcon('right', size: 18, color: AppColors.ink3, stroke: 2.2),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.title, required this.sub, required this.tag, required this.color, required this.img, required this.route});
  final String title, sub, tag, img, route;
  final Color color;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        onTap: () => context.push(route),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 88, child: Stack(fit: StackFit.expand, children: [Image.asset(img, fit: BoxFit.cover), Positioned(left: 8, top: 8, child: Tag(tag, bg: color))])),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.h(14.5)),
              Text(sub, style: AppText.b(11.5, color: AppColors.ink3)),
            ]),
          ),
        ]),
      );
}
