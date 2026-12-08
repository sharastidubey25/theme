import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';

/// master/service-centers with brand / category filters, paged.
/// Design: design-html/33-service-centres.html (generator: _generators/gen_service_centres.py).
class ServiceCentersScreen extends ConsumerStatefulWidget {
  const ServiceCentersScreen({super.key});
  @override
  ConsumerState<ServiceCentersScreen> createState() => _ServiceCentersScreenState();
}

/// "Service & Installation ,Repairr" → "Service & Installation, Repair" (max 3, then "+N more").
String _deals(Object? v) {
  final parts = str(v, '').split(',').map((x) => x.trim().replaceAll('Repairr', 'Repair')).where((x) => x.isNotEmpty).toList();
  return parts.take(3).join(', ') + (parts.length > 3 ? ' +${parts.length - 3} more' : '');
}

String _clean(Object? v) => str(v, '').replaceAll(' ', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

class _ServiceCentersScreenState extends ConsumerState<ServiceCentersScreen> {
  String brand = '', category = '';
  Map<String, dynamic> filters = {};
  final items = <Map<String, dynamic>>[];
  int page = 1, total = 0, _req = 0;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 300 && hasNext && !more && !loading) _load(page + 1);
    });
    _load(1);
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> _load(int p) async {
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
      final d = (await ref.read(apiProvider).getServiceCenters(page: p, brand: brand, category: category)).map;
      if (!mounted || req != _req) return;
      final pg = d['paginator'] is Map ? d['paginator'] as Map : const {};
      setState(() {
        if (p == 1) items.clear();
        // the API repeats some centres: same name + address is shown once
        final seen = {for (final s in items) '${_clean(s['service_center_name']).toLowerCase()}|${_clean(s['service_center_address']).toLowerCase()}'};
        for (final s in asList(d['items'])) {
          if (seen.add('${_clean(s['service_center_name']).toLowerCase()}|${_clean(s['service_center_address']).toLowerCase()}')) items.add(s);
        }
        if (d['filters'] is Map && brand.isEmpty && category.isEmpty) filters = Map<String, dynamic>.from(d['filters'] as Map);
        page = p;
        total = int.tryParse('${pg['totalItems'] ?? ''}') ?? items.length;
        hasNext = pg['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted && req == _req) setState(() { loading = more = false; error = e.message; });
    }
  }

  Future<void> _pick(String key, String title) async {
    final opts = ['', ...asList(filters[key]).map((f) => str(f['item'], '')).where((x) => x.isNotEmpty)];
    final cur = key == 'brand' ? brand : category;
    final v = await pickFromSheet<String>(context, title: title, items: opts, labelOf: (x) => x.isEmpty ? 'All' : x, search: opts.length > 8, selected: cur);
    if (v == null || v == cur) return;
    key == 'brand' ? brand = v : category = v;
    _load(1);
  }

  Widget _picker(String label, String value, VoidCallback onTap) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              Text(label, style: AppText.b(13.5, color: AppColors.muted)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(value.isEmpty ? 'All' : value,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13.5, color: value.isEmpty ? AppColors.ink : AppColors.orange, w: FontWeight.w600)),
              ),
              AppIcon('down', size: 14, color: value.isEmpty ? AppColors.ink3 : AppColors.orange, stroke: 2.2),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final filtered = brand.isNotEmpty || category.isNotEmpty;
    final forWhat = [brand, category].where((x) => x.isNotEmpty).join(' · ');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          // orange header
          Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 20),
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
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Service centres', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Authorised brand service centres', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
            ]),
          ),
          // brand / category pickers
          Container(
            height: 52,
            decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
            child: Row(children: [
              _picker('Brand', brand, () => _pick('brand', 'Brand')),
              Container(width: 1, height: 24, color: AppColors.line),
              _picker('Category', category, () => _pick('category', 'Category')),
            ]),
          ),
          Expanded(
            child: loading
                ? const Loading()
                : error != null
                    ? ErrorRetry(message: error!, onRetry: () => _load(1))
                    : RefreshIndicator(
                        color: AppColors.orange,
                        onRefresh: () => _load(1),
                        child: ListView(
                          controller: scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                              child: Row(children: [
                                Expanded(
                                  child: Text('$total centre${total == 1 ? '' : 's'}${filtered ? ' for $forWhat' : ''}',
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.muted)),
                                ),
                                if (filtered)
                                  GestureDetector(
                                    onTap: () {
                                      brand = category = '';
                                      _load(1);
                                    },
                                    child: Text('Clear', style: AppText.b(12.5, color: AppColors.orange, w: FontWeight.w700)),
                                  ),
                              ]),
                            ),
                            if (items.isEmpty)
                              const SizedBox(height: 320, child: EmptyState(icon: 'map', title: 'No service centres found', message: 'Try another brand or category.'))
                            else
                              Container(
                                decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                                child: Column(children: [for (final (i, s) in items.indexed) _CentreRow(s: s, divider: i > 0)]),
                              ),
                            if (more) const Padding(padding: EdgeInsets.all(16), child: Loading()),
                          ],
                        ),
                      ),
          ),
        ]),
      ),
    );
  }
}

/// Name, brand · what it handles, pin + address, Call / Directions / Email.
class _CentreRow extends StatelessWidget {
  const _CentreRow({required this.s, required this.divider});
  final Map<String, dynamic> s;
  final bool divider;

  Widget _act(String icon, String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.only(right: 20, top: 4, bottom: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            AppIcon(icon, size: 15, color: AppColors.orange, stroke: 2),
            const SizedBox(width: 5),
            Text(label, style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final name = _clean(s['service_center_name']);
    final addr = _clean(s['service_center_address']);
    final mobile = _clean(s['service_center_mobile']);
    // some rows hold several emails separated by , or ; — use the first
    final email = _clean(s['service_center_email']).split(RegExp(r'[,;]')).first.trim();
    final meta = [_clean(s['service_center_brand']), _deals(s['service_center_deals_in'])].where((x) => x.isNotEmpty).join(' · ');
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 16),
      padding: const EdgeInsets.fromLTRB(0, 14, 16, 10),
      decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name.isEmpty ? 'Service centre' : name, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700)),
        if (meta.isNotEmpty) ...[const SizedBox(height: 2), Text(meta, style: AppText.b(12, color: AppColors.muted))],
        if (addr.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 2), child: AppIcon('pin', size: 15, color: AppColors.muted, stroke: 2)),
            const SizedBox(width: 6),
            Expanded(child: SelectableText(addr, style: AppText.b(13, color: AppColors.ink3, height: 18))),
          ]),
        ],
        const SizedBox(height: 6),
        Wrap(children: [
          if (mobile.isNotEmpty) _act('phone', 'Call', () => launchUrl(Uri.parse('tel:$mobile'))),
          if (addr.isNotEmpty)
            _act('map', 'Directions',
                () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('$name, $addr')}'), mode: LaunchMode.externalApplication)),
          if (email.isNotEmpty) _act('mail', 'Email', () => launchUrl(Uri.parse('mailto:$email'))),
        ]),
      ]),
    );
  }
}
