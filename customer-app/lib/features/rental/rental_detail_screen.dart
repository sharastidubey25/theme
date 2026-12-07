import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import 'rental_list_screen.dart' show rentalTitle;

// Rental product detail — design-html/13-rent-detail.html (generator: _generators/gen_rent_detail.py).
// product/rental/detail?productUniqueID=… ; cart add/remove with rentalProductID (RN RentalList).

const _heads = {'specification', 'specifications', 'details', 'feature', 'features', 'description', 'value', 'spec'};

String _text(String s) => s
    .replaceAll(RegExp(r'<[^>]+>'), ' ')
    .replaceAll(RegExp(r'&nbsp;|​| '), ' ')
    .replaceAll(RegExp('[‎‏﻿]'), '')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Rental description HTML → intro paragraphs + spec rows: 2-cell table rows (header rows skipped), then
/// "Key: Value" lines; other text is intro. Same rules as parse_desc() in _generators/gen_rent_detail.py.
({List<String> intro, List<(String, String)> rows}) parseRentalDescription(Object? html) {
  final d = str(html, '');
  final rows = <(String, String)>[];
  final intro = <String>[];
  for (final tr in RegExp(r'<tr[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true).allMatches(d)) {
    final cells = RegExp(r'<t[dh][^>]*>(.*?)</t[dh]>', caseSensitive: false, dotAll: true).allMatches(tr.group(1)!).map((m) => _text(m.group(1)!)).where((c) => c.isNotEmpty).toList();
    if (cells.length == 2 && !(_heads.contains(cells[0].toLowerCase()) && _heads.contains(cells[1].toLowerCase()))) {
      rows.add((cells[0].replaceAll(RegExp(r':+$'), ''), cells[1]));
    }
  }
  final rest = d.replaceAll(RegExp(r'<table.*?</table>', caseSensitive: false, dotAll: true), ' ');
  final kv = RegExp(r'^([A-Za-z][A-Za-z0-9 /&()\-]{1,28}):\s*(.+)$');
  for (final raw in rest.split(RegExp(r'<(?:/p|br\s*/?|/li|/div|/h\d)>', caseSensitive: false))) {
    final b = _text(raw);
    if (b.isEmpty) continue;
    final m = kv.firstMatch(b);
    if (m != null && m.group(2)!.length < 120) {
      rows.add((m.group(1)!.trim(), m.group(2)!.trim()));
    } else if (b.length > 2) {
      intro.add(b);
    }
  }
  return (intro: intro, rows: rows);
}

String _clean(Object? v) => str(v, '').replaceAll(RegExp('[​‎‏﻿]'), '').trim();

final _rentalDetailProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) async => (await ref.watch(apiProvider).getRentalProductDetail(productUniqueID: id)).map);

class RentalDetailScreen extends ConsumerStatefulWidget {
  const RentalDetailScreen({super.key, required this.productUniqueID});
  final String productUniqueID;
  @override
  ConsumerState<RentalDetailScreen> createState() => _RentalDetailScreenState();
}

class _RentalDetailScreenState extends ConsumerState<RentalDetailScreen> {
  bool busy = false, allSpecs = false;
  int photo = 0;

  Future<void> _cart(Map<String, dynamic> p, Object? cartId) async {
    if (!await ensureLoggedIn(context, ref)) return;
    final remove = cartId != null;
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(cartID: cartId ?? 0, rentalProductID: p['id'], quantity: remove ? 0 : 1);
      if (mounted) toast(context, remove ? 'Product removed from cart' : 'Product added to cart');
      p['cart_item'] = const [];
      ref.invalidate(cartProvider);
      await ref.read(cartProvider.future);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(_rentalDetailProvider(widget.productUniqueID));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: v.when(
          loading: () => const SafeArea(
            child: Column(
              children: [
                _TopBar(cartCount: 0, floating: false),
                Expanded(child: Loading()),
              ],
            ),
          ),
          error: (e, _) => SafeArea(
            child: Column(
              children: [
                const _TopBar(cartCount: 0, floating: false),
                Expanded(
                  child: ErrorRetry(message: e is ApiException ? e.message : 'Unable to load this product.', onRetry: () => ref.invalidate(_rentalDetailProvider(widget.productUniqueID))),
                ),
              ],
            ),
          ),
          data: _body,
        ),
      ),
    );
  }

  Widget _body(Map<String, dynamic> p) {
    final cartAsync = ref.watch(cartProvider);
    final cart = cartAsync.hasValue ? cartAsync.value : null;
    final Object? cartId = cart != null ? (cart.where((c) => '${c['rental_product_id']}' == '${p['id']}').firstOrNull?['id']) : (asList(p['cart_item']).firstOrNull?['id']);
    final desc = parseRentalDescription(p['description']);
    final byKey = {for (final (k, val) in desc.rows) k.toLowerCase(): val};
    final model = byKey['model'] ?? byKey['series'] ?? '';
    final gallery = p['product_gallery'] is List ? (p['product_gallery'] as List).map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).toList() : <String>[];
    final photos = gallery.isEmpty ? [CdnPath.url(CdnPath.productGallery, null)] : [for (final g in gallery) CdnPath.url(CdnPath.productGallery, g)];
    final tiles = <(String, String, String)>[
      ('chip', 'Processor', _clean(p['processor'])),
      ('bolt', 'RAM', _clean(p['ram'])),
      ('box', 'Storage', _clean(p['storage'])),
      ('printer', 'Printer type', _clean(p['printer_type'])),
      ('doc', 'Technology', _clean(p['printer_technology'])),
      ('monitor', 'Projector type', _clean(p['projector_type'])),
      ('send', 'Ports', _clean(p['port'])),
      ('tag', 'Model', model),
    ].where((t) => t.$3.isNotEmpty).take(4).toList();
    final price = toNum(p['selling_price']) - toNum(p['discount']);
    final rows = allSpecs ? desc.rows : desc.rows.take(6).toList();
    final top = MediaQuery.paddingOf(context).top;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // gallery
              SizedBox(
                height: 320 + top,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: AppColors.bg2,
                        child: PageView.builder(
                          itemCount: photos.length,
                          onPageChanged: (i) => setState(() => photo = i),
                          itemBuilder: (_, i) => Padding(
                            padding: EdgeInsets.fromLTRB(50, top + 60, 50, 40),
                            child: NetImg(photos[i], fit: BoxFit.contain, bg: AppColors.bg2),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: top,
                      child: _TopBar(cartCount: (cart ?? const []).length, floating: true),
                    ),
                    const Positioned(left: 16, bottom: 36, child: Tag('FOR RENT', bg: AppColors.navy)),
                    if (photos.length > 1)
                      Positioned(
                        right: 16,
                        bottom: 38,
                        child: Row(
                          children: [
                            for (var i = 0; i < photos.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.only(left: 4),
                                width: i == photo ? 16 : 6,
                                height: 6,
                                decoration: BoxDecoration(color: i == photo ? AppColors.orange : AppColors.line2, borderRadius: BorderRadius.circular(3)),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // sheet
              Transform.translate(
                offset: const Offset(0, -20),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_clean(p['brand'])} · ${_clean(p['category'])}',
                        style: AppText.b(12, color: AppColors.muted, w: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(rentalTitle(p), style: AppText.h(21, height: 27)),
                      if (desc.intro.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          desc.intro.first,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.b(13, color: AppColors.ink3, height: 19),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(inr(price), style: AppText.h(24)),
                          const SizedBox(width: 4),
                          Text('/month', style: AppText.b(13, color: AppColors.ink3)),
                        ],
                      ),
                      if (tiles.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        LayoutBuilder(
                          builder: (context, c) {
                            final w = (c.maxWidth - 10) / 2;
                            return Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final (icon, label, value) in tiles)
                                  Container(
                                    width: w,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                                          child: AppIcon(icon, size: 18, color: AppColors.orange, stroke: 2),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          label,
                                          style: AppText.b(11, color: AppColors.muted, w: FontWeight.w500),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          value,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppText.b(13, color: AppColors.ink, w: FontWeight.w700, height: 17),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          children: [
                            for (final (i, (icon, t, s)) in const [
                              ('calendar', 'Monthly plan', 'Pay month by month'),
                              ('truck', 'Delivered & set up', 'At home or office'),
                              ('office', 'Home & office use', 'For personal or business work'),
                            ].indexed)
                              Container(
                                padding: const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  border: i > 0 ? const Border(top: BorderSide(color: Color(0xFFFCD9BD))) : null,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                      child: AppIcon(icon, size: 18, color: AppColors.orange, stroke: 2),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t,
                                            style: AppText.b(13, color: AppColors.ink, w: FontWeight.w700),
                                          ),
                                          Text(s, style: AppText.b(11.5, color: AppColors.ink3)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (desc.rows.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(child: Text('Full specifications', style: AppText.h(17, height: 22))),
                            Text('${desc.rows.length} details', style: AppText.b(12, color: AppColors.ink3)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Column(
                            children: [
                              for (final (i, (k, val)) in rows.indexed)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                  decoration: BoxDecoration(
                                    border: i > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 120,
                                        child: Text(k, style: AppText.b(12.5, color: AppColors.ink3)),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          val,
                                          style: AppText.b(12.5, color: AppColors.ink, w: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (desc.rows.length > 6)
                                InkWell(
                                  onTap: () => setState(() => allSpecs = !allSpecs),
                                  child: Container(
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      border: Border(top: BorderSide(color: AppColors.line)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          allSpecs ? 'Show less' : 'Show all ${desc.rows.length}',
                                          style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700),
                                        ),
                                        const SizedBox(width: 4),
                                        Transform.rotate(
                                          angle: allSpecs ? 3.1416 : 0,
                                          child: const AppIcon('down', size: 15, color: AppColors.orange, stroke: 2.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (desc.intro.length > 1) ...[
                        const SizedBox(height: 22),
                        Text('About this product', style: AppText.h(17, height: 22)),
                        const SizedBox(height: 8),
                        for (final para in desc.intro.skip(1))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(para, style: AppText.b(13, color: AppColors.ink2, height: 20)),
                          ),
                      ],
                      GestureDetector(
                        onTap: () => context.push('/support'),
                        child: Container(
                          margin: const EdgeInsets.only(top: 20),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
                                child: const AppIcon('headset', size: 22, color: AppColors.orange),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Need more units or another model?', style: AppText.h(14, color: Colors.white)),
                                    const SizedBox(height: 3),
                                    Text("Tell us what you need — we'll arrange it", style: AppText.b(12, color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
                                child: const AppIcon('arrow', size: 16, color: Colors.white, stroke: 2.2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // sticky price + cart bar
        Container(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
            boxShadow: [BoxShadow(color: Color(0x0F0B1220), blurRadius: 18, offset: Offset(0, -6))],
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(inr(price), style: AppText.h(19, height: 24)),
                  Text('per month', style: AppText.b(11.5, color: AppColors.ink3)),
                ],
              ),
              const SizedBox(width: 14),
              if (cartId != null) ...[
                SizedBox(
                  width: 50,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: busy ? null : () => _cart(p, cartId),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: AppColors.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                        : const AppIcon('trash', size: 19, color: AppColors.ink3, stroke: 2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton('Go to cart', icon: 'arrow', height: 50, onTap: () => context.push('/cart')),
                ),
              ] else
                Expanded(
                  child: AppButton('Add to cart', leading: 'cart', height: 50, loading: busy, onTap: () => _cart(p, null)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Back + cart circles over the gallery (or above the loader).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.cartCount, required this.floating});
  final int cartCount;
  final bool floating;

  Widget _circ(String icon, VoidCallback onTap, {int badge = 0}) => GestureDetector(
    onTap: onTap,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: floating ? null : Border.all(color: AppColors.line),
            boxShadow: floating ? const [BoxShadow(color: Color(0x140B1220), blurRadius: 10, offset: Offset(0, 3))] : null,
          ),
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
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                badge > 9 ? '9+' : '$badge',
                style: AppText.b(10, color: Colors.white, w: FontWeight.w700),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
    child: Row(
      children: [
        _circ('back', () => context.canPop() ? context.pop() : context.go('/rental')),
        const Spacer(),
        _circ('cart', () => context.push('/cart'), badge: cartCount),
      ],
    ),
  );
}
