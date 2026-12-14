import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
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
    final cartCount = (ref.watch(cartProvider).valueOrNull ?? const []).length;
    final catLabel = _refurbCats.firstWhere((c) => c.$2 == category, orElse: () => _refurbCats.first).$1;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          _Bar(cartCount: cartCount),
          Expanded(child: RefreshIndicator(
          onRefresh: () => _load(1),
          child: CustomScrollView(controller: scroll, slivers: [
            const SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(
              child: Container(
                height: 46,
                decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    for (final (label, name, _) in _refurbCats)
                      InkWell(
                        onTap: () => _pickCategory(name),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: name == category ? AppColors.orange : Colors.transparent, width: 2.5))),
                          child: Text(label, style: AppText.b(13, color: name == category ? AppColors.orange : AppColors.ink3, w: name == category ? FontWeight.w700 : FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  Expanded(
                    child: Text(loading ? 'Loading…' : '$total product${total == 1 ? '' : 's'}${category.isEmpty ? '' : ' · $catLabel'}',
                        style: AppText.b(12.5, color: AppColors.muted)),
                  ),
                  _Link(icon: 'filter', label: _activeFilters > 0 ? 'Filter ($_activeFilters)' : 'Filter', active: _activeFilters > 0, onTap: allFilters.isEmpty ? null : _openFilters),
                  const SizedBox(width: 18),
                  _Link(icon: 'sort', label: sortOptions.firstWhere((s) => s.$1 == sortBy).$2, onTap: _openSort),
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
                  final w = (c.crossAxisExtent - 14) / 2;
                  return SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 22, mainAxisExtent: shopTileHeight(context, w)),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => ShopTile(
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
        )),
        ]),
      ),
    );
  }
}

/// Fixed orange bar: back, title, wishlist, cart; search scrolls under it.
class _Bar extends StatelessWidget {
  const _Bar({required this.cartCount});
  final int cartCount;

  Widget _circ(String icon, VoidCallback onTap, {int badge = 0}) => GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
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
  Widget build(BuildContext context) => TopBar(
        child: Row(children: [
              _circ('back', () => context.canPop() ? context.pop() : context.go('/')),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Refurbished', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Quality tested · With warranty', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
                ]),
              ),
              _circ('heart', () => context.push('/wishlist')),
              const SizedBox(width: 12),
              _circ('cart', () => context.push('/cart'), badge: cartCount),
            ]),
      );
}

/// `.hdr` — orange header under the fixed bar: search.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(bottom: 16),
        decoration: const BoxDecoration(gradient: orangeBar),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            onTap: () => context.push('/search'),
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              child: Row(children: [
                const AppIcon('search', size: 18, color: AppColors.muted, stroke: 2),
                const SizedBox(width: 10),
                Expanded(child: Text('Search refurbished laptops, desktops…', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.muted))),
              ]),
            ),
          ),
        ]),
      );
}

/// Plain Filter / Sort text link.
class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.label, this.onTap, this.active = false});
  final String icon, label;
  final VoidCallback? onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AppIcon(icon, size: 14, color: active ? AppColors.orange : AppColors.ink2, stroke: 2),
          const SizedBox(width: 5),
          Text(label, style: AppText.b(12.5, color: active ? AppColors.orange : AppColors.ink2, w: FontWeight.w600)),
        ]),
      );
}
