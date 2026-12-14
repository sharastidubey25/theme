import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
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
            height: MediaQuery.textScalerOf(context).scale(13) / 13 * 34,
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
        // photo 148 + text part, which grows with the phone's font size
        height: 148 + 114 * MediaQuery.textScalerOf(context).scale(13) / 13,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => ProductCard(product: items[i]),
        ),
      );
}

/// Grid cell height for a [ShopTile] of width [w]; the text part grows with the phone's font size.
double shopTileHeight(BuildContext context, double w) => w * .87 + 118 * MediaQuery.textScalerOf(context).scale(13) / 13;

/// Shared listing tile (Refurbished, Product list) — borderless product tile: photo (heart), brand · rating, name, price / MRP / % off, "Add to cart" link.
class ShopTile extends StatelessWidget {
  const ShopTile({super.key, required this.p, required this.cartBusy, required this.onCart, required this.onWish});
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
      behavior: HitTestBehavior.opaque,
      child: LayoutBuilder(builder: (context, c) {
        final imgH = c.maxWidth * .87;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: imgH,
            decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
            child: Stack(children: [
              Center(child: NetImg(productImage(p), width: imgH * .75, height: imgH * .75, fit: BoxFit.contain, bg: AppColors.bg2)),
              Positioned(
                right: 4,
                top: 4,
                child: IconButton(
                  onPressed: onWish,
                  visualDensity: VisualDensity.compact,
                  icon: AppIcon('heart', size: 18, color: inWish ? AppColors.orange : AppColors.muted, fill: inWish ? AppColors.orange : null),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text(str(p['brand_name'], ''), maxLines: 1, style: AppText.b(11.5, color: AppColors.muted))),
            if (rating > 0) Text('★ ${rating.toStringAsFixed(1)}', style: AppText.b(11.5, color: AppColors.muted)),
          ]),
          const SizedBox(height: 2),
          SizedBox(height: 34, child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w500, height: 17))),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(inr(price.sellingPrice, decimals: false), style: AppText.h(15.5)),
            if (price.percent > 0) ...[
              const SizedBox(width: 6),
              Flexible(child: Text(inr(price.costPrice, decimals: false), maxLines: 1, overflow: TextOverflow.clip, style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough))),
              const SizedBox(width: 6),
              Text('${price.percent}% off', style: AppText.b(11.5, color: AppColors.green, w: FontWeight.w600)),
            ],
          ]),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: cartBusy ? null : (inCart ? () => context.push('/cart') : onCart),
            behavior: HitTestBehavior.opaque,
            child: cartBusy
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                : Text(inCart ? 'In cart ✓' : 'Add to cart',
                    style: AppText.b(13, color: inCart ? AppColors.ink3 : AppColors.orange, w: inCart ? FontWeight.w600 : FontWeight.w700)),
          ),
        ]);
      }),
    );
  }
}
