import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';
import 'product_list_common.dart';

/// RN SearchProduct: free-text search with sort, paged.
class SearchProductScreen extends ConsumerStatefulWidget {
  const SearchProductScreen({super.key});
  @override
  ConsumerState<SearchProductScreen> createState() => _SearchProductScreenState();
}

class _SearchProductScreenState extends ConsumerState<SearchProductScreen> {
  final q = TextEditingController();
  String sortBy = 'newest';
  final items = <Map<String, dynamic>>[];
  int page = 1;
  bool hasNext = false, loading = false, more = false, searched = false;
  String? error;
  Timer? debounce;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 400 && hasNext && !more) _load(page + 1);
    });
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<void> _load(int p) async {
    if (q.text.trim().isEmpty) return setState(() { items.clear(); searched = false; });
    setState(() {
      if (p == 1) {
        loading = true;
        error = null;
      } else {
        more = true;
      }
    });
    try {
      final r = await ref.read(apiProvider).getAllProducts(page: p, search: q.text.trim(), sortBy: sortBy);
      final d = r.map;
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        page = p;
        searched = true;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Search',
        header: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Column(children: [
            SearchBox(
              hint: 'Enter name or brand of product…',
              controller: q,
              autofocus: true,
              onChanged: (_) {
                debounce?.cancel();
                debounce = Timer(const Duration(milliseconds: 450), () => _load(1));
              },
              onSubmitted: (_) => _load(1),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Text('Sort by', style: AppText.b(12.5, color: AppColors.ink3, w: FontWeight.w600)),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: sortOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => PillChip(sortOptions[i].$2, selected: sortBy == sortOptions[i].$1, onTap: () {
                      sortBy = sortOptions[i].$1;
                      _load(1);
                    }),
                  ),
                ),
              ),
            ]),
          ]),
        ),
        body: !searched && !loading
            ? const EmptyState(icon: 'search', title: 'Find laptops, printers & more', message: 'Search by product name or brand.')
            : ProductGrid(items: items, loading: loading, more: more, error: error, onRetry: () => _load(1), scroll: scroll, onRefresh: () => _load(1), emptyTitle: 'No results for “${q.text}”'),
      );
}
