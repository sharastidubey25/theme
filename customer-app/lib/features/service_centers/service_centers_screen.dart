import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';

/// RN ServiceCenter — master/service-centers with brand / category filters, paged.
class ServiceCentersScreen extends ConsumerStatefulWidget {
  const ServiceCentersScreen({super.key});
  @override
  ConsumerState<ServiceCentersScreen> createState() => _ServiceCentersScreenState();
}

class _ServiceCentersScreenState extends ConsumerState<ServiceCentersScreen> {
  String brand = '', category = '';
  Map<String, dynamic> filters = {};
  final items = <Map<String, dynamic>>[];
  int page = 1;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 300 && hasNext && !more) _load(page + 1);
    });
    _load(1);
  }

  Future<void> _load(int p) async {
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
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        if (d['filters'] is Map) filters = Map<String, dynamic>.from(d['filters'] as Map);
        page = p;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brands = [{'item': ''}, ...asList(filters['brand'])];
    final cats = [{'item': ''}, ...asList(filters['category'])];
    return PageFrame(
      title: 'Find a service center',
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
        child: Row(children: [
          Expanded(
            child: SelectField<Map<String, dynamic>>(
              items: brands,
              labelOf: (b) => '${b['item']}'.isEmpty ? 'All brands' : '${b['item']}',
              valueOf: (b) => b['item'],
              value: brand.isEmpty ? '' : brand,
              hint: 'Select brand',
              onChanged: (b) {
                brand = '${b['item']}';
                _load(1);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SelectField<Map<String, dynamic>>(
              items: cats,
              labelOf: (c) => '${c['item']}'.isEmpty ? 'All categories' : '${c['item']}',
              valueOf: (c) => c['item'],
              value: category,
              hint: 'Select category',
              onChanged: (c) {
                category = '${c['item']}';
                _load(1);
              },
            ),
          ),
        ]),
      ),
      body: loading
          ? const Loading()
          : error != null
              ? ErrorRetry(message: error!, onRetry: () => _load(1))
              : items.isEmpty
                  ? const EmptyState(icon: 'map', title: 'No service centers found', message: 'Try another brand or category.')
                  : RefreshIndicator(
                      onRefresh: () => _load(1),
                      child: ListView.separated(
                        controller: scroll,
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final s = items[i];
                          final mobile = '${s['service_center_mobile'] ?? ''}', email = '${s['service_center_email'] ?? ''}';
                          return AppCard(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(str(s['service_center_name'], 'Service center'), style: AppText.h(15)),
                              const SizedBox(height: 6),
                              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const AppIcon('pin', size: 16, color: AppColors.ink3),
                                const SizedBox(width: 8),
                                Expanded(child: Text(str(s['service_center_address'], 'Not available'), style: AppText.b(13, color: AppColors.ink2, height: 18))),
                              ]),
                              const SizedBox(height: 8),
                              Wrap(spacing: 6, runSpacing: 6, children: [
                                for (final b in '${s['service_center_brand'] ?? ''}'.split(',').where((x) => x.trim().isNotEmpty)) Tag(b.trim(), bg: AppColors.bg2, fg: AppColors.ink2),
                              ]),
                              const SizedBox(height: 10),
                              Row(children: [
                                Expanded(child: AppButton('Call', kind: BtnKind.outline, leading: 'phone', height: 40, onTap: mobile.isEmpty ? null : () => launchUrl(Uri.parse('tel:$mobile')))),
                                const SizedBox(width: 10),
                                Expanded(child: AppButton('Email', kind: BtnKind.outline, leading: 'mail', height: 40, onTap: email.isEmpty ? null : () => launchUrl(Uri.parse('mailto:$email')))),
                              ]),
                            ]),
                          );
                        },
                      ),
                    ),
    );
  }
}
