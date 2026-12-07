
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'orders_common.dart';

// ============================================================== Wishlist
final _wishlistProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => asList((await ref.watch(apiProvider).getWishlistItems()).data));

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  Future<void> _addToCart(BuildContext context, WidgetRef ref, Map<String, dynamic> it) async {
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(masterProductID: it['master_product_id'] ?? 0, productID: it['product_id'] ?? 0, partnerID: it['partner_id'] ?? 0, quantity: 1);
      if (context.mounted) toast(context, 'Product added to cart');
      ref.invalidate(cartProvider);
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, Map<String, dynamic> it) async {
    try {
      await ref.read(apiProvider).addOrUpdateWishlistItem(wishlistID: it['id'] ?? 0, masterProductID: it['master_product_id'] ?? 0, productID: it['product_id'] ?? 0, partnerID: it['partner_id'] ?? 0);
      if (context.mounted) toast(context, 'Product removed from wishlist');
      ref.invalidate(_wishlistProvider);
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_wishlistProvider);
    return PageFrame(
      title: 'Wishlist',
      body: list.when(
        loading: () => const Loading(),
        error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_wishlistProvider)),
        data: (items) => items.isEmpty
            ? EmptyState(icon: 'heart', title: 'Your wishlist is empty', message: 'Tap the heart on a product to save it here.', action: 'Explore products', onAction: () => context.go('/shop'))
            : RefreshIndicator(
                onRefresh: () => ref.refresh(_wishlistProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final it = items[i];
                    final info = it['product_info'] is Map ? Map<String, dynamic>.from(it['product_info'] as Map) : <String, dynamic>{};
                    final p = cartLinePrice(it);
                    return AppCard(
                      onTap: () => context.push('/product?slug=${Uri.encodeComponent('${info['product_slug'] ?? ''}')}&pid=${it['product_id'] ?? ''}&title=${Uri.encodeComponent('${info['product_name'] ?? ''}')}'),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        NetImg(firstImage(info), width: 80, height: 80, radius: 14, fit: BoxFit.contain),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(str(info['product_name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Wrap(spacing: 6, children: [
                              Text(inr(p.sellingPrice), style: AppText.h(15)),
                              if (p.percent > 0) Text(inr(p.costPrice), style: AppText.b(11.5, color: AppColors.muted, deco: TextDecoration.lineThrough)),
                            ]),
                            const SizedBox(height: 8),
                            AppButton('Add to cart', height: 36, leading: 'cart', onTap: () => _addToCart(context, ref, it)),
                          ]),
                        ),
                        RoundIconButton('trash', size: 34, iconSize: 16, color: AppColors.red, onTap: () => _remove(context, ref, it)),
                      ]),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
