import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import 'orders_common.dart';

// ============================================================== Wishlist — design-html/23-wishlist.html (generator: _generators/gen_wishlist.py)
// Myntra-style 2-col cards: tall photo with ✕ + rating, brand, name, price / (N% OFF), full-width MOVE TO CART strip.
final _wishlistProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => asList((await ref.watch(apiProvider).getWishlistItems()).data));

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});
  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
  final busy = <Object>{};

  Future<void> _removeFromWishlist(Map<String, dynamic> it) => ref
      .read(apiProvider)
      .addOrUpdateWishlistItem(wishlistID: it['id'] ?? 0, masterProductID: it['master_product_id'] ?? 0, productID: it['product_id'] ?? 0, partnerID: it['partner_id'] ?? 0);

  /// Adds the item to the cart, then takes it off the wishlist.
  Future<void> _moveToCart(Map<String, dynamic> it) async {
    final key = it['id'];
    setState(() => busy.add(key));
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(masterProductID: it['master_product_id'] ?? 0, productID: it['product_id'] ?? 0, partnerID: it['partner_id'] ?? 0, quantity: 1);
      ref.invalidate(cartProvider);
      await _removeFromWishlist(it);
      if (mounted) toast(context, 'Moved to cart');
      ref.invalidate(_wishlistProvider);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(key));
  }

  Future<void> _remove(Map<String, dynamic> it) async {
    final key = it['id'];
    if (busy.contains(key)) return;
    setState(() => busy.add(key));
    try {
      await _removeFromWishlist(it);
      if (mounted) toast(context, 'Product removed from wishlist');
      ref.invalidate(_wishlistProvider);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy.remove(key));
  }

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
  Widget build(BuildContext context) {
    final list = ref.watch(_wishlistProvider);
    final cart = ref.watch(cartProvider).valueOrNull ?? const [];
    final inCart = {for (final c in cart) '${c['product_id']}'};
    final n = list.valueOrNull?.length ?? 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          // orange header: back, "Wishlist", count, cart with badge
          Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Row(children: [
              _circ('back', () => context.canPop() ? context.pop() : context.go('/account')),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Wishlist', style: AppText.h(22, color: Colors.white, height: 27)),
                  if (list.hasValue)
                    Text(n == 0 ? 'Nothing saved yet' : '$n item${n == 1 ? '' : 's'}', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
              _circ('cart', () => context.push('/cart'), badge: cart.length),
            ]),
          ),
          Expanded(
            child: list.when(
              loading: () => const Loading(),
              error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_wishlistProvider)),
              data: (items) => items.isEmpty
                  ? _Empty(onTap: () => context.push('/products'))
                  : RefreshIndicator(
                      color: AppColors.orange,
                      onRefresh: () => ref.refresh(_wishlistProvider.future),
                      child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(12, 12, 12, 24 + MediaQuery.paddingOf(context).bottom),
                          sliver: SliverLayoutBuilder(builder: (context, c) {
                            final w = (c.crossAxisExtent - 10) / 2;
                            return SliverGrid(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10, mainAxisExtent: w * 1.07 + 152),
                              delegate: SliverChildBuilderDelegate(
                                (_, i) => _WishCard(
                                  it: items[i],
                                  inCart: inCart.contains('${items[i]['product_id']}'),
                                  busy: busy.contains(items[i]['id']),
                                  onMove: () => _moveToCart(items[i]),
                                  onRemove: () => _remove(items[i]),
                                ),
                                childCount: items.length,
                              ),
                            );
                          }),
                        ),
                      ]),
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(40, 130, 40, 24), children: [
        Center(
          child: Container(
            width: 80,
            height: 80,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
            child: const AppIcon('heart', size: 32, color: AppColors.orange, stroke: 1.7),
          ),
        ),
        const SizedBox(height: 18),
        Text('Your wishlist is empty', textAlign: TextAlign.center, style: AppText.h(18)),
        const SizedBox(height: 6),
        Text('Tap the heart on any product to save it here for later.', textAlign: TextAlign.center, style: AppText.b(13, color: AppColors.muted, height: 19)),
        const SizedBox(height: 18),
        Center(child: AppButton('Explore products', height: 44, expand: false, onTap: onTap)),
      ]);
}

/// Card: tall photo (✕ remove, rating badge), brand, 1-line name, price / MRP / (N% OFF), MOVE TO CART strip.
class _WishCard extends StatelessWidget {
  const _WishCard({required this.it, required this.inCart, required this.busy, required this.onMove, required this.onRemove});
  final Map<String, dynamic> it;
  final bool inCart, busy;
  final VoidCallback onMove, onRemove;
  @override
  Widget build(BuildContext context) {
    final info = it['product_info'] is Map ? Map<String, dynamic>.from(it['product_info'] as Map) : <String, dynamic>{};
    final p = cartLinePrice(it);
    final name = str(info['product_name'], '').replaceAll(RegExp(r'\(\s*Refurbished\s*\)', caseSensitive: false), '').trim();
    final brand = str(info['brand_name'], '');
    final rating = toNum(info['average_rating']);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/product?slug=${Uri.encodeComponent('${info['product_slug'] ?? ''}')}&pid=${it['product_id'] ?? ''}&title=${Uri.encodeComponent(name)}'),
        child: LayoutBuilder(builder: (context, c) {
          final imgH = c.maxWidth * 1.07;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: imgH,
              child: ColoredBox(
                color: AppColors.bg2,
                child: Stack(children: [
                  Center(child: NetImg(firstImage(info), width: c.maxWidth * .8, height: c.maxWidth * .8, fit: BoxFit.contain, bg: AppColors.bg2)),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: GestureDetector(
                      onTap: busy ? null : onRemove,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), shape: BoxShape.circle),
                          child: const AppIcon('x', size: 13, color: AppColors.ink3, stroke: 2.4),
                        ),
                      ),
                    ),
                  ),
                  if (rating > 0)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        height: 20,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(4)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(rating.toStringAsFixed(1), style: AppText.b(11, color: AppColors.ink, w: FontWeight.w700)),
                          const SizedBox(width: 3),
                          const AppIcon('star', size: 10, color: AppColors.green, stroke: 0, fill: AppColors.green),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (brand.isNotEmpty) Text(brand, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700)),
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink3)),
                  const SizedBox(height: 5),
                  Wrap(spacing: 5, runSpacing: 1, crossAxisAlignment: WrapCrossAlignment.end, children: [
                    Text(inr(p.sellingPrice, decimals: false), style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
                    if (p.percent > 0) ...[
                      Text(inr(p.costPrice, decimals: false), style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough)),
                      Text('(${p.percent}% OFF)', style: AppText.b(11.5, color: AppColors.orange, w: FontWeight.w700)),
                    ],
                  ]),
                ]),
              ),
            ),
            InkWell(
              onTap: busy ? null : (inCart ? () => context.push('/cart') : onMove),
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
                child: busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                    : Text(inCart ? 'IN CART' : 'MOVE TO CART',
                        style: AppText.b(12.5, color: inCart ? AppColors.muted : AppColors.orange, w: FontWeight.w800).copyWith(letterSpacing: .6)),
              ),
            ),
          ]);
        }),
      ),
    );
  }
}
