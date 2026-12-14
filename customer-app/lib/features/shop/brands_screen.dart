import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';
import '../book_repair/booking_state.dart';

final _brandsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllBrands(highlighted: '')).list);

/// All brands → products by brand / brand warranty site.
/// Design: design-html/32-brands.html (generator: _generators/gen_brands.py).
class BrandsScreen extends ConsumerStatefulWidget {
  const BrandsScreen({super.key});
  @override
  ConsumerState<BrandsScreen> createState() => _BrandsScreenState();
}

class _BrandsScreenState extends ConsumerState<BrandsScreen> {
  final q = TextEditingController();

  @override
  void dispose() {
    q.dispose();
    super.dispose();
  }

  void _open(String name) => context.push('/products?brand=${Uri.encodeComponent(name)}&title=${Uri.encodeComponent(name)}');

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
        child: Text(t, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
      );

  /// A–Z groups of rows, each group a white block.
  List<Widget> _groups(List<Map<String, dynamic>> list) {
    final out = <Widget>[];
    String? cur;
    var rows = <Widget>[];
    void flush() {
      if (rows.isEmpty) return;
      out.add(Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Column(children: rows),
      ));
      rows = [];
    }

    for (final b in list) {
      final name = str(b['brand_name']).trim();
      final c = name.isEmpty ? '#' : name[0].toUpperCase();
      final k = RegExp(r'[A-Z]').hasMatch(c) ? c : '#';
      if (k != cur) {
        flush();
        out.add(_label(k));
        cur = k;
      }
      rows.add(_BrandRow(b: b, name: name, divider: rows.isNotEmpty, onTap: () => _open(name)));
    }
    flush();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final brands = ref.watch(_brandsProvider);
    final all = [...?brands.valueOrNull]..sort((a, b) => str(a['brand_name']).trim().toLowerCase().compareTo(str(b['brand_name']).trim().toLowerCase()));
    final term = q.text.trim().toLowerCase();
    final shown = term.isEmpty ? all : all.where((b) => str(b['brand_name']).toLowerCase().contains(term)).toList();
    final popular = all.where((b) => '${b['is_highlighted']}' == '1').take(8).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          // orange header: back, title, count, search field
          Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 16),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Column(children: [
              Row(children: [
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
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('All brands', style: AppText.h(22, color: Colors.white, height: 27)),
                    Text(all.isEmpty ? 'Tap a brand to see products' : '${all.length} brands · tap to see products',
                        style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                  ]),
                ),
              ]),
              const SizedBox(height: 14),
              Container(
                height: 44,
                padding: const EdgeInsets.only(left: 16, right: 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  AppIcon('search', size: 18, color: q.text.isEmpty ? AppColors.muted : AppColors.ink3, stroke: 2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: q,
                      textInputAction: TextInputAction.search,
                      cursorColor: AppColors.orange,
                      style: AppText.b(15, color: AppColors.ink),
                      decoration: InputDecoration(
                        hintText: 'Search ${all.isEmpty ? '' : '${all.length ~/ 10 * 10}+ '}brands',
                        hintStyle: AppText.b(14, color: AppColors.muted),
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  if (q.text.isNotEmpty)
                    IconButton(
                      onPressed: () => setState(q.clear),
                      visualDensity: VisualDensity.compact,
                      icon: const AppIcon('x', size: 16, color: AppColors.muted, stroke: 2.4),
                    )
                  else
                    const SizedBox(width: 12),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: brands.when(
              loading: () => const Loading(),
              error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_brandsProvider)),
              data: (_) => ListView(
                padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  if (term.isEmpty && popular.isNotEmpty) ...[
                    _label('POPULAR BRANDS'),
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 14, 8, 2),
                      decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                      child: LayoutBuilder(
                        builder: (context, c) => Wrap(children: [
                          for (final b in popular)
                            SizedBox(
                              width: c.maxWidth / 4,
                              child: GestureDetector(
                                onTap: () => _open(str(b['brand_name']).trim()),
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(children: [
                                    Container(
                                      width: 56,
                                      height: 56,
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.line)),
                                      child: ClipOval(child: NetImg(brandLogo(b), fit: BoxFit.contain, bg: Colors.white)),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(str(b['brand_name']).trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11.5, color: AppColors.ink2)),
                                  ]),
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  ],
                  if (term.isNotEmpty && shown.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Text('${shown.length} brand${shown.length == 1 ? '' : 's'} match “${q.text.trim()}”', style: AppText.b(12.5, color: AppColors.muted)),
                    ),
                  if (shown.isEmpty)
                    SizedBox(
                      height: 320,
                      child: EmptyState(icon: 'search', title: term.isEmpty ? 'No brands yet' : 'No brand matches “${q.text.trim()}”', message: term.isEmpty ? null : 'Check the spelling or try a shorter name.'),
                    )
                  else
                    ..._groups(shown),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Logo tile, name, "Warranty" link (brand's own site) when present, chevron → products.
class _BrandRow extends StatelessWidget {
  const _BrandRow({required this.b, required this.name, required this.divider, required this.onTap});
  final Map<String, dynamic> b;
  final String name;
  final bool divider;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final link = str(b['product_warranty_link'], '').trim();
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(children: [
          const SizedBox(width: 16),
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.line)),
            child: NetImg(brandLogo(b), fit: BoxFit.contain, bg: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 56,
              padding: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
              child: Row(children: [
                Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w500))),
                if (link.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      final u = Uri.tryParse(link.startsWith('http') ? link : 'https://$link');
                      if (u != null) launchUrl(u, mode: LaunchMode.externalApplication);
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      child: Row(children: [
                        const AppIcon('shield', size: 13, color: AppColors.orange, stroke: 2),
                        const SizedBox(width: 3),
                        Text('Warranty', style: AppText.b(12, color: AppColors.orange, w: FontWeight.w600)),
                      ]),
                    ),
                  ),
                const SizedBox(width: 4),
                const AppIcon('right', size: 16, color: AppColors.line2, stroke: 2.2),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
