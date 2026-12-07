import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';
import '../book_repair/booking_state.dart';

final _brandsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllBrands(highlighted: '')).list);

/// RN Brands: all brands → Show products / Check warranty.
class BrandsScreen extends ConsumerStatefulWidget {
  const BrandsScreen({super.key});
  @override
  ConsumerState<BrandsScreen> createState() => _BrandsScreenState();
}

class _BrandsScreenState extends ConsumerState<BrandsScreen> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(_brandsProvider);
    return PageFrame(
      title: 'All brands',
      header: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 4), child: SearchBox(hint: 'Search brands', onChanged: (v) => setState(() => q = v))),
      body: brands.when(
        loading: () => const Loading(),
        error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_brandsProvider)),
        data: (list) {
          final shown = list.where((b) => '${b['brand_name']}'.toLowerCase().contains(q.toLowerCase())).toList();
          return LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 40 - 12) / 2;
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 168),
              itemCount: shown.length,
              itemBuilder: (_, i) {
                final b = shown[i];
                final link = '${b['product_warranty_link'] ?? ''}';
                return AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    SizedBox(width: w - 40, height: 48, child: NetImg(brandLogo(b), fit: BoxFit.contain, bg: Colors.white)),
                    const SizedBox(height: 8),
                    Text('${b['brand_name']}'.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700)),
                    const Spacer(),
                    AppButton('Show products', kind: BtnKind.dark, height: 34, onTap: () => context.push('/products?brand=${Uri.encodeComponent('${b['brand_name']}')}&title=${Uri.encodeComponent('${b['brand_name']}')}')),
                    if (link.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      LinkText('Check warranty', size: 12.5, onTap: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication)),
                    ],
                  ]),
                );
              },
            );
          });
        },
      ),
    );
  }
}
