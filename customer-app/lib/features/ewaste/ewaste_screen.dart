import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validation.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

// Sell e-waste (dark green header, minimal) — design-html/06-ewaste.html (generator: _generators/gen_ewaste.py).

final _ewasteItemsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getEWasteItems()).list);

/// "Printers (Laser/ Inkjet /Dot Matrix)" → "Printers", "scanners" → "Scanners".
String ewasteName(Object? category) {
  final n = str(category).replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
  return n.isEmpty ? n : n[0].toUpperCase() + n.substring(1);
}

/// "₹300/pc" or "₹150/kg" (API unit_type: number | weight).
String ewastePrice(Map<String, dynamic> it) => '${inr(it['price'], decimals: false)}/${'${it['unit_type'] ?? it['unitType']}' == 'weight' ? 'kg' : 'pc'}';

/// Rows on the e-waste screen: (title, item ids from master/ewaste-items). New ids land in "More items".
const _groups = [
  ('Computers & laptops', [1, 3, 14, 15, 11, 4, 12]),
  ('Printers & office', [2, 16, 17, 18, 13, 6]),
  ('Parts & accessories', [19, 20, 21, 22, 23, 5, 7, 9, 24]),
];
const _mixedId = 10; // "Multiple Product"

/// RN Ewaste + SellEWasteModal.
class EwasteScreen extends ConsumerStatefulWidget {
  const EwasteScreen({super.key});
  @override
  ConsumerState<EwasteScreen> createState() => _EwasteScreenState();
}

class _EwasteScreenState extends ConsumerState<EwasteScreen> {
  /// Selected items: {id, category, price, quantity, unitType, icon} — same shape RN posted (+ icon for the sheet).
  final items = <Map<String, dynamic>>[];
  String q = '';

  void _toggle(Map<String, dynamic> it) => setState(() {
        final i = items.indexWhere((x) => '${x['id']}' == '${it['id']}');
        i >= 0 ? items.removeAt(i) : items.add({'id': it['id'], 'category': it['category'], 'price': it['price'], 'quantity': 1, 'unitType': it['unit_type'], 'icon': it['icon']});
      });

  num get _estimate => items.fold<num>(0, (s, i) => s + toNum(i['price']) * toNum(i['quantity']));

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(_ewasteItemsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        bottomNavigationBar: items.isEmpty
            ? null
            : PriceFoot(
                k: '${items.length} item${items.length == 1 ? '' : 's'} · Estimated value',
                v: inr(_estimate),
                button: AppButton('Continue', icon: 'arrow', onTap: () => _openSell(context)),
              ),
        body: Column(children: [
          const _Bar(),
          Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 28), children: [
          _Header(onSearch: (v) => setState(() => q = v)),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: SectionHeader('What are you selling?', sub: 'Tap items to add them · prices are estimates'),
          ),
          list.when(
            loading: () => const Padding(padding: EdgeInsets.all(40), child: Loading()),
            error: (e, _) => ErrorRetry(message: '$e', onRetry: () => ref.invalidate(_ewasteItemsProvider)),
            data: (all) {
              bool isOn(Map<String, dynamic> it) => items.any((x) => '${x['id']}' == '${it['id']}');
              Widget tile(Map<String, dynamic> it, double w) => _ItemTile(item: it, width: w, selected: isOn(it), onTap: () => _toggle(it));
              // Searching: one flat grid of matches.
              if (q.isNotEmpty) {
                final shown = all.where((it) => '${it['category']}'.toLowerCase().contains(q.toLowerCase())).toList();
                if (shown.isEmpty) return const EmptyState(icon: 'search', title: 'No item found', message: 'Try another name, or pick "Multiple Product".');
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: LayoutBuilder(builder: (context, c) {
                    final w = ((c.maxWidth - 2 * 10) / 3).floorToDouble();
                    return Wrap(spacing: 10, runSpacing: 18, children: [for (final it in shown) tile(it, w)]);
                  }),
                );
              }
              // Default: one sideways row per group + the "mixed items" card.
              final byId = {for (final it in all) toInt(it['id']): it};
              final known = {for (final g in _groups) ...g.$2, _mixedId};
              final rows = [
                for (final g in _groups) (g.$1, [for (final id in g.$2) ?byId[id]]),
                ('More items', [for (final it in all) if (!known.contains(toInt(it['id']))) it]),
              ].where((r) => r.$2.isNotEmpty);
              final mixed = byId[_mixedId];
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (title, list) in rows) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Row(children: [
                      Expanded(child: Text(title, style: AppText.b(15, color: AppColors.ink, w: FontWeight.w700))),
                      Text('${list.length} items', style: AppText.b(12, color: AppColors.muted)),
                    ]),
                  ),
                  SizedBox(
                    height: 142,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(top: 4), child: tile(list[i], 104)),
                    ),
                  ),
                ],
                if (mixed != null) _MixedCard(item: mixed, selected: isOn(mixed), onTap: () => _toggle(mixed)),
              ]);
            },
          ),
          const _Partner(),
          Container(height: 8, color: AppColors.bg2, margin: const EdgeInsets.only(top: 24)),
          const _Why(),
        ])),
        ]),
      ),
    );
  }

  Future<void> _openSell(BuildContext context) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (_) => _SellSheet(items: items),
    );
    if (!mounted) return;
    setState(() {}); // quantities may have changed in the sheet
    if (done == true) {
      setState(items.clear);
      showAlert(this.context, title: 'Pickup requested', message: 'Our team will call you to confirm the pickup time and final price.', success: true);
    }
  }
}

/// Fixed green bar: back + title; the rest of the header scrolls under it.
class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) => TopBar(
        colors: const [AppColors.ewDark, AppColors.ewDark2],
        child: Row(children: [
                GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/'),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                  ),
                ),
                const SizedBox(width: 12),
                Text('Sell e-waste', style: AppText.h(17, color: Colors.white)),
              ]),
      );
}

/// Minimal dark-green header under the fixed bar: one headline, one line, search; a faint recycle mark is the only decoration.
class _Header extends StatelessWidget {
  const _Header({required this.onSearch});
  final ValueChanged<String> onSearch;
  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.hardEdge,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.ewDark, AppColors.ewDark2])),
        child: Stack(children: [
          const Positioned(right: -36, top: -40, child: Opacity(opacity: .12, child: AppIcon('recycle', size: 190, color: Colors.white, stroke: 1.4))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Turn old electronics\ninto cash', style: AppText.h(24, color: Colors.white, height: 30)),
              const SizedBox(height: 6),
              Text('Free pickup · Data wiped · Recycled responsibly', style: AppText.b(13, color: const Color(0xFFE7FBEF), w: FontWeight.w600)),
              const SizedBox(height: 18),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Row(children: [
                  const AppIcon('search', size: 20, color: AppColors.ink3, stroke: 2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      onChanged: onSearch,
                      cursorColor: AppColors.ewGreen,
                      style: AppText.b(14.5, color: AppColors.ink),
                      decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: 'Search item, e.g. laptop', hintStyle: AppText.b(14.5, color: AppColors.ink3)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      );
}

/// Minimal tile: white frame + live photo, name, green price; selected = green frame + tick.
class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.width, required this.selected, required this.onTap});
  final Map<String, dynamic> item;
  final double width;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(clipBehavior: Clip.none, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: width,
                height: width * .82,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.greenSofter : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: selected ? AppColors.ewGreen : AppColors.line, width: selected ? 1.6 : 1),
                ),
                child: NetImg(CdnPath.url(CdnPath.ewasteLogo, item['icon']), width: double.infinity, height: double.infinity, fit: BoxFit.contain, bg: Colors.transparent),
              ),
              if (selected)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(color: AppColors.ewGreen, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                    alignment: Alignment.center,
                    child: const AppIcon('check', size: 12, color: Colors.white, stroke: 3),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            Text(ewasteName(item['category']), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w600)),
            Text(ewastePrice(item), style: AppText.b(12, color: AppColors.ewGreen, w: FontWeight.w600)),
          ]),
        ),
      );
}

/// "Have a mix of items?" — the Multiple Product item as one wide card.
class _MixedCard extends StatelessWidget {
  const _MixedCard({required this.item, required this.selected, required this.onTap});
  final Map<String, dynamic> item;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? AppColors.greenSofter : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.ewGreen : AppColors.line, width: selected ? 1.6 : 1),
          ),
          child: Row(children: [
            NetImg(CdnPath.url(CdnPath.ewasteLogo, item['icon']), width: 56, height: 56, radius: 12, fit: BoxFit.contain, bg: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Have a mix of items?', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Sell them together by weight · ${ewastePrice(item)}', style: AppText.b(12, color: AppColors.ink3)),
              ]),
            ),
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? AppColors.ewGreen : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: selected ? AppColors.ewGreen : AppColors.line2, width: 1.5),
              ),
              alignment: Alignment.center,
              child: selected ? const AppIcon('check', size: 13, color: Colors.white, stroke: 3) : const AppIcon('plus', size: 13, color: AppColors.ink3, stroke: 2.4),
            ),
          ]),
        ),
      );
}

/// Authorised recycling partner (from the old app's intro text), as one compact card.
class _Partner extends StatelessWidget {
  const _Partner();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 26, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.greenSofter, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.greenSoft)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const AppIcon('recycle', size: 21, color: AppColors.green, stroke: 2),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('AUTHORISED RECYCLING PARTNER', style: AppText.b(10.5, color: AppColors.green, w: FontWeight.w800).copyWith(letterSpacing: .6)),
              const SizedBox(height: 3),
              Text('M/s MARS RECYCLER PVT LTD', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('Unit ID 113980 · Application No 310181', style: AppText.b(12, color: AppColors.ink3)),
              const SizedBox(height: 6),
              Text('Every item you sell is recycled responsibly for a greener, circular economy.', style: AppText.b(12, color: AppColors.ink2, height: 17)),
            ]),
          ),
        ]),
      );
}

class _Why extends StatelessWidget {
  const _Why();
  static const _items = [
    ('wallet', 'Get paid', 'Instant estimate,\nquick payment'),
    ('truck', 'Free pickup', 'From your home\nor office'),
    ('shield', 'Data wiped', 'Files erased before\nrecycling'),
    ('recycle', 'Eco-friendly', 'Certified, responsible\ndisposal'),
  ];
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionHeader('Why sell with FixPapa'),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final (icon, t, sub) in _items)
                Container(
                  width: w,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.ewMint, borderRadius: BorderRadius.circular(18)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: AppIcon(icon, size: 20, color: AppColors.ewGreen, stroke: 2),
                    ),
                    const SizedBox(height: 12),
                    Text(t, style: AppText.b(14.5, color: AppColors.ink, w: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(sub, style: AppText.b(12, color: AppColors.ink3, height: 16)),
                  ]),
                ),
            ]);
          }),
        ]),
      );
}

class _SellSheet extends ConsumerStatefulWidget {
  const _SellSheet({required this.items});
  final List<Map<String, dynamic>> items;
  @override
  ConsumerState<_SellSheet> createState() => _SellSheetState();
}

class _SellSheetState extends ConsumerState<_SellSheet> {
  late final u = ref.read(sessionProvider);
  late final name = TextEditingController(text: u?.fullName ?? '');
  late final email = TextEditingController(text: u?.email ?? '');
  late final mobile = TextEditingController(text: u?.mobile ?? '');
  late final firm = TextEditingController(text: u?.firmName ?? '');
  final address = TextEditingController();
  final pincode = TextEditingController();
  late final qty = {for (final i in widget.items) '${i['id']}': TextEditingController(text: '${i['quantity']}')};
  Object stateID = 0, cityID = 0;
  final err = <String, String?>{};
  bool busy = false;

  num get _estimate => widget.items.fold<num>(0, (s, i) => s + toNum(i['price']) * toNum(qty['${i['id']}']!.text));

  /// SellEWasteModal.handleForm → master/submit-ewaste-query.
  Future<void> _submit() async {
    err
      ..clear()
      ..['mobile'] = Validate.mobile(mobile.text, empty: 'Please enter your mobile number')
      ..['name'] = Validate.field(name.text, empty: 'Please enter your name')
      ..['email'] = Validate.email(email.text, empty: 'Please enter your email')
      ..['address'] = Validate.field(address.text, empty: 'Please enter full address')
      ..['state'] = toInt(stateID) == 0 ? 'Please select the state' : null
      ..['city'] = toInt(cityID) == 0 ? 'Please select the city' : null
      ..['pincode'] = Validate.field(pincode.text, empty: 'Please enter pincode')
      ..['items'] = widget.items.isEmpty ? 'Please select at least 1 item' : null;
    err.removeWhere((_, v) => v == null);
    setState(() {});
    if (err.isNotEmpty) return toast(context, 'Please check all the field properly', error: true);
    for (final i in widget.items) {
      i['quantity'] = qty['${i['id']}']!.text;
    }
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).submitEWasteQuery(
            name: name.text.trim(),
            email: email.text.trim(),
            mobile: mobile.text.trim(),
            firmName: firm.text.trim(),
            address: address.text.trim(),
            stateID: stateID,
            cityID: cityID,
            pincode: pincode.text.trim(),
            items: [for (final i in widget.items) Map<String, dynamic>.of(i)..remove('icon')],
            estimatedCost: _estimate,
          );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, 'Error while submitting', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final states = ref.watch(statesProvider);
    final cities = ref.watch(citiesProvider('$stateID'));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), children: [
              Text('Pickup details', style: AppText.h(20)),
              const SizedBox(height: 4),
              Text('Set how much you have, then where we should pick it up.', style: AppText.b(13, color: AppColors.ink3)),
              const SizedBox(height: 14),
              for (final i in widget.items)
                _QtyRow(
                  item: i,
                  controller: qty['${i['id']}']!,
                  onChanged: () => setState(() => i['quantity'] = qty['${i['id']}']!.text),
                ),
              const FieldLabel('Full name'),
              AppField(controller: name, icon: 'user', hint: 'Enter your name', error: err['name']),
              const FieldLabel('Mobile number'),
              PhoneField(controller: mobile, error: err['mobile']),
              const FieldLabel('Email'),
              AppField(controller: email, icon: 'mail', hint: 'Enter your email address', keyboard: TextInputType.emailAddress, error: err['email']),
              const FieldLabel('Firm name', optional: true),
              AppField(controller: firm, icon: 'office', hint: 'Firm / organisation'),
              const FieldLabel('Pickup address'),
              AppField(controller: address, icon: 'pin', hint: 'Apt, Building, Area', maxLength: 36, error: err['address']),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const FieldLabel('State', top: 14),
                    SelectField<Map<String, dynamic>>(items: states.valueOrNull ?? const [], labelOf: (s) => '${s['state_name']}', valueOf: (s) => s['id'], value: stateID, hint: 'Select state', error: err['state'], onChanged: (s) => setState(() { stateID = s['id']; cityID = 0; })),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const FieldLabel('City', top: 14),
                    SelectField<Map<String, dynamic>>(items: cities.valueOrNull ?? const [], labelOf: (c) => '${c['city_name']}', valueOf: (c) => c['id'], value: cityID, hint: 'Select city', error: err['city'], onChanged: (c) => setState(() => cityID = c['id'])),
                  ]),
                ),
              ]),
              const FieldLabel('Pincode', top: 14),
              AppField(controller: pincode, hint: 'Pincode', keyboard: TextInputType.number, digitsOnly: true, maxLength: 6, error: err['pincode']),
            ]),
          ),
          PriceFoot(k: 'Estimated value', v: inr(_estimate), button: AppButton('Submit', loading: busy, onTap: _submit)),
        ]),
      ),
    );
  }
}

/// One selected item in the sheet: photo, name, price/unit, − qty + stepper (kg for weight items).
class _QtyRow extends StatelessWidget {
  const _QtyRow({required this.item, required this.controller, required this.onChanged});
  final Map<String, dynamic> item;
  final TextEditingController controller;
  final VoidCallback onChanged;

  void _step(int d) {
    final n = (toInt(controller.text) + d).clamp(1, 999);
    controller.text = '$n';
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final kg = '${item['unitType']}' == 'weight';
    Widget btn(String icon, int d) => GestureDetector(
          onTap: () => _step(d),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: AppColors.line2)),
            alignment: Alignment.center,
            child: AppIcon(icon, size: 15, color: AppColors.ink, stroke: 2.4),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        NetImg(CdnPath.url(CdnPath.ewasteLogo, item['icon']), width: 46, height: 46, radius: 12, fit: BoxFit.contain, bg: Colors.white),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ewasteName(item['category']), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
            Text(ewastePrice(item), style: AppText.b(12, color: AppColors.ewGreen, w: FontWeight.w600)),
          ]),
        ),
        btn('minus', -1),
        SizedBox(
          width: 52,
          child: Text('${toInt(controller.text)}${kg ? ' kg' : ''}', textAlign: TextAlign.center, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
        ),
        btn('plus', 1),
      ]),
    );
  }
}
