import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import 'product_card.dart';
import 'product_list_common.dart';

// Refurbished listing — design-html/10-refurbished.html (generator: _generators/gen_refurbished.py).

/// (label, API category name — product/all-products?category=, device art). Empty name = all.
const List<(String, String, String?)> _refurbCats = [
  ('All', '', null),
  ('Laptop', 'Laptop', 'laptop'),
  ('Desktop', 'Desktop', 'desktop'),
  ('Printer', 'Printer', 'printer'),
  ('Projector', 'Projector', 'projector'),
];

class RefurbishedScreen extends ConsumerStatefulWidget {
  const RefurbishedScreen({super.key, this.category = ''});
  final String category;
  @override
  ConsumerState<RefurbishedScreen> createState() => _RefurbishedScreenState();
}

class _RefurbishedScreenState extends ConsumerState<RefurbishedScreen> {
  late String category = widget.category;
  String sortBy = 'newest';

  /// Extra filters from the filter sheet (brand, ram, storage…); category comes from the tiles.
  final filters = <String, String>{};
  List<({String by, List<Map<String, dynamic>> values})> allFilters = [];
  final items = <Map<String, dynamic>>[];
  final busy = <Object>{};
  int page = 1, total = 0, _req = 0;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 500 && hasNext && !more && !loading) _load(page + 1);
    });
    _loadFilters();
    _load(1);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> _loadFilters() async {
    try {
      final d = (await ref.read(apiProvider).getAllProductFilters()).map;
      if (mounted) setState(() => allFilters = [for (final k in d.keys) (by: k, values: asList(d[k]))]);
    } catch (_) {}
  }

  Future<void> _load(int p) async {
    final req = ++_req;
    setState(() {
      if (p == 1) {
        loading = true;
        error = null;
      } else {
        more = true;
      }
    });
    try {
      final f = filters;
      final r = await ref.read(apiProvider).getAllProducts(
            page: p,
            type: 'refurbished',
            category: category,
            sortBy: sortBy,
            brand: f['brand'] ?? '',
            price: f['price'] ?? '',
            storage: f['storage'] ?? '',
            screen: f['screen'] ?? '',
            screenType: f['screenType'] ?? '',
            gpuType: f['gpuType'] ?? '',
            gpuBrand: f['gpuBrand'] ?? '',
            ram: f['ram'] ?? '',
          );
      if (!mounted || req != _req) return;
      final d = r.map;
      final pg = d['paginator'] is Map ? d['paginator'] as Map : const {};
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        page = p;
        total = toInt(pg['totalItems']);
        hasNext = pg['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted && req == _req) setState(() { loading = more = false; error = e.message; });
    }
  }

  void _pickCategory(String c) {
    if (c == category) return;
    setState(() => category = c);
    _load(1);
  }

  /// Re-read one product (cart_item / wishlist_item) after a cart or wishlist change.
  Future<void> _refreshItem(Map<String, dynamic> p) async {
    try {
      final d = (await ref.read(apiProvider).getProductDetail(productSlug: '${p['product_slug'] ?? ''}', productID: p['partnerProductID'] ?? '')).map;
      final fresh = d['product'] is Map ? Map<String, dynamic>.from(d['product'] as Map) : d;
      if (!mounted) return;
      setState(() {
        if (fresh.containsKey('cart_item')) p['cart_item'] = fresh['cart_item'];
        if (fresh.containsKey('wishlist_item')) p['wishlist_item'] = fresh['wishlist_item'];
      });
    } catch (_) {}
  }

  Future<void> _addToCart(Map<String, dynamic> p) async {
    if (!await ensureLoggedIn(context, ref)) return;
    setState(() => busy.add(p['id']));
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(masterProductID: p['id'] ?? 0, productID: p['partnerProductID'] ?? 0, partnerID: p['partnerID'] ?? 0, quantity: 1);
      if (mounted) toast(context, 'Product added to cart');
      ref.invalidate(cartProvider);
      p['cart_item'] = [{'product_id': p['partnerProductID']}];
      await _refreshItem(p);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message.isEmpty ? 'Unable to add the product. Please try again later!' : e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(p['id']));
  }

  Future<void> _toggleWish(Map<String, dynamic> p) async {
    if (!await ensureLoggedIn(context, ref)) return;
    final key = 'w${p['id']}';
    if (busy.contains(key)) return;
    final inWish = asList(p['wishlist_item']).isNotEmpty;
    setState(() => busy.add(key));
    try {
      await ref.read(apiProvider).addOrUpdateWishlistItem(
            wishlistID: asList(p['wishlist_item']).firstOrNull?['id'] ?? 0,
            masterProductID: p['id'] ?? 0,
            productID: p['partnerProductID'] ?? 0,
            partnerID: p['partnerID'] ?? 0,
          );
      if (mounted) toast(context, inWish ? 'Product removed from wishlist' : 'Product added to wishlist');
      await _refreshItem(p);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(key));
  }

  void _toggle(String by, String name) {
    final cur = (filters[by] ?? '').split(',').where((e) => e.isNotEmpty).toList();
    cur.contains(name) ? cur.remove(name) : cur.add(name);
    filters[by] = cur.join(',');
  }

  Future<void> _openFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .85),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(children: [
                Expanded(child: Text('All filters', style: AppText.h(19))),
                LinkText('Reset filters', onTap: () => set(filters.clear)),
              ]),
            ),
            Flexible(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 12), shrinkWrap: true, children: [
                for (final f in allFilters.where((f) => f.by != 'price' && f.by != 'category' && f.values.isNotEmpty)) ...[
                  FieldLabel(enumProductFilter[f.by] ?? f.by, top: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final v in f.values)
                      PillChip(
                        '${v['name']}',
                        check: true,
                        selected: (filters[f.by] ?? '').split(',').contains('${v['name']}'),
                        onTap: () => set(() => _toggle(f.by, '${v['name']}')),
                      ),
                  ]),
                ],
              ]),
            ),
            FootBar(child: AppButton('Show results', onTap: () => Navigator.pop(ctx))),
          ]),
        ),
      ),
    );
    _load(1);
  }

  Future<void> _openSort() async {
    final p = await pickFromSheet<(String, String)>(context, title: 'Sort by', items: sortOptions, labelOf: (s) => s.$2, search: false, selected: sortOptions.firstWhere((s) => s.$1 == sortBy));
    if (p != null && p.$1 != sortBy) {
      sortBy = p.$1;
      _load(1);
    }
  }

  int get _activeFilters => filters.values.where((v) => v.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    final cartCount = (ref.watch(cartProvider).value ?? const []).length;
    final catLabel = _refurbCats.firstWhere((c) => c.$2 == category, orElse: () => _refurbCats.first).$1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: () => _load(1),
          child: CustomScrollView(controller: scroll, slivers: [
            SliverToBoxAdapter(child: _Header(cartCount: cartCount)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Shop by category', style: AppText.h(18, height: 24)),
                  const SizedBox(height: 2),
                  Text("Pick a device to see what's in stock", style: AppText.b(12.5, color: AppColors.ink3)),
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 114,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _refurbCats.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _CatTile(cat: _refurbCats[i], selected: _refurbCats[i].$2 == category, onTap: () => _pickCategory(_refurbCats[i].$2)),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                padding: const EdgeInsets.only(top: 16),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(loading ? 'Loading…' : '$total product${total == 1 ? '' : 's'}', style: AppText.h(15)),
                      Text(category.isEmpty ? 'All categories' : catLabel, style: AppText.b(11.5, color: AppColors.ink3)),
                    ]),
                  ),
                  _Pill(icon: 'filter', label: _activeFilters > 0 ? 'Filter ($_activeFilters)' : 'Filter', active: _activeFilters > 0, onTap: allFilters.isEmpty ? null : _openFilters),
                  const SizedBox(width: 8),
                  _Pill(icon: 'sort', label: sortOptions.firstWhere((s) => s.$1 == sortBy).$2, trailingDown: true, onTap: _openSort),
                ]),
              ),
            ),
            if (loading)
              const SliverToBoxAdapter(child: SizedBox(height: 260, child: Loading(message: 'Loading products')))
            else if (error != null)
              SliverToBoxAdapter(child: SizedBox(height: 260, child: ErrorRetry(message: error!, onRetry: () => _load(1))))
            else if (items.isEmpty)
              const SliverToBoxAdapter(child: SizedBox(height: 260, child: EmptyState(icon: 'bag', title: 'No products found', message: 'Try another category or change the filters.')))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                sliver: SliverLayoutBuilder(builder: (context, c) {
                  final w = (c.crossAxisExtent - 12) / 2;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: w * .87 + 146),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _RefurbCard(
                        p: items[i],
                        cartBusy: busy.contains(items[i]['id']),
                        onCart: () => _addToCart(items[i]),
                        onWish: () => _toggleWish(items[i]),
                      ),
                      childCount: items.length,
                    ),
                  );
                }),
              ),
            SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom, child: more ? const Loading() : null)),
          ]),
        ),
      ),
    );
  }
}

/// `.hdr` — orange header: back, title, wishlist, cart, search, trust chips.
class _Header extends StatelessWidget {
  const _Header({required this.cartCount});
  final int cartCount;

  Widget _circ(String icon, VoidCallback onTap, {int badge = 0}) => GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))]),
            alignment: Alignment.center,
            child: AppIcon(icon, size: 20, color: AppColors.ink, stroke: icon == 'back' ? 2 : 1.9),
          ),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white, width: 1.5)),
                child: Text('$badge', style: AppText.b(10, color: Colors.white, w: FontWeight.w700)),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 16),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              _circ('back', () => context.canPop() ? context.pop() : context.go('/')),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Refurbished', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Certified devices, like new', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
                ]),
              ),
              _circ('heart', () => context.push('/wishlist')),
              const SizedBox(width: 12),
              _circ('cart', () => context.push('/cart'), badge: cartCount),
            ]),
          ),
          GestureDetector(
            onTap: () => context.push('/search'),
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23), boxShadow: const [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 14, offset: Offset(0, 4))]),
              child: Row(children: [
                const AppIcon('search', size: 19, color: AppColors.ink3, stroke: 2),
                const SizedBox(width: 10),
                Expanded(child: Text('Search refurbished laptops, desktops…', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.ink3))),
              ]),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(children: [
              for (final (i, (icon, label)) in const [('check', 'Quality tested'), ('shield', 'With warranty'), ('tag', 'Up to 86% off')].indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Container(
                  height: 28,
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: .35))),
                  child: Row(children: [
                    AppIcon(icon, size: 13, color: Colors.white, stroke: 2.2),
                    const SizedBox(width: 5),
                    Text(label, style: AppText.b(11, color: Colors.white, w: FontWeight.w600)),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      );
}

/// `.ct` — category tile; "All" shows the four devices in a 2×2.
class _CatTile extends StatelessWidget {
  const _CatTile({required this.cat, required this.selected, required this.onTap});
  final (String, String, String?) cat;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final art = cat.$3;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 92,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 92,
            height: 84,
            decoration: BoxDecoration(
              color: selected ? AppColors.orangeSoft : AppColors.bg2,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? AppColors.orange : AppColors.bg2, width: 1.5),
            ),
            child: Stack(children: [
              Center(
                child: art != null
                    ? DeviceArt(art, width: 58)
                    : SizedBox(
                        width: 60,
                        child: Wrap(spacing: 4, runSpacing: 4, children: [
                          for (final k in const ['laptop', 'desktop', 'printer', 'projector'])
                            Container(
                              width: 28,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6)),
                              child: DeviceArt(k, width: 24),
                            ),
                        ]),
                      ),
              ),
              if (selected)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                    child: const AppIcon('check', size: 11, color: Colors.white, stroke: 3),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Text(cat.$1, style: AppText.b(13, color: selected ? AppColors.orange : AppColors.ink, w: selected ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }
}

/// `.pill` — Filter / Sort buttons.
class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, this.onTap, this.active = false, this.trailingDown = false});
  final String icon, label;
  final VoidCallback? onTap;
  final bool active, trailingDown;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: active ? AppColors.orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? AppColors.orange : AppColors.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            AppIcon(icon, size: 15, color: active ? AppColors.orange : AppColors.ink, stroke: 2),
            const SizedBox(width: 6),
            Text(label, style: AppText.b(12.5, color: active ? AppColors.orange : AppColors.ink, w: FontWeight.w600)),
            if (trailingDown) ...[const SizedBox(width: 4), const AppIcon('down', size: 14, color: AppColors.ink3, stroke: 2.2)],
          ]),
        ),
      );
}

/// `.pc` — refurbished product card with wishlist heart and Add to cart / In cart.
class _RefurbCard extends StatelessWidget {
  const _RefurbCard({required this.p, required this.cartBusy, required this.onCart, required this.onWish});
  final Map<String, dynamic> p;
  final bool cartBusy;
  final VoidCallback onCart, onWish;
  @override
  Widget build(BuildContext context) {
    final price = OfferPrice.listing(p);
    final name = str(p['product_name'], '').replaceAll(RegExp(r'\(\s*Refurbished\s*\)', caseSensitive: false), '').trim().replaceAll(RegExp(r'^"+|"+$'), '');
    final rating = toNum(p['average_rating']);
    final inCart = asList(p['cart_item']).isNotEmpty;
    final inWish = asList(p['wishlist_item']).isNotEmpty;
    return GestureDetector(
      onTap: () => context.push(productRoute(p)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x0A0B1220), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: LayoutBuilder(builder: (context, c) {
          final imgH = c.maxWidth * .87;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: imgH,
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
              child: Stack(children: [
                Center(child: NetImg(productImage(p), width: imgH * .78, height: imgH * .78, fit: BoxFit.contain, bg: AppColors.bg2)),
                if (price.percent > 0) Positioned(left: 8, top: 8, child: Tag('${price.percent}% off', bg: Colors.white, fg: AppColors.green)),
                Positioned(
                  right: 8,
                  top: 8,
                  child: GestureDetector(
                    onTap: onWish,
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: AppIcon('heart', size: 16, color: inWish ? AppColors.orange : AppColors.ink3, fill: inWish ? AppColors.orange : null),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(children: [
                Expanded(child: Text(str(p['brand_name'], ''), maxLines: 1, style: AppText.b(11, color: AppColors.muted, w: FontWeight.w500))),
                if (rating > 0) ...[
                  const AppIcon('star', size: 11, color: AppColors.orange, stroke: 0, fill: AppColors.orange),
                  const SizedBox(width: 3),
                  Text(rating.toStringAsFixed(1), style: AppText.b(11, color: AppColors.ink3, w: FontWeight.w600)),
                ],
              ]),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: SizedBox(height: 34, child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w500, height: 17))),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Text(inr(price.sellingPrice, decimals: false), style: AppText.h(16)),
                const SizedBox(width: 6),
                if (price.percent > 0)
                  Flexible(child: Text(inr(price.costPrice, decimals: false), maxLines: 1, overflow: TextOverflow.clip, style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough))),
              ]),
            ),
            const Spacer(),
            GestureDetector(
              onTap: cartBusy ? null : (inCart ? () => context.push('/cart') : onCart),
              child: Container(
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: inCart ? AppColors.greenSofter : AppColors.orangeSoft, borderRadius: BorderRadius.circular(12)),
                child: cartBusy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                    : Row(mainAxisSize: MainAxisSize.min, children: [
                        AppIcon(inCart ? 'check' : 'cart', size: inCart ? 14 : 15, color: inCart ? AppColors.green : AppColors.orange, stroke: inCart ? 2.6 : 2),
                        const SizedBox(width: 6),
                        Text(inCart ? 'In cart' : 'Add to cart', style: AppText.b(12.5, color: inCart ? AppColors.green : AppColors.orange, w: FontWeight.w700)),
                      ]),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}
