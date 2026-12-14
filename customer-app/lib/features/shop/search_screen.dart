import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';
import 'product_card.dart';
import 'product_list_common.dart';

/// RN SearchProduct: free-text search with sort, paged.
/// Design: design-html/31-search.html (generator: _generators/gen_search.py).
class SearchProductScreen extends ConsumerStatefulWidget {
  const SearchProductScreen({super.key});
  @override
  ConsumerState<SearchProductScreen> createState() => _SearchProductScreenState();
}

const _recentKey = 'recent_searches';
const _popular = ['Refurbished laptop', 'Dell Latitude', 'Lenovo ThinkPad', 'HP printer'];

/// (device art, label, API category name) — same names as the Shop / Refurbished category lists.
const _browse = [
  ('laptop', 'Laptops', 'Laptop'),
  ('desktop', 'Desktops', 'Desktops'),
  ('printer', 'Printers', 'Printer'),
  ('projector', 'Projectors', 'Projector'),
];

class _SearchProductScreenState extends ConsumerState<SearchProductScreen> with ShopActions {
  final q = TextEditingController();
  final focus = FocusNode();
  String sortBy = 'newest';
  final items = <Map<String, dynamic>>[];
  int page = 1, total = 0, _req = 0;
  bool hasNext = false, loading = false, more = false, searched = false;
  String? error;
  Timer? debounce;
  final scroll = ScrollController();
  List<String> recent = [];

  @override
  void initState() {
    super.initState();
    recent = ref.read(sharedPrefsProvider).getStringList(_recentKey) ?? [];
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 500 && hasNext && !more && !loading) _load(page + 1);
    });
  }

  @override
  void dispose() {
    debounce?.cancel();
    q.dispose();
    focus.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _remember(String term) {
    final t = term.trim();
    if (t.isEmpty) return;
    recent = [t, ...recent.where((r) => r.toLowerCase() != t.toLowerCase())].take(6).toList();
    ref.read(sharedPrefsProvider).setStringList(_recentKey, recent);
  }

  void _clearRecent() {
    setState(() => recent = []);
    ref.read(sharedPrefsProvider).remove(_recentKey);
  }

  void _searchFor(String term) {
    q.text = term;
    q.selection = TextSelection.collapsed(offset: term.length);
    focus.unfocus();
    _remember(term);
    _load(1);
  }

  Future<void> _load(int p) async {
    if (q.text.trim().isEmpty) {
      _req++;
      return setState(() {
        items.clear();
        searched = loading = more = false;
        error = null;
      });
    }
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
      final d = (await ref.read(apiProvider).getAllProducts(page: p, search: q.text.trim(), sortBy: sortBy)).map;
      if (!mounted || req != _req) return;
      final pg = d['paginator'] is Map ? d['paginator'] as Map : const {};
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        page = p;
        total = int.tryParse('${pg['totalItems'] ?? ''}') ?? items.length;
        searched = true;
        hasNext = pg['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted && req == _req) setState(() { loading = more = false; error = e.message; });
    }
  }

  Future<void> _openSort() async {
    final p = await pickFromSheet<(String, String)>(context, title: 'Sort by', items: sortOptions, labelOf: (s) => s.$2, search: false, selected: sortOptions.firstWhere((s) => s.$1 == sortBy));
    if (p != null && p.$1 != sortBy) {
      sortBy = p.$1;
      _load(1);
    }
  }

  Widget _label(String t, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(children: [
          Expanded(child: Text(t, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6))),
          if (action != null) GestureDetector(onTap: onAction, child: Text(action, style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700))),
        ]),
      );

  Widget _rows(List<(Widget, String, VoidCallback)> rows) => Container(
        decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Column(children: [
          for (final (n, (lead, label, onTap)) in rows.indexed)
            InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 48,
                child: Row(children: [
                  const SizedBox(width: 16),
                  SizedBox(width: 30, child: Center(child: lead)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.only(right: 16),
                      decoration: BoxDecoration(border: n > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                      child: Row(children: [
                        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.ink))),
                        const AppIcon('right', size: 16, color: AppColors.line2, stroke: 2.2),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      );

  Widget _start() => ListView(padding: const EdgeInsets.only(bottom: 24), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, children: [
        if (recent.isNotEmpty) ...[
          _label('RECENT SEARCHES', action: 'Clear all', onAction: _clearRecent),
          _rows([for (final r in recent) (const AppIcon('clock', size: 18, color: AppColors.muted), r, () => _searchFor(r))]),
        ],
        _label('POPULAR'),
        _rows([for (final p in _popular) (const AppIcon('search', size: 18, color: AppColors.muted), p, () => _searchFor(p))]),
        _label('BROWSE CATEGORIES'),
        _rows([
          for (final (art, label, cat) in _browse)
            (DeviceArt(art, width: 30), label, () => context.push('/products?category=${Uri.encodeComponent(cat)}&title=${Uri.encodeComponent(label)}')),
        ]),
      ]);

  Widget _results() {
    final term = q.text.trim();
    return RefreshIndicator(
      color: AppColors.orange,
      onRefresh: () => _load(1),
      child: CustomScrollView(controller: scroll, keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, slivers: [
        if (!loading && error == null && items.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(children: [
                Expanded(child: Text('$total result${total == 1 ? '' : 's'} for “$term”', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.muted))),
                GestureDetector(
                  onTap: _openSort,
                  behavior: HitTestBehavior.opaque,
                  child: Row(children: [
                    const AppIcon('sort', size: 14, color: AppColors.ink2, stroke: 2),
                    const SizedBox(width: 5),
                    Text(sortOptions.firstWhere((s) => s.$1 == sortBy).$2, style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
          ),
        if (loading)
          const SliverToBoxAdapter(child: SizedBox(height: 300, child: Loading(message: 'Searching')))
        else if (error != null)
          SliverToBoxAdapter(child: SizedBox(height: 300, child: ErrorRetry(message: error!, onRetry: () => _load(1))))
        else if (items.isEmpty)
          SliverToBoxAdapter(child: SizedBox(height: 300, child: EmptyState(icon: 'search', title: 'No results for “$term”', message: 'Check the spelling or try a brand or model name.')))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            sliver: SliverLayoutBuilder(builder: (context, c) {
              final w = (c.crossAxisExtent - 14) / 2;
              return SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 22, mainAxisExtent: shopTileHeight(context, w)),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => ShopTile(p: items[i], cartBusy: busy.contains(items[i]['id']), onCart: () => addToCart(items[i]), onWish: () => toggleWish(items[i])),
                  childCount: items.length,
                ),
              );
            }),
          ),
        SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom, child: more ? const Loading() : null)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Column(children: [
            // orange header: back + live search field
            Container(
              padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 16),
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Row(children: [
                GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/'),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.only(left: 16, right: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                    child: Row(children: [
                      AppIcon('search', size: 18, color: q.text.isEmpty ? AppColors.muted : AppColors.ink3, stroke: 2),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: q,
                          focusNode: focus,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          cursorColor: AppColors.orange,
                          style: AppText.b(15, color: AppColors.ink),
                          decoration: InputDecoration(
                            hintText: 'Search laptops, printers, brands…',
                            hintStyle: AppText.b(14, color: AppColors.muted),
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            border: InputBorder.none,
                          ),
                          onChanged: (_) {
                            setState(() {});
                            debounce?.cancel();
                            debounce = Timer(const Duration(milliseconds: 450), () => _load(1));
                          },
                          onSubmitted: (t) {
                            debounce?.cancel();
                            _remember(t);
                            _load(1);
                          },
                        ),
                      ),
                      if (q.text.isNotEmpty)
                        IconButton(
                          onPressed: () {
                            debounce?.cancel();
                            q.clear();
                            focus.requestFocus();
                            _load(1);
                          },
                          visualDensity: VisualDensity.compact,
                          icon: const AppIcon('x', size: 16, color: AppColors.muted, stroke: 2.4),
                        )
                      else
                        const SizedBox(width: 12),
                    ]),
                  ),
                ),
              ]),
            ),
            Expanded(child: q.text.trim().isEmpty && !searched ? _start() : _results()),
          ]),
        ),
      );
}
