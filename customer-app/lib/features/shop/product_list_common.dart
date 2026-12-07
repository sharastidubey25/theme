import 'dart:async';

import 'package:flutter/material.dart';

import '../../shared/widgets/kit.dart';
import 'product_card.dart';

const sortOptions = [
  ('newest', 'Newest'),
  ('discount', 'Discount'),
  ('popular', 'Popularity'),
  ('priceLowToHigh', 'Price Low to High'),
  ('priceHighToLow', 'Price High to Low'),
  ('nameAtoZ', 'A to Z'),
  ('nameZtoA', 'Z to A'),
];

class ProductGrid extends StatelessWidget {
  const ProductGrid({super.key, required this.items, required this.loading, required this.more, required this.error, required this.onRetry, required this.scroll, required this.onRefresh, this.emptyTitle = 'No products found'});
  final List<Map<String, dynamic>> items;
  final bool loading, more;
  final String? error;
  final VoidCallback onRetry;
  final ScrollController scroll;
  final Future<void> Function() onRefresh;
  final String emptyTitle;
  @override
  Widget build(BuildContext context) {
    if (loading) return const Loading(message: 'Loading products');
    if (error != null) return ErrorRetry(message: error!, onRetry: onRetry);
    if (items.isEmpty) return EmptyState(icon: 'bag', title: emptyTitle, message: 'Try changing the filters.');
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(builder: (context, c) {
        final w = (c.maxWidth - 40 - 12) / 2;
        return GridView.builder(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 18, mainAxisExtent: w + 112),
          itemCount: items.length + (more ? 1 : 0),
          itemBuilder: (_, i) => i >= items.length ? const Loading() : ProductCard(product: items[i], width: w),
        );
      }),
    );
  }
}
