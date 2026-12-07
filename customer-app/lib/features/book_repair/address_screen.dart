import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validation.dart';
import '../../shared/geo.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';

// ============================================================== Step 3 · Where should we come?
class BookAddressScreen extends ConsumerStatefulWidget {
  const BookAddressScreen({super.key});
  @override
  ConsumerState<BookAddressScreen> createState() => _BookAddressScreenState();
}

class _BookAddressScreenState extends ConsumerState<BookAddressScreen> {
  String? selectedKey; // 'a:<id>' saved address, 'b:<id>' branch, 'new' one-off
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final d = ref.read(bookingProvider);
    if (d.hasAddress) {
      selectedKey = toInt(d.addressID) > 0 ? 'a:${d.addressID}' : (toInt(d.branchID) > 0 ? 'b:${d.branchID}' : 'new');
    }
    // RN header refreshed the user on every screen — FillAddress reads user.customer_addresses.
    Future.microtask(() async {
      await ref.read(sessionProvider.notifier).refresh();
      if (!mounted) return;
      final u = ref.read(sessionProvider);
      if (selectedKey == null && u != null) {
        final list = u.isIndividual ? u.addresses : u.branches;
        final def = list.where((a) => '${a['is_default']}' == '1').toList();
        if (def.isNotEmpty) setState(() => selectedKey = '${u.isIndividual ? 'a' : 'b'}:${def.first['id']}');
      }
    });
  }

  /// FillAddress.setFormAddress / setBranchAddress + handleForm validation.
  Future<void> _continue() async {
    final d = ref.read(bookingProvider);
    final u = ref.read(sessionProvider);
    if (selectedKey == null) return setState(() => error = 'Please choose the address');
    if (selectedKey!.startsWith('a:') || selectedKey!.startsWith('b:')) {
      final isBranch = selectedKey!.startsWith('b:');
      final id = selectedKey!.substring(2);
      final rec = (isBranch ? u?.branches : u?.addresses)?.where((a) => '${a['id']}' == id).firstOrNull;
      if (rec == null) return setState(() => error = 'Please choose the address');
      setState(() => busy = true);
      var formatted = '${rec['formatted_address'] ?? ''}', compound = '${rec['compound_address'] ?? ''}';
      Object lat = rec['latitude'] ?? '', long = rec['longitude'] ?? '';
      if (formatted.isEmpty || '$lat'.isEmpty || '$lat' == '0') {
        final g = await geocode(ref.read(apiProvider), '${rec['address'] ?? ''}');
        if (g != null) {
          formatted = g.formattedAddress;
          compound = g.compoundAddress;
          lat = g.lat;
          long = g.long;
        }
      }
      d.setAddress(
        address: '${rec['address'] ?? ''}',
        street: '${rec['street'] ?? ''}' == 'null' ? '' : '${rec['street'] ?? ''}',
        formattedAddress: formatted,
        compoundAddress: compound,
        lat: lat,
        long: long,
        stateID: rec['state_id'] ?? 0,
        cityID: rec['city_id'] ?? 0,
        pincode: '${rec['pincode'] ?? ''}',
        addressID: isBranch ? 0 : rec['id'],
        branchID: isBranch ? rec['id'] : 0,
        stateName: '${rec['state_name'] ?? ''}',
        cityName: '${rec['city_name'] ?? ''}',
      );
      if (!mounted) return;
      setState(() => busy = false);
    }
    final err = Validate.field(d.address, empty: 'Please enter full address') ??
        (toInt(d.stateID) == 0 ? 'Please select a state' : null) ??
        (toInt(d.cityID) == 0 ? 'Please select a city' : null) ??
        Validate.field(d.pincode, empty: 'Please enter pincode');
    if (err != null) {
      setState(() => error = err);
      return toast(context, err, error: true);
    }
    if (mounted) context.push('/book/when');
  }

  Future<void> _addNew() async {
    final added = await context.push<Object?>('/book/address/new');
    if (!mounted || added == null) return;
    setState(() {
      error = null;
      selectedKey = added is int && added > 0 ? 'a:$added' : 'new';
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(sessionProvider);
    final d = ref.watch(bookingProvider);
    final individual = u?.isIndividual ?? true;
    final saved = u == null ? <Map<String, dynamic>>[] : (individual ? u.addresses : u.branches);
    final prefix = individual ? 'a' : 'b';
    return BookScaffold(
      step: 2,
      footer: FootBar(child: AppButton('Continue', icon: 'arrow', loading: busy, onTap: selectedKey == null ? null : _continue)),
      children: [
        const BookTitle('Where should we come?', sub: 'Pick a saved address or add a new one.'),
        if (saved.isNotEmpty) ...[
          _SubHead(individual ? 'SAVED ADDRESSES' : 'SAVED BRANCH ADDRESSES'),
          for (final a in saved.where((a) => '${a['is_deleted'] ?? 0}' != '1')) ...[
            _AddressCard(
              title: individual ? '${a['address'] ?? ''}' : '${a['firm_name'] ?? ''} (${a['address'] ?? ''})',
              sub: [a['city_name'], a['state_name']].where((x) => x != null && '$x'.isNotEmpty).join(', ') + (a['pincode'] != null ? ' · ${a['pincode']}' : ''),
              isDefault: '${a['is_default']}' == '1',
              selected: selectedKey == '$prefix:${a['id']}',
              onTap: () => setState(() { selectedKey = '$prefix:${a['id']}'; error = null; }),
            ),
            const SizedBox(height: 10),
          ],
        ] else
          const SizedBox(height: 12),
        if (d.hasAddress && toInt(d.addressID) == 0 && toInt(d.branchID) == 0) ...[
          if (saved.isEmpty) const _SubHead('THIS BOOKING'),
          _AddressCard(
            title: d.address,
            sub: [d.cityName, d.stateName].where((x) => x.isNotEmpty).join(', ') + (d.pincode.isNotEmpty ? ' · ${d.pincode}' : ''),
            selected: selectedKey == 'new',
            onTap: () => setState(() { selectedKey = 'new'; error = null; }),
            onEdit: _addNew,
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 2),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _addNew,
          child: DashedBox(
            height: 52,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const AppIcon('plus', size: 18, color: AppColors.orange, stroke: 2.2),
              const SizedBox(width: 8),
              Text('Add new address', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w600)),
            ]),
          ),
        ),
        if (u == null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(children: [
              const AppIcon('info', size: 15, color: AppColors.ink3),
              const SizedBox(width: 6),
              Expanded(child: Text('Log in at the last step to use your saved addresses.', style: AppText.b(12.5, color: AppColors.ink3))),
            ]),
          ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: AppText.b(12.5, color: AppColors.red))),
      ],
    );
  }
}

class _SubHead extends StatelessWidget {
  const _SubHead(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(top: 22, bottom: 10), child: Text(text, style: AppText.b(12, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .5)));
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.title, required this.sub, required this.selected, required this.onTap, this.isDefault = false, this.onEdit});
  final String title, sub;
  final bool selected, isDefault;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppColors.orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: selected ? Colors.white : AppColors.bg2, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: AppIcon('pin', size: 18, color: selected ? AppColors.orange : AppColors.ink3, stroke: 1.9),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(sub, style: AppText.b(12.5, color: AppColors.ink3, height: 18)),
                if (isDefault) const Padding(padding: EdgeInsets.only(top: 6), child: Tag('Default', bg: AppColors.greenSoft, fg: AppColors.green)),
                if (onEdit != null) Padding(padding: const EdgeInsets.only(top: 6), child: LinkText('Edit', size: 12.5, onTap: onEdit)),
              ]),
            ),
            const SizedBox(width: 8),
            RadioDot(selected),
          ]),
        ),
      );
}

class DashedBox extends StatelessWidget {
  const DashedBox({super.key, required this.child, this.height = 52});
  final Widget child;
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashPainter(),
        child: SizedBox(height: height, width: double.infinity, child: child),
      );
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.line2
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    for (final m in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < m.length) {
        canvas.drawPath(m.extractPath(dist, dist + 5), p);
        dist += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
