import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/kit.dart';
import '../book_repair/category_screen.dart' show repairCategoriesProvider;
import '../book_repair/booking_state.dart' show shortCategory;
import '../shop/product_card.dart';

// Orange-header home — design-html/01-home.html (generator: _generators/gen_home.py).

/// product/all-products?type=… (RN ProductSale "new", Refurbished "refurbished").
final homeProductsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, type) async {
  final r = await ref.watch(apiProvider).getAllProducts(page: 1, limit: 10, type: type);
  final d = r.data;
  return d is Map ? (d['items'] as List? ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];
});

/// "Deal of the day": product/all-products?type=deal_of_the_day (as on the Shop tab). When none are set, the
/// biggest-discount refurbished products in stock (`fallback` = true, "See all" then opens /refurbished).
final dealsOfDayProvider = FutureProvider<({List<Map<String, dynamic>> items, bool fallback})>((ref) async {
  bool inStock(Map<String, dynamic> p) => toNum(p['stock']) > toNum(p['reserve_stock']);
  final deals = (await ref.watch(homeProductsProvider('deal_of_the_day').future)).where(inStock).toList();
  if (deals.isNotEmpty) return (items: deals, fallback: false);
  final r = await ref.watch(apiProvider).getAllProducts(page: 1, limit: 20, type: 'refurbished');
  final d = r.data;
  final all = d is Map ? (d['items'] as List? ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).where(inStock).toList() : <Map<String, dynamic>>[];
  all.sort((a, b) => OfferPrice.listing(b).percent.compareTo(OfferPrice.listing(a).percent));
  return (items: all.take(6).toList(), fallback: true);
});

/// Wallet credit for the header chip (profile/wallet-transactions → information.amount).
final walletAmountProvider = FutureProvider<num?>((ref) async {
  if (!ref.watch(isLoggedInProvider)) return null;
  try {
    final d = (await ref.watch(apiProvider).getWalletTransactions(page: 1, limit: 1)).map;
    return d['information'] is Map ? toNum((d['information'] as Map)['amount']) : 0;
  } catch (_) {
    return null;
  }
});

/// (image, label, badge, route) — the category grids (design-html/01-home-v3.html).
typedef _Cat = (String, String, String?, String);
const List<_Cat> _services = [
  ('repair', 'Book a Repair', '2 hrs', '/book'),
  ('health', 'Device Health Check', null, '/book'),
  ('support', 'Technical Support', 'Instant', '/support'),
  ('amc', 'AMC & Inventory', null, '/amc'),
  ('newproduct', 'New Products', null, '/products?type=new&title=New%20products'),
  ('ewaste', 'E-Waste Recycling', 'Free pickup', '/ewaste'),
];

/// "Rent a device" cards: (photo, label, rental category id — /rental/list?category=, as in rental_screen.dart).
const _rentCards = [
  ('assets/images/rent-laptop.jpg', 'Laptop', 'laptop'),
  ('assets/images/rent-desktop.jpg', 'Desktop', 'desktop'),
  ('assets/images/rent-printer.jpg', 'Printer', 'printer'),
  ('assets/images/rent-projector.jpg', 'Projector', 'projector'),
];

/// Header ad banner slides: (eyebrow, headline, button, image, route).
const _promos = [
  ('Laptop repair at home', 'Get 20% off on\nyour first repair', 'Book now', 'assets/images/banners/repair.jpg', '/book'),
  ('Certified refurbished', 'Laptops up to\n86% off', 'Shop now', 'assets/images/banners/refurbished.jpg', '/refurbished'),
  ('AMC for offices', 'All your devices,\none yearly plan', 'Explore', 'assets/images/banners/amc.jpg', '/amc'),
];

const _brands = ['dell', 'hp', 'lenovo', 'apple', 'asus', 'acer', 'epson', 'brother'];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newP = ref.watch(homeProductsProvider('new'));
    final refurb = ref.watch(homeProductsProvider('refurbished'));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          const _Bar(),
          Expanded(child: RefreshIndicator(
          onRefresh: () async {
            _reload(ref);
            await ref.read(sessionProvider.notifier).refresh();
          },
          child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
            const _Header(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: SectionHeader('What needs fixing?', action: 'See all', onAction: () => context.push('/book')),
            ),
            const _Devices(),
            const SizedBox(height: 22),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: SectionHeader('Services')),
            const _CatGrid(_services),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeader('New products', sub: 'Fresh arrivals', action: 'See all', onAction: () => context.push('/products?type=new&title=New%20products')),
            ),
            _rail(newP),
            const SizedBox(height: 24),
            Container(height: 8, color: AppColors.bg2),
            const SizedBox(height: 22),
            const _DealOfDay(),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeader('Rent a device', sub: 'Monthly plans for home & office', action: 'See all', onAction: () => context.push('/rental')),
            ),
            const _RentGrid(),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SectionHeader('Certified refurbished', sub: 'Quality tested · with warranty', action: 'See all', onAction: () => context.push('/refurbished')),
            ),
            _rail(refurb),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeader('Brands we repair', sub: 'And many more', action: 'Book now', onAction: () => context.push('/book')),
            ),
            const _BrandTiles(),
            const SizedBox(height: 28),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: SectionHeader('How a repair works', sub: 'Simple, at your doorstep')),
            const _HowItWorks(),
            const _Expert(),
          ]),
        )),
        ]),
      ),
    );
  }

  Widget _rail(AsyncValue<List<Map<String, dynamic>>> v) => v.when(
        skipLoadingOnRefresh: !v.hasError, // show the spinner again after "Try again"
        loading: () => const SizedBox(height: 252, child: Loading()),
        error: (_, _) => const _LoadFailed(),
        data: (items) => items.isEmpty ? const SizedBox(height: 10) : ProductRail(items: items),
      );
}

void _reload(WidgetRef ref) {
  ref.invalidate(homeProductsProvider);
  ref.invalidate(dealsOfDayProvider);
  ref.invalidate(walletAmountProvider);
  ref.invalidate(repairCategoriesProvider);
}

/// One quiet line in place of a section that could not load (e.g. no internet); tap reloads the whole home page.
class _LoadFailed extends ConsumerWidget {
  const _LoadFailed();
  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
        onTap: () => _reload(ref),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 52,
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const AppIcon('info', size: 18, color: AppColors.ink3),
            const SizedBox(width: 10),
            Expanded(child: Text('Could not load. Check your internet.', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink3))),
            const SizedBox(width: 10),
            Text('Try again', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
          ]),
        ),
      );
}

/// Fixed orange bar: delivery promise + address, wallet, cart, profile; search and the ad banner scroll under it.
class _Bar extends ConsumerWidget {
  const _Bar();

  Widget _circle(Widget child) => Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))]),
        alignment: Alignment.center,
        child: child,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider);
    final wallet = ref.watch(walletAmountProvider).valueOrNull;
    final cartCount = (ref.watch(cartProvider).valueOrNull ?? const []).length;
    Map<String, dynamic>? addr;
    if (user != null) {
      final list = user.isIndividual ? user.addresses : user.branches;
      addr = list.where((a) => '${a['is_default']}' == '1').firstOrNull ?? list.firstOrNull;
    }
    final line = addr != null
        ? [addr['address'], addr['city_name']].where((v) => v != null && '$v'.isNotEmpty).join(' - ')
        : (user == null ? 'Log in to set your address' : 'Add an address for faster booking');
    const white70 = Color(0xD9FFFFFF);
    return TopBar(
      top: 10,
      bottom: 6,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(user == null ? '/login' : (user.isIndividual ? '/addresses' : '/branches')),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // One line on every phone: shrinks on narrow screens / large font sizes instead of wrapping or clipping.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('Engineer in 2 hrs', maxLines: 1, softWrap: false, style: AppText.h(22, color: Colors.white, height: 28)),
                  ),
                  const SizedBox(height: 2),
                  Row(children: [
                    Flexible(child: Text(line, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: white70, w: FontWeight.w500))),
                    const SizedBox(width: 2),
                    const AppIcon('down', size: 15, color: white70, stroke: 2.2),
                  ]),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => context.push(user == null ? '/login' : '/wallet'),
              child: SizedBox(
                width: 46,
                height: 54,
                child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                  _circle(const AppIcon('wallet', size: 21, color: AppColors.orange, stroke: 2)),
                  Positioned(
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.orangeSoft)),
                      child: Text(inr(wallet ?? 0, decimals: false), style: AppText.b(10.5, color: AppColors.ink, w: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => context.push(user == null ? '/login' : '/cart'),
              child: Stack(clipBehavior: Clip.none, children: [
                _circle(const AppIcon('cart', size: 21, color: AppColors.ink, stroke: 2)),
                if (cartCount > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white, width: 1.5)),
                      alignment: Alignment.center,
                      child: Text(cartCount > 9 ? '9+' : '$cartCount', style: AppText.b(10, color: Colors.white, w: FontWeight.w700)),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => user == null ? context.push('/login') : StatefulNavigationShell.maybeOf(context)?.goBranch(2),
              child: _circle(const AppIcon('user', size: 22, color: AppColors.ink, stroke: 2)),
            ),
          ]),
    );
  }
}

/// Orange header under the fixed bar: search, ad banner.
class _Header extends ConsumerStatefulWidget {
  const _Header();
  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  final _pc = PageController();
  int _page = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_pc.hasClients) _pc.animateToPage((_page + 1) % _promos.length, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: orangeBar,
      ),
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GestureDetector(
            onTap: () => context.push('/search'),
            child: Container(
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
                Expanded(child: Text('Search for a repair or service', style: AppText.b(14.5, color: AppColors.ink3))),
                const AppIcon('mic', size: 19, color: AppColors.ink3),
              ]),
            ),
          ),
        ),
        SizedBox(
          height: 168,
          child: PageView.builder(
            controller: _pc,
            itemCount: _promos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) {
              final (eyebrow, head, cta, image, route) = _promos[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(route),
                child: Stack(children: [
                  // Real photo as a tilted card (design: .promo__card).
                  Positioned(
                    right: 16,
                    top: 20,
                    child: Transform.rotate(
                      angle: 0.05,
                      child: Container(
                        width: 150,
                        height: 120,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [BoxShadow(color: Color(0x337A2E00), blurRadius: 18, offset: Offset(0, 8))],
                        ),
                        child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.asset(image, fit: BoxFit.cover)),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 0, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(eyebrow, style: AppText.b(15, color: Colors.white, w: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(head, style: AppText.h(21, color: Colors.white, height: 27)),
                      const SizedBox(height: 14),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(cta, style: AppText.b(15, color: Colors.white, w: FontWeight.w600)),
                        const SizedBox(width: 8),
                        const AppIcon('arrow', size: 17, color: Colors.white, stroke: 2.2),
                      ]),
                    ]),
                  ),
                ]),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 16, bottom: 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            for (var i = 0; i < _promos.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(left: 4),
                width: i == _page ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _page ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(3)),
              ),
          ]),
        ),
      ]),
    );
  }

}

/// 3-column category grid: grey tile with picture + optional badge, label underneath.
class _CatGrid extends StatelessWidget {
  const _CatGrid(this.items);
  final List<_Cat> items;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(builder: (context, c) {
          final w = ((c.maxWidth - 2 * 10) / 3).floorToDouble();
          return Wrap(spacing: 10, runSpacing: 16, children: [
            for (final (k, label, badge, route) in items)
              GestureDetector(
                onTap: () => context.push(route),
                child: SizedBox(
                  width: w,
                  child: Column(children: [
                    SizedBox(
                      height: w * .78 + 8,
                      child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
                        Container(
                          width: w,
                          height: w * .78,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                          child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/images/help/$k.jpg', fit: BoxFit.cover, width: double.infinity)),
                        ),
                        if (badge != null)
                          Positioned(
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: badge == 'New' ? AppColors.ink : Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: badge == 'New' ? AppColors.ink : AppColors.greenSoft),
                              ),
                              child: Text(badge, style: AppText.b(10.5, color: badge == 'New' ? Colors.white : AppColors.green, w: FontWeight.w700)),
                            ),
                          ),
                      ]),
                    ),
                    const SizedBox(height: 7),
                    Text(label, textAlign: TextAlign.center, maxLines: 2, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w500, height: 17)),
                  ]),
                ),
              ),
          ]);
        }),
      );
}

/// "Rent a device" — one compact row of 4 photo tiles; tap opens that rental category.
class _RentGrid extends StatelessWidget {
  const _RentGrid();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final (i, (photo, label, id)) in _rentCards.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () => context.push('/rental/list?category=$id'),
                child: Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(height: 72, width: double.infinity, child: Image.asset(photo, fit: BoxFit.cover)),
                  ),
                  const SizedBox(height: 7),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w600)),
                ]),
              ),
            ),
          ],
        ]),
      );
}

/// "What needs fixing?" — live repair categories as round device tiles; tap starts a booking for that device.
class _Devices extends ConsumerWidget {
  const _Devices();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(repairCategoriesProvider);
    final cats = v.valueOrNull ?? const [];
    if (cats.isEmpty && v.hasError && !v.isLoading) return const _LoadFailed();
    if (cats.isEmpty) return const SizedBox(height: 100, child: Loading());
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
        itemCount: cats.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final c = cats[i];
          final name = '${c['product_category_name']}';
          return GestureDetector(
            onTap: () => context.push('/book?category=${c['id']}'),
            child: SizedBox(
              width: 68,
              child: Column(children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                    boxShadow: const [BoxShadow(color: Color(0x120B1220), blurRadius: 16, offset: Offset(0, 6))],
                  ),
                  alignment: Alignment.center,
                  child: DeviceArt(deviceArtFor(name), width: 46),
                ),
                const SizedBox(height: 8),
                Text(shortCategory(name), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w500)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/// "How a repair works" — one orange card (matches the header): 3 numbered steps, engineer photo, Book now.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();
  static const _steps = [
    ('Book in a minute', 'Device, brand & problem'),
    ('Engineer visits', 'In your 2-hour slot'),
    ('Pay after the visit', 'Once your device is checked'),
  ];
  @override
  Widget build(BuildContext context) {
    const white85 = Color(0xD9FFFFFF);
    return GestureDetector(
      onTap: () => context.push('/book'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.orange, AppColors.orange2]),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Repair in 3 easy steps', style: AppText.h(18, color: Colors.white, height: 23)),
              const SizedBox(height: 14),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text('${i + 1}', style: AppText.h(12.5, color: AppColors.orange)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_steps[i].$1, style: AppText.b(13.5, color: Colors.white, w: FontWeight.w700)),
                        Text(_steps[i].$2, style: AppText.b(11.5, color: white85)),
                      ]),
                    ),
                  ]),
                ),
              const SizedBox(height: 2),
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Book now', style: AppText.b(13.5, color: AppColors.orange, w: FontWeight.w700)),
                  const SizedBox(width: 6),
                  const AppIcon('arrow', size: 15, color: AppColors.orange, stroke: 2.2),
                ]),
              ),
            ]),
          ),
          const SizedBox(width: 12),
          Container(
            width: 104,
            height: 196,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x337A2E00), blurRadius: 16, offset: Offset(0, 6))],
            ),
            child: ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.asset('assets/images/steps/engineer.jpg', fit: BoxFit.cover)),
          ),
        ]),
      ),
    );
  }
}

/// "Brands we repair" — round logo tiles in a sideways row, same style as the device row.
class _BrandTiles extends StatelessWidget {
  const _BrandTiles();
  static const _names = {'dell': 'Dell', 'hp': 'HP', 'lenovo': 'Lenovo', 'apple': 'Apple', 'asus': 'ASUS', 'acer': 'Acer', 'epson': 'Epson', 'brother': 'Brother'};
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 104,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
          itemCount: _brands.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final b = _brands[i];
            return GestureDetector(
              onTap: () => context.push('/book'),
              child: SizedBox(
                width: 68,
                child: Column(children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                      boxShadow: const [BoxShadow(color: Color(0x120B1220), blurRadius: 16, offset: Offset(0, 6))],
                    ),
                    alignment: Alignment.center,
                    child: SvgPicture.asset('assets/images/brands/$b.svg', width: 44, height: 22, fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 8),
                  Text(_names[b] ?? b, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w500)),
                ]),
              ),
            );
          },
        ),
      );
}

class _Expert extends StatelessWidget {
  const _Expert();
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => context.push('/support'),
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 28, 20, 0),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const AppIcon('headset', size: 22, color: AppColors.orange),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Talk to an expert', style: AppText.h(15, color: Colors.white)),
                const SizedBox(height: 3),
                Text('Fix it on a call · from ₹5/min', style: AppText.b(12, color: AppColors.muted)),
              ]),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const AppIcon('arrow', size: 17, color: Colors.white, stroke: 2.2),
            ),
          ]),
        ),
      );
}

/// "Deal of the day" (`.dl` in design-html/01-home.html): countdown to midnight, dark hero card for the top deal,
/// rail of the rest, "See all deals".
class _DealOfDay extends ConsumerStatefulWidget {
  const _DealOfDay();
  @override
  ConsumerState<_DealOfDay> createState() => _DealOfDayState();
}

class _DealOfDayState extends ConsumerState<_DealOfDay> {
  late Timer _t;
  Duration _left = _toMidnight();

  static Duration _toMidnight() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + 1).difference(n);
  }

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      final l = _toMidnight();
      if (l > _left) ref.invalidate(dealsOfDayProvider); // passed midnight: new deals
      setState(() => _left = l);
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(dealsOfDayProvider);
    final items = v.valueOrNull?.items ?? const <Map<String, dynamic>>[];
    if (!v.isLoading && items.isEmpty) return const SizedBox.shrink();
    final seeAll = v.valueOrNull?.fallback ?? false ? '/refurbished' : '/products?type=deal_of_the_day&title=Deal%20of%20the%20day';
    String two(int n) => n.toString().padLeft(2, '0');
    final parts = [two(_left.inHours), two(_left.inMinutes % 60), two(_left.inSeconds % 60)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AppIcon('bolt', size: 20, color: AppColors.orange, stroke: 2, fill: AppColors.orange),
                const SizedBox(width: 6),
                Flexible(child: Text('Deal of the day', maxLines: 1, style: AppText.h(18, height: 24))),
              ]),
              const SizedBox(height: 2),
              Text('Fresh prices every midnight', style: AppText.b(12.5, color: AppColors.ink3)),
            ]),
          ),
          Text('Ends in', style: AppText.b(11, color: AppColors.ink3, w: FontWeight.w600)),
          const SizedBox(width: 6),
          for (final (i, n) in parts.indexed) ...[
            if (i > 0) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Text(':', style: AppText.h(13))),
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(7)),
              child: Text(n, style: AppText.h(12.5, color: Colors.white)),
            ),
          ],
        ]),
      ),
      if (items.isEmpty)
        const SizedBox(height: 200, child: Loading())
      else ...[
        _DealHero(items.first),
        if (items.length > 1)
          SizedBox(
            height: 226,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              itemCount: items.length - 1,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _DealCard(items[i + 1]),
            ),
          ),
        GestureDetector(
          onTap: () => context.push(seeAll),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            height: 40,
            decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFCD9BD))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('See all deals', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
              const SizedBox(width: 4),
              const AppIcon('right', size: 15, color: AppColors.orange, stroke: 2.2),
            ]),
          ),
        ),
      ],
    ]);
  }
}

String _dealName(Map<String, dynamic> p) =>
    str(p['product_name'], '').replaceAll(RegExp(r'\(\s*Refurbished\s*\)', caseSensitive: false), '').trim().replaceAll(RegExp(r'^"+|"+$'), '');

/// `.dl` — dark hero card for the top deal, with "only N left" stock bar.
class _DealHero extends StatelessWidget {
  const _DealHero(this.p);
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) {
    final price = OfferPrice.listing(p);
    final stock = toNum(p['stock']);
    final left = (stock - toNum(p['reserve_stock'])).toInt();
    final claimed = stock <= 0 ? 0.0 : (1 - left / stock).clamp(.12, 1.0).toDouble();
    return GestureDetector(
      onTap: () => context.push(productRoute(p)),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B1220), Color(0xFF111A2E), Color(0xFF16254A)], stops: [0, .6, 1]),
        ),
        child: Stack(children: [
          Positioned(
            right: -50,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [AppColors.orange.withValues(alpha: .35), AppColors.orange.withValues(alpha: 0)])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      if (price.percent > 0) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(8)),
                          child: Text('-${price.percent}%', style: AppText.b(11.5, color: Colors.white, w: FontWeight.w800)),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: Text(str(p['brand_name'], ''), maxLines: 1, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w600))),
                    ]),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 38,
                      child: Text(_dealName(p), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: Colors.white, w: FontWeight.w600, height: 19)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 7, children: [
                      Text(inr(price.sellingPrice, decimals: false), style: AppText.h(20, color: Colors.white)),
                      if (price.percent > 0) Text(inr(price.costPrice, decimals: false), style: AppText.b(12, color: AppColors.muted, deco: TextDecoration.lineThrough)),
                    ]),
                    if (left > 0 && left <= 10) ...[
                      const SizedBox(height: 8),
                      Text('Hurry, only $left left', style: AppText.b(11.5, color: const Color(0xFFFFA24D), w: FontWeight.w600)),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: Stack(children: [
                          Container(height: 5, color: Colors.white.withValues(alpha: .14)),
                          FractionallySizedBox(
                            widthFactor: claimed,
                            child: Container(height: 5, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFA24D), AppColors.orange]))),
                          ),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(16)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Grab deal', style: AppText.b(12.5, color: Colors.white, w: FontWeight.w700)),
                        const SizedBox(width: 6),
                        const AppIcon('arrow', size: 14, color: Colors.white, stroke: 2.4),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 122,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: NetImg(productImage(p), width: 104, height: 104, fit: BoxFit.contain, bg: Colors.white),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// `.dc` — smaller deal card in the rail.
class _DealCard extends StatelessWidget {
  const _DealCard(this.p);
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) {
    final price = OfferPrice.listing(p);
    final left = (toNum(p['stock']) - toNum(p['reserve_stock'])).toInt();
    return GestureDetector(
      onTap: () => context.push(productRoute(p)),
      child: Container(
        width: 148,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: 104,
            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
            child: Stack(children: [
              Center(child: NetImg(productImage(p), width: 80, height: 80, fit: BoxFit.contain, bg: AppColors.bg2)),
              if (price.percent > 0) Positioned(left: 6, top: 6, child: Tag('-${price.percent}%')),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(height: 32, child: Text(_dealName(p), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w500, height: 16))),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(inr(price.sellingPrice, decimals: false), style: AppText.h(15)),
            const SizedBox(width: 5),
            if (price.percent > 0)
              Flexible(child: Text(inr(price.costPrice, decimals: false), maxLines: 1, overflow: TextOverflow.clip, style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough))),
          ]),
          if (left > 0 && left <= 5) ...[
            const SizedBox(height: 4),
            Text('Only $left left', style: AppText.b(11, color: AppColors.orange, w: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }
}
