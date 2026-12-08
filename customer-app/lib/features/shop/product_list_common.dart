import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/login_sheet.dart';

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

/// Cart + wishlist actions for listing screens that show [ShopTile]s (Product list, Search).
mixin ShopActions<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final busy = <Object>{};

  /// Re-read one product (cart_item / wishlist_item) after a cart or wishlist change.
  Future<void> refreshItem(Map<String, dynamic> p) async {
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

  Future<void> addToCart(Map<String, dynamic> p) async {
    if (!await ensureLoggedIn(context, ref)) return;
    setState(() => busy.add(p['id']));
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(masterProductID: p['id'] ?? 0, productID: p['partnerProductID'] ?? 0, partnerID: p['partnerID'] ?? 0, quantity: 1);
      if (mounted) toast(context, 'Product added to cart');
      ref.invalidate(cartProvider);
      p['cart_item'] = [{'product_id': p['partnerProductID']}];
      await refreshItem(p);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message.isEmpty ? 'Unable to add the product. Please try again later!' : e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(p['id']));
  }

  Future<void> toggleWish(Map<String, dynamic> p) async {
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
      await refreshItem(p);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(key));
  }
}
