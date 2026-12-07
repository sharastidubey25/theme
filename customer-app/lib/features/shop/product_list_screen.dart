import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../shared/widgets/kit.dart';
import 'product_list_common.dart';

/// RN ProductList: product/all-products with filters (product/all-product-filters), sort and paging.
class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key, this.title, this.type = '', this.category = '', this.brand = ''});
  final String? title;
  final String type, category, brand;
  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  late final Map<String, String> filters = {'category': widget.category, 'brand': widget.brand, 'type': widget.type};
  String sortBy = 'newest';
  List<({String by, List<Map<String, dynamic>> values})> allFilters = [];
  final items = <Map<String, dynamic>>[];
  int page = 1;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 400 && hasNext && !more) _load(page + 1);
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
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        page = p;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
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

  int get _activeFilters => filters.entries.where((e) => e.value.isNotEmpty && !(e.key == 'type' && e.value == widget.type) && !(e.key == 'category' && e.value == widget.category) && !(e.key == 'brand' && e.value == widget.brand)).length;

  @override
  Widget build(BuildContext context) => PageFrame(
        title: widget.title ?? (widget.brand.isNotEmpty ? widget.brand : (widget.category.isNotEmpty ? widget.category : 'All products')),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Row(children: [
            Expanded(
              child: AppButton(_activeFilters > 0 ? 'Filters ($_activeFilters)' : 'Filter by', kind: BtnKind.outline, leading: 'filter', height: 42, onTap: allFilters.isEmpty ? null : _openFilters),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(sortOptions.firstWhere((s) => s.$1 == sortBy).$2, kind: BtnKind.outline, leading: 'sort', height: 42, onTap: () async {
                final p = await pickFromSheet<(String, String)>(context, title: 'Sort by', items: sortOptions, labelOf: (s) => s.$2, search: false, selected: sortOptions.firstWhere((s) => s.$1 == sortBy));
                if (p != null) {
                  sortBy = p.$1;
                  _load(1);
                }
              }),
            ),
          ]),
        ),
        body: ProductGrid(items: items, loading: loading, more: more, error: error, onRetry: () => _load(1), scroll: scroll, onRefresh: () => _load(1)),
      );
}
