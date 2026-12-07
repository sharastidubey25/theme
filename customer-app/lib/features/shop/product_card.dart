import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/widgets/kit.dart';

String productImage(Map<String, dynamic> p) {
  final g = p['product_gallery'];
  final list = g is List ? g.map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).toList() : <String>[];
  return CdnPath.url(CdnPath.productGallery, list.isEmpty ? null : list.first);
}

String productRoute(Map<String, dynamic> p) =>
    '/product?slug=${Uri.encodeComponent('${p['product_slug'] ?? ''}')}&pid=${p['partnerProductID'] ?? ''}&title=${Uri.encodeComponent('${p['product_name'] ?? ''}')}';

/// `.pc` product card from the home design.
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.width = 148, this.trailing});
  final Map<String, dynamic> product;
  final double width;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final price = OfferPrice.listing(product);
    final name = '${product['product_name'] ?? ''}'.replaceAll(RegExp(r'\(\s*Refurbished\s*\)', caseSensitive: false), '').trim();
    return GestureDetector(
      onTap: () => context.push(productRoute(product)),
      child: SizedBox(
        width: width,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: width,
            height: width,
            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(16)),
            child: Stack(children: [
              Center(child: NetImg(productImage(product), width: width * .73, height: width * .73, fit: BoxFit.contain, bg: AppColors.bg2)),
              if (price.percent > 0) Positioned(left: 8, top: 8, child: Tag('${price.percent}% off', bg: Colors.white, fg: AppColors.green)),
              if (trailing != null) Positioned(right: 6, top: 6, child: trailing!),
            ]),
          ),
          const SizedBox(height: 10),
          Text(str(product['brand_name'], ''), maxLines: 1, style: AppText.b(11, color: AppColors.muted, w: FontWeight.w500)),
          const SizedBox(height: 2),
          SizedBox(
            height: 34,
            child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w500, height: 17)),
          ),
          const SizedBox(height: 6),
          Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 6, children: [
            Text(inr(price.sellingPrice, decimals: false), style: AppText.h(15)),
            if (price.percent > 0) Text(inr(price.costPrice, decimals: false), style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough)),
          ]),
          if (toNum(product['average_rating']) > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                const AppIcon('star', size: 12, color: AppColors.orange, stroke: 0, fill: AppColors.orange),
                const SizedBox(width: 3),
                Text(toNum(product['average_rating']).toStringAsFixed(1), style: AppText.b(11.5, color: AppColors.ink3, w: FontWeight.w600)),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// Horizontal rail of product cards (bleeds to the right edge like `.rail`).
class ProductRail extends StatelessWidget {
  const ProductRail({super.key, required this.items});
  final List<Map<String, dynamic>> items;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 252,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => ProductCard(product: items[i]),
        ),
      );
}
