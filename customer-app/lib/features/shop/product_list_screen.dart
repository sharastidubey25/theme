import 'dart:async';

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
import '../../shared/widgets/kit.dart';
import 'product_card.dart';
import 'product_list_common.dart';

/// RN ProductList: product/all-products with filters (product/all-product-filters), sort and paging.
/// Design: design-html/30-product-list.html (generator: _generators/gen_product_list.py) — same look as Refurbished.
class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key, this.title, this.type = '', this.category = '', this.brand = ''});
  final String? title;
  final String type, category, brand;
  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> with ShopActions {
  late final Map<String, String> filters = {'category': widget.category, 'brand': widget.brand, 'type': widget.type};
  String sortBy = 'newest';
  List<({String by, List<Map<String, dynamic>> values})> allFilters = [];
  final items = <Map<String, dynamic>>[];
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

  Future<void> _loadFilters() async {
    try {
      final r = await ref.read(apiProvider).getAllProductFilters();
      final d = r.map;
      setState(() => allFilters = [for (final k in d.keys) (by: k, values: asList(d[k]))]);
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
            sortBy: sortBy,
            category: f['category'] ?? '',
            brand: f['brand'] ?? '',
            type: f['type'] ?? '',
            price: f['price'] ?? '',
            storage: f['storage'] ?? '',
            screen: f['screen'] ?? '',
            screenType: f['screenType'] ?? '',
            gpuType: f['gpuType'] ?? '',
            gpuBrand: f['gpuBrand'] ?? '',
            ram: f['ram'] ?? '',
          );
      final d = r.map;
      if (!mounted || req != _req) return;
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

  /// ProductList.setFilter — comma-separated multi-select per filter key.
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
                LinkText('Reset filters', onTap: () => set(() {
                      filters
                        ..clear()
                        ..addAll({'category': widget.category, 'brand': widget.brand, 'type': widget.type});
                    })),
              ]),
            ),
            Flexible(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 12), shrinkWrap: true, children: [
                for (final f in allFilters.where((f) => f.by != 'price' && f.values.isNotEmpty)) ...[
                  FieldLabel(enumProductFilter[f.by] ?? f.by, top: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final v in f.values)
                      PillChip(
                        '${v['name']}',
                        check: true,
                        count: v['product_count'] == null ? null : int.tryParse('${v['product_count']}'),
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

  /// Filters the user picked in the sheet (not the ones the screen was opened with).
  Map<String, String> get _picked => {
        for (final e in filters.entries)
          if (e.value.isNotEmpty && !(e.key == 'type' && e.value == widget.type) && !(e.key == 'category' && e.value == widget.category) && !(e.key == 'brand' && e.value == widget.brand))
            e.key: e.value,
      };

  int get _activeFilters => _picked.length;

  void _clearFilters() {
    filters
      ..clear()
      ..addAll({'category': widget.category, 'brand': widget.brand, 'type': widget.type});
    _load(1);
  }

  Future<void> _openSort() async {
    final p = await pickFromSheet<(String, String)>(context, title: 'Sort by', items: sortOptions, labelOf: (s) => s.$2, search: false, selected: sortOptions.firstWhere((s) => s.$1 == sortBy));
    if (p != null && p.$1 != sortBy) {
      sortBy = p.$1;
      _load(1);
    }
  }

  Widget _link(String icon, String label, VoidCallback? onTap, {bool active = false}) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AppIcon(icon, size: 14, color: active ? AppColors.orange : AppColors.ink2, stroke: 2),
          const SizedBox(width: 5),
          Text(label, style: AppText.b(12.5, color: active ? AppColors.orange : AppColors.ink2, w: FontWeight.w600)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final title = widget.title ?? (widget.brand.isNotEmpty ? widget.brand : (widget.category.isNotEmpty ? widget.category : 'All products'));
    final cartCount = (ref.watch(cartProvider).valueOrNull ?? const []).length;
    final count = loading ? 'Loading…' : '$total product${total == 1 ? '' : 's'}';
    final picked = _picked.values.expand((v) => v.split(',')).where((v) => v.isNotEmpty).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          _Bar(title: title, sub: count, cartCount: cartCount),
          Expanded(child: RefreshIndicator(
          color: AppColors.orange,
          onRefresh: () => _load(1),
          child: CustomScrollView(controller: scroll, slivers: [
            const SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(children: [
                  Expanded(child: Text(count, style: AppText.b(12.5, color: AppColors.muted))),
                  _link('filter', _activeFilters > 0 ? 'Filter ($_activeFilters)' : 'Filter', allFilters.isEmpty ? null : _openFilters, active: _activeFilters > 0),
                  const SizedBox(width: 18),
                  _link('sort', sortOptions.firstWhere((s) => s.$1 == sortBy).$2, _openSort),
                ]),
              ),
            ),
            if (picked.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(children: [
                    Flexible(child: Text(picked.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12, color: AppColors.ink3))),
                    const SizedBox(width: 10),
                    GestureDetector(onTap: _clearFilters, child: Text('Clear', style: AppText.b(12, color: AppColors.orange, w: FontWeight.w700))),
                  ]),
                ),
              ),
            if (loading)
              const SliverToBoxAdapter(child: SizedBox(height: 300, child: Loading(message: 'Loading products')))
            else if (error != null)
              SliverToBoxAdapter(child: SizedBox(height: 300, child: ErrorRetry(message: error!, onRetry: () => _load(1))))
            else if (items.isEmpty)
              const SliverToBoxAdapter(child: SizedBox(height: 300, child: EmptyState(icon: 'bag', title: 'No products found', message: 'Try changing the filters.')))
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
                        onCart: () => addToCart(items[i]),
                        onWish: () => toggleWish(items[i]),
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
  const _Bar({required this.title, required this.sub, required this.cartCount});
  final String title, sub;
  final int cartCount;

  Widget _circ(String icon, VoidCallback onTap, {int badge = 0}) => GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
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
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(22, color: Colors.white, height: 27)),
                  Text(sub, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
              _circ('heart', () => context.push('/wishlist')),
              const SizedBox(width: 12),
              _circ('cart', () => context.push('/cart'), badge: cartCount),
            ]),
      );
}

/// Orange header under the fixed bar: search.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(bottom: 16),
        decoration: const BoxDecoration(gradient: orangeBar),
        child: Column(children: [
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
                Text('Search laptops, printers…', style: AppText.b(14, color: AppColors.muted)),
              ]),
            ),
          ),
        ]),
      );
}
