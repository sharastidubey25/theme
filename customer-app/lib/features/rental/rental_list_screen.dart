import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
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

// Rental listing — design-html/11-rent-list.html (generator: _generators/gen_rent_list.py).
// RN RentalList: product/rental/all-products + filters, add/remove cart with rentalProductID.

/// (rental category id, label) — the header tabs; id doubles as the device art name.
const _rentTabs = [('laptop', 'Laptop'), ('desktop', 'Desktop'), ('printer', 'Printer'), ('projector', 'Projector')];

class RentalListScreen extends ConsumerStatefulWidget {
  const RentalListScreen({super.key, required this.category});
  final String category;
  @override
  ConsumerState<RentalListScreen> createState() => _RentalListScreenState();
}

class _RentalListScreenState extends ConsumerState<RentalListScreen> {
  late String category = widget.category.toLowerCase();
  final filters = <String, String>{};
  List<({String by, List<Map<String, dynamic>> values})> allFilters = [];
  final items = <Map<String, dynamic>>[];
  int page = 1, total = 0, _req = 0;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final busy = <Object>{};
  final scroll = ScrollController();

  String get _label => _rentTabs.firstWhere((t) => t.$1 == category, orElse: () => (category, titleCase(category))).$2;

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 400 && hasNext && !more && !loading) _load(page + 1);
    });
    _filters();
    _load(1);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> _filters() async {
    final cat = category;
    try {
      final d = (await ref.read(apiProvider).getAllRentalProductFilters(category: cat)).map;
      if (mounted && cat == category) setState(() => allFilters = [for (final k in d.keys) (by: k, values: asList(d[k]))]);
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
      final d = (await ref.read(apiProvider).getAllRentalProducts({'category': category, ...filters}, page: p)).map;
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
      if (mounted && req == _req) {
        setState(() {
          loading = more = false;
          error = e.message;
        });
      }
    }
  }

  void _switchCategory(String c) {
    if (c == category) return;
    setState(() {
      category = c;
      filters.clear();
      allFilters = [];
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    _filters();
    _load(1);
  }

  /// Cart row id for this rental product: from the live cart once loaded, else the listing's cart_item.
  Object? _cartId(Map<String, dynamic> it, List<Map<String, dynamic>>? cart) {
    if (cart != null) return cart.where((c) => '${c['rental_product_id']}' == '${it['id']}').firstOrNull?['id'];
    return asList(it['cart_item']).firstOrNull?['id'];
  }

  Future<void> _cart(Map<String, dynamic> it, Object? cartId) async {
    if (!await ensureLoggedIn(context, ref)) return;
    final remove = cartId != null;
    setState(() => busy.add(it['id']));
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(cartID: cartId ?? 0, rentalProductID: it['id'], quantity: remove ? 0 : 1);
      if (mounted) toast(context, remove ? 'Product removed from cart' : 'Product added to cart');
      it['cart_item'] = const [];
      ref.invalidate(cartProvider);
      await ref.read(cartProvider.future);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(it['id']));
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Expanded(child: Text('Filters', style: AppText.h(19))),
                    LinkText('Reset', onTap: () => set(filters.clear)),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  children: [
                    for (final f in allFilters.where((f) => f.values.isNotEmpty && f.by != 'category')) ...[
                      FieldLabel(enumProductFilter[f.by] ?? f.by, top: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final v in f.values)
                            PillChip(
                              '${v['name'] ?? v['item']}',
                              check: true,
                              selected: (filters[f.by] ?? '').split(',').contains('${v['name'] ?? v['item']}'),
                              onTap: () => set(() => _toggle(f.by, '${v['name'] ?? v['item']}')),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              FootBar(child: AppButton('Show results', onTap: () => Navigator.pop(ctx))),
            ],
          ),
        ),
      ),
    );
    _load(1);
  }

  int get _activeFilters => filters.values.where((v) => v.isNotEmpty).length;

  @override
  Widget build(BuildContext context) {
    final cartAsync = ref.watch(cartProvider);
    final cart = cartAsync.hasValue ? cartAsync.value : null;
    final brands = [
      for (final f in allFilters.where((f) => f.by == 'brand'))
        for (final v in f.values) '${v['name'] ?? v['item']}',
    ];
    final brand = filters['brand'] ?? '';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(cartProvider);
            await _load(1);
          },
          child: CustomScrollView(
            controller: scroll,
            slivers: [
              SliverToBoxAdapter(
                child: _Header(title: 'Rent a ${_label.toLowerCase()}', category: category, cartCount: (cart ?? const []).length, onTab: _switchCategory),
              ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(14)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        for (final (i, (icon, label)) in const [('calendar', 'Monthly plans'), ('truck', 'Delivered & set up'), ('office', 'Home & office')].indexed) ...[
                          if (i > 0) const SizedBox(width: 16),
                          AppIcon(icon, size: 14, color: AppColors.orange, stroke: 2),
                          const SizedBox(width: 5),
                          Text(
                            label,
                            style: AppText.b(11.5, color: AppColors.ink2, w: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(loading ? 'Loading…' : '$total ${_label.toLowerCase()}${total == 1 ? '' : 's'}', style: AppText.h(16)),
                            Text('Prices per month', style: AppText.b(11.5, color: AppColors.ink3)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: allFilters.isEmpty ? null : _openFilters,
                        child: Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: _activeFilters > 0 ? AppColors.orangeSoft : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _activeFilters > 0 ? AppColors.orange : AppColors.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon('filter', size: 15, color: _activeFilters > 0 ? AppColors.orange : AppColors.ink, stroke: 2),
                              const SizedBox(width: 6),
                              Text(
                                _activeFilters > 0 ? 'Filter ($_activeFilters)' : 'Filter',
                                style: AppText.b(12.5, color: _activeFilters > 0 ? AppColors.orange : AppColors.ink, w: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (brands.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      itemCount: brands.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final name = i == 0 ? '' : brands[i - 1];
                        final on = brand == name;
                        return GestureDetector(
                          onTap: () {
                            if (on) return;
                            setState(() => filters['brand'] = name);
                            _load(1);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: on ? AppColors.ink : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: on ? AppColors.ink : AppColors.line),
                            ),
                            child: Text(
                              i == 0 ? 'All brands' : _clean(name),
                              style: AppText.b(12.5, color: on ? Colors.white : AppColors.ink2, w: on ? FontWeight.w600 : FontWeight.w500),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              if (loading)
                const SliverToBoxAdapter(
                  child: SizedBox(height: 260, child: Loading(message: 'Loading products')),
                )
              else if (error != null)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 260,
                    child: ErrorRetry(message: error!, onRetry: () => _load(1)),
                  ),
                )
              else if (items.isEmpty)
                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: 260,
                    child: EmptyState(icon: 'box', title: 'No rental products', message: 'Try another category or change the filters.'),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final it = items[i];
                      final cartId = _cartId(it, cart);
                      return _RentCard(item: it, inCart: cartId != null, busy: busy.contains(it['id']), onCart: () => _cart(it, cartId));
                    },
                  ),
                ),
              if (!loading && error == null && !hasNext) const SliverToBoxAdapter(child: _HelpCard()),
              SliverToBoxAdapter(
                child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom, child: more ? const Loading() : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.hdr` — orange header: back, title, cart, category tabs.
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.category, required this.cartCount, required this.onTab});
  final String title, category;
  final int cartCount;
  final ValueChanged<String> onTab;

  static const _shadow = [BoxShadow(color: Color(0x1F7A2E00), blurRadius: 10, offset: Offset(0, 3))];

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: 16),
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(title, maxLines: 1, style: AppText.h(22, color: Colors.white, height: 27)),
                    ),
                    Text(
                      'Pick a device · pay monthly',
                      style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/cart'),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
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
                          decoration: BoxDecoration(
                            color: AppColors.ink,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            cartCount > 9 ? '9+' : '$cartCount',
                            style: AppText.b(10, color: Colors.white, w: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final (i, (id, label)) in _rentTabs.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onTab(id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 62,
                      decoration: BoxDecoration(
                        color: id == category ? Colors.white : Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: id == category ? Colors.white : Colors.white.withValues(alpha: .35)),
                        boxShadow: id == category ? const [BoxShadow(color: Color(0x2E7A2E00), blurRadius: 14, offset: Offset(0, 6))] : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 34,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: id == category ? AppColors.orangeSoft : Colors.white, borderRadius: BorderRadius.circular(7)),
                            child: DeviceArt(id, width: 28),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: AppText.b(12, color: id == category ? AppColors.orange : Colors.white, w: id == category ? FontWeight.w700 : FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// Trim + drop invisible marks (live data has "Otek ", "\u200eBluetooth, …").
String _clean(Object? v) => str(v, '').replaceAll(RegExp('[\u200b\u200e\u200f\ufeff]'), '').trim();

/// Card title: the processor for computers; for printers/projectors (no processor) the model name pulled from the
/// description — "Model: X", else "The X is/offers…", else "[brand] [model]…" — dropping "/ alt" and "(codes)";
/// else "[brand] [type] [category]". Same rules as model()/title() in _generators/gen_rent_list.py.
String rentalTitle(Map<String, dynamic> it) {
  final proc = str(it['processor'], '').trim();
  if (proc.isNotEmpty) return proc;
  final brand = _clean(it['brand']);
  final t = str(it['description'], '').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(RegExp(r'&nbsp;|​| '), ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim();
  var name = '';
  final m1 = RegExp(r'\bModel\s*:?\s+(.{2,40}?)\s+(?:Printer|Type|Functions?|Print|Brand|Colou?r|Projector|Resolution)\b').firstMatch(t);
  if (m1 != null) {
    name = m1.group(1)!;
  } else {
    final m2 = RegExp(r'^(?:The\s+)?(.{3,45}?)\s+(?:is|offers|are|delivers)\b').firstMatch(t);
    if (m2 != null && m2.group(1)!.split(' ').length <= 6) name = m2.group(1)!;
    if (name.isEmpty && brand.isNotEmpty && t.toLowerCase().startsWith('${brand.toLowerCase()} ')) name = t.split(' ').take(2).join(' ');
  }
  name = name.split(' / ').first.replaceAll(RegExp(r'\s*\(.*?\)'), '').replaceAll(RegExp(r'^[\s:,\-]+|[\s:,\-]+$'), '');
  if (name.isNotEmpty) return brand.isNotEmpty && !name.toLowerCase().startsWith(brand.toLowerCase()) ? '$brand $name' : name;
  final kind = _clean(it['printer_type']).isNotEmpty ? _clean(it['printer_type']) : _clean(it['projector_type']);
  return [brand, kind, str(it['category'], '').toLowerCase()].where((e) => e.isNotEmpty).join(' ');
}

/// `.rl` — rental list card: photo | brand · category, processor, spec chips, price per month, Add / Remove.
class _RentCard extends StatelessWidget {
  const _RentCard({required this.item, required this.inCart, required this.busy, required this.onCart});
  final Map<String, dynamic> item;
  final bool inCart, busy;
  final VoidCallback onCart;

  @override
  Widget build(BuildContext context) {
    final it = item;
    final price = OfferPrice(costPrice: toNum(it['selling_price']), discount: toNum(it['discount']));
    final gallery = it['product_gallery'];
    final g = gallery is List ? gallery.map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).toList() : <String>[];
    final specs = [
      if (str(it['ram'], '').isNotEmpty) '${it['ram']} RAM',
      if (str(it['storage'], '').isNotEmpty) '${it['storage']} storage',
      for (final k in const ['printer_type', 'printer_technology', 'projector_type', 'port'])
        if (_clean(it[k]).isNotEmpty) _clean(it[k]),
    ];
    final title = rentalTitle(it);
    return GestureDetector(
      onTap: () => context.push('/rental/product?id=${Uri.encodeComponent(str(it['product_unique_id'], ''))}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: const [BoxShadow(color: Color(0x0A0B1220), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 112,
                constraints: const BoxConstraints(minHeight: 122),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
                child: Stack(
                  children: [
                    Center(
                      child: NetImg(CdnPath.url(CdnPath.productGallery, g.firstOrNull), width: 96, height: 96, fit: BoxFit.contain, bg: AppColors.bg2),
                    ),
                    if (inCart)
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(5, 2, 7, 2),
                          decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(6)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AppIcon('check', size: 11, color: Colors.white, stroke: 3),
                              const SizedBox(width: 3),
                              Text(
                                'In cart',
                                style: AppText.b(10, color: Colors.white, w: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_clean(it['brand'])} · ${str(it['category'], '')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.b(11, color: AppColors.muted, w: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700, height: 19),
                    ),
                    if (specs.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          for (final s in specs)
                            Container(
                              height: 22,
                              padding: const EdgeInsets.symmetric(horizontal: 7),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(6)),
                              child: Text(
                                s,
                                style: AppText.b(11, color: AppColors.ink3, w: FontWeight.w500),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const Spacer(),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(inr(price.sellingPrice), maxLines: 1, style: AppText.h(16)),
                              ),
                              Text('/month', style: AppText.b(11, color: AppColors.ink3)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: busy ? null : onCart,
                          child: Container(
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: inCart ? Colors.white : AppColors.orangeSoft,
                              borderRadius: BorderRadius.circular(10),
                              border: inCart ? Border.all(color: AppColors.line) : null,
                            ),
                            child: busy
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AppIcon(inCart ? 'trash' : 'cart', size: inCart ? 14 : 15, color: inCart ? AppColors.ink3 : AppColors.orange, stroke: 2),
                                      const SizedBox(width: 5),
                                      Text(
                                        inCart ? 'Remove' : 'Add',
                                        style: AppText.b(12.5, color: inCart ? AppColors.ink3 : AppColors.orange, w: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.help` — end of the list: bulk / other-model requests go to Technical Support.
class _HelpCard extends StatelessWidget {
  const _HelpCard();
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => context.push('/support'),
    child: Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
            child: const AppIcon('headset', size: 22, color: AppColors.orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Need more units or another model?', style: AppText.h(14, color: Colors.white)),
                const SizedBox(height: 3),
                Text("Tell us what you need — we'll arrange it", style: AppText.b(12, color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
            child: const AppIcon('arrow', size: 16, color: Colors.white, stroke: 2.2),
          ),
        ],
      ),
    ),
  );
}
