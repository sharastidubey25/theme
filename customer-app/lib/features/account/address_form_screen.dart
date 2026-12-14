import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validation.dart';
import '../../shared/geo.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../book_repair/booking_state.dart';
import 'addresses_common.dart';

// ============================================================== Address / branch form — design-html/27-address-form.html (generator: _generators/gen_address_form.py)
/// One form for: booking "Add new address" (design 08), Account → Add/Update address,
/// Firm branches → Add/Update, Checkout → Add shipping/billing address or branch.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, required this.kind, this.initial, this.forBooking = false, this.returnToCheckout = false});
  final AddressKind kind;
  final Map<String, dynamic>? initial;
  final bool forBooking, returnToCheckout;
  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  late final i = widget.initial ?? const <String, dynamic>{};
  late final firm = TextEditingController(text: '${i['firm_name'] ?? ''}');
  late final address = TextEditingController(text: '${i['address'] ?? ''}');
  late final street = TextEditingController(text: i['street'] == null ? '' : '${i['street']}');
  late final pincode = TextEditingController(text: i['pincode'] == null ? '' : '${i['pincode']}');
  late Object stateID = i['state_id'] ?? 0;
  late Object cityID = i['city_id'] ?? 0;
  late String formatted = '${i['formatted_address'] ?? ''}', compound = '${i['compound_address'] ?? ''}';
  late Object lat = i['latitude'] ?? '', long = i['longitude'] ?? '';
  late bool isDefault = '${i['is_default'] ?? 0}' == '1';
  final err = <String, String?>{};
  bool busy = false, locating = false;

  bool get _branch => widget.kind == AddressKind.branch;
  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    // RN: on a new address, locate the device automatically.
    if (!_editing) {
      final d = ref.read(bookingProvider);
      if (widget.forBooking && d.hasAddress && toInt(d.addressID) == 0) {
        address.text = d.address;
        street.text = d.street;
        pincode.text = d.pincode;
        stateID = d.stateID;
        cityID = d.cityID;
        formatted = d.formattedAddress;
        compound = d.compoundAddress;
        lat = d.lat;
        long = d.long;
      } else {
        hasLocationPermission().then((ok) => ok && mounted ? _locate(silent: true) : null);
      }
    }
  }

  Future<void> _locate({bool silent = false}) async {
    setState(() => locating = true);
    try {
      final g = await currentAddress(ref.read(apiProvider), askPermission: !silent);
      final states = await ref.read(statesProvider.future);
      final sid = g.stateIdIn(states);
      final cities = toInt(sid) == 0 ? <Map<String, dynamic>>[] : await ref.read(citiesProvider('$sid').future);
      if (!mounted) return;
      setState(() {
        formatted = g.formattedAddress;
        compound = g.compoundAddress;
        lat = g.lat;
        long = g.long;
        address.text = g.shortAddress.length > 36 ? g.shortAddress.substring(0, 36) : g.shortAddress;
        pincode.text = g.pincode;
        stateID = sid;
        cityID = g.cityIdIn(cities);
        err.clear();
      });
    } on GeoException catch (e) {
      if (mounted && !silent) toast(context, e.message, error: true);
    } catch (_) {
      if (mounted && !silent) toast(context, 'Unable to fetch your location', error: true);
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  /// Add/Update Address|FirmBranch.handleForm validation.
  bool _validate() {
    err
      ..clear()
      ..['firm'] = _branch ? Validate.field(firm.text, empty: 'Please enter your firm name') : null
      ..['address'] = Validate.field(address.text, empty: 'Please enter full address')
      ..['state'] = toInt(stateID) == 0 ? 'Please select the state' : null
      ..['city'] = toInt(cityID) == 0 ? 'Please select the city' : null
      ..['pincode'] = Validate.field(pincode.text, empty: 'Please enter pincode');
    err.removeWhere((_, v) => v == null);
    setState(() {});
    return err.isEmpty;
  }

  Future<void> _save() async {
    if (!_validate()) return;
    setState(() => busy = true);
    final api = ref.read(apiProvider);
    final states = ref.read(statesProvider).valueOrNull ?? const [];
    final cities = ref.read(citiesProvider('$stateID')).valueOrNull ?? const [];
    final stateName = '${states.where((s) => '${s['id']}' == '$stateID').firstOrNull?['state_name'] ?? ''}';
    final cityName = '${cities.where((c) => '${c['id']}' == '$cityID').firstOrNull?['city_name'] ?? ''}';
    // RN always had map coordinates; resolve them when the user typed the address by hand.
    if ('$lat'.isEmpty || formatted.isEmpty) {
      final g = await geocode(api, [address.text, street.text, cityName, stateName, pincode.text].where((x) => x.trim().isNotEmpty).join(', '));
      if (g != null) {
        formatted = g.formattedAddress;
        compound = g.compoundAddress;
        lat = g.lat;
        long = g.long;
      }
    }
    final body = <String, Object?>{
      'address': address.text.trim(),
      'street': street.text.trim(),
      'formattedAddress': formatted,
      'compoundAddress': compound,
      'lat': lat,
      'long': long,
      'cityID': cityID,
      'stateID': stateID,
      'countryID': 101,
      'pincode': pincode.text.trim(),
    };
    final user = ref.read(sessionProvider);
    try {
      Object? savedId;
      if (widget.forBooking) {
        // Logged-in individuals save it to their address book (design "Save address"); others use it for this booking only.
        if (user != null && user.isIndividual) {
          final r = await api.addCustomerAddress({...body, 'isDefault': isDefault ? 1 : 0});
          savedId = r.data is Map ? (r.data as Map)['id'] ?? (r.data as Map)['addressID'] : null;
          await ref.read(sessionProvider.notifier).refresh();
          if (savedId == null) {
            final fresh = ref.read(sessionProvider)?.addresses ?? const [];
            savedId = fresh.where((a) => '${a['address']}' == address.text.trim() && '${a['pincode']}' == pincode.text.trim()).lastOrNull?['id'];
          }
        }
        ref.read(bookingProvider).setAddress(
              address: address.text.trim(),
              street: street.text.trim(),
              formattedAddress: formatted,
              compoundAddress: compound,
              lat: lat,
              long: long,
              stateID: stateID,
              cityID: cityID,
              pincode: pincode.text.trim(),
              addressID: savedId ?? 0,
              stateName: stateName,
              cityName: cityName,
            );
        if (mounted) context.pop(toInt(savedId) > 0 ? toInt(savedId) : 0);
        return;
      }
      if (_branch) {
        _editing
            ? await api.updateCustomerBranch({'branchID': i['id'], 'subCustomerID': i['sub_customer_id'] ?? '', 'firmName': firm.text.trim(), ...body})
            : await api.addCustomerBranch({...body, 'firmName': firm.text.trim()});
        if (mounted) toast(context, _editing ? 'Branch successfully updated' : 'Branch successfully added');
      } else {
        _editing
            ? await api.updateCustomerAddress({'addressID': i['id'], ...body, 'isDefault': isDefault ? 1 : 0})
            : await api.addCustomerAddress({...body, 'isDefault': isDefault ? 1 : 0});
        if (mounted) toast(context, _editing ? 'Address successfully updated' : 'Address successfully added');
      }
      ref.read(sessionProvider.notifier).refresh();
      if (mounted) context.pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      toast(context, e.message, error: true);
    }
  }

  /// Borderless input row: small grey label (+ counter) above the value, red error under it.
  Widget _field(String label, TextEditingController c, String key,
          {String hint = '', int? max, bool optional = false, TextInputType? keyboard, List<TextInputFormatter>? formatters, TextCapitalization caps = TextCapitalization.sentences}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 10, 16, 11),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(label, style: AppText.b(11.5, color: AppColors.muted)),
            if (optional) Text(' · optional', style: AppText.b(11.5, color: AppColors.line2)),
            const Spacer(),
            if (max != null) Text('${c.text.length}/$max', style: AppText.b(11, color: AppColors.muted)),
          ]),
          const SizedBox(height: 3),
          TextField(
            controller: c,
            keyboardType: keyboard,
            textCapitalization: caps,
            inputFormatters: [if (max != null) LengthLimitingTextInputFormatter(max), ...?formatters],
            cursorColor: AppColors.orange,
            onChanged: (_) => setState(() => err.remove(key)),
            style: AppText.b(15, color: AppColors.ink),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppText.b(15, color: AppColors.line2),
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
            ),
          ),
          if (err[key] != null) ...[const SizedBox(height: 3), Text(err[key]!, style: AppText.b(11.5, color: AppColors.red))],
        ]),
      );

  /// Picker row: label, chosen value (or hint) and a chevron; opens a searchable sheet.
  Widget _picker(String label, String value, String hint, String key, VoidCallback? onTap) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 16, 11),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: AppText.b(11.5, color: AppColors.muted)),
            const SizedBox(height: 3),
            Row(children: [
              Expanded(child: Text(value.isEmpty ? hint : value, style: AppText.b(15, color: value.isEmpty ? AppColors.line2 : AppColors.ink))),
              const AppIcon('down', size: 16, color: AppColors.muted, stroke: 2.2),
            ]),
            if (err[key] != null) ...[const SizedBox(height: 3), Text(err[key]!, style: AppText.b(11.5, color: AppColors.red))],
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final states = ref.watch(statesProvider);
    final cities = ref.watch(citiesProvider('$stateID'));
    final user = ref.watch(sessionProvider);
    final showDefault = !_branch && (!widget.forBooking || (user != null && user.isIndividual));
    final title = widget.forBooking
        ? 'Add new address'
        : _branch
            ? (_editing ? 'Update branch' : 'Add firm branch')
            : (_editing ? 'Update address' : (widget.returnToCheckout ? 'Add new address' : 'Add address'));
    final sub = widget.forBooking
        ? 'Where should the engineer come?'
        : _branch
            ? 'Firm branches'
            : widget.returnToCheckout
                ? 'For this order'
                : 'Saved for faster bookings';
    final stateList = states.valueOrNull ?? const <Map<String, dynamic>>[];
    final cityList = cities.valueOrNull ?? const <Map<String, dynamic>>[];
    final stateName = '${stateList.where((x) => '${x['id']}' == '$stateID').firstOrNull?['state_name'] ?? ''}';
    final cityName = '${cityList.where((x) => '${x['id']}' == '$cityID').firstOrNull?['city_name'] ?? ''}';
    final rows = <Widget>[
      if (_branch) _field('Firm name', firm, 'firm', hint: 'Enter your firm name', caps: TextCapitalization.words),
      _field('Full address', address, 'address', hint: 'Apt, building, area', max: 36),
      _field('Landmark / street', street, 'street', hint: 'e.g. Near City Mall', max: 36, optional: true),
      _picker('State', stateName, states.isLoading ? 'Loading…' : 'Select state', 'state', stateList.isEmpty ? null : () async {
        final p = await pickFromSheet<Map<String, dynamic>>(context, title: 'Select state', items: stateList, labelOf: (x) => '${x['state_name']}');
        if (p != null && '${p['id']}' != '$stateID') {
          setState(() {
            stateID = p['id'];
            cityID = 0;
            err.remove('state');
          });
        }
      }),
      _picker('City', cityName, toInt(stateID) == 0 ? 'Select a state first' : (cities.isLoading ? 'Loading…' : 'Select city'), 'city', cityList.isEmpty ? null : () async {
        final p = await pickFromSheet<Map<String, dynamic>>(context, title: 'Select city', items: cityList, labelOf: (x) => '${x['city_name']}');
        if (p != null) {
          setState(() {
            cityID = p['id'];
            err.remove('city');
          });
        }
      }),
      _field('Pincode', pincode, 'pincode', hint: '6-digit pincode', keyboard: TextInputType.number, formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]),
    ];
    Widget block(List<Widget> children) => Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
          child: Column(children: [
            for (final (n, r) in children.indexed)
              Container(
                margin: const EdgeInsets.only(left: 16),
                decoration: BoxDecoration(border: n > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                child: r,
              ),
          ]),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Row(children: [
              GestureDetector(
                onTap: () => context.pop(),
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
                  Text(title, style: AppText.h(22, color: Colors.white, height: 27)),
                  Text(sub, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(top: 12, bottom: 24), children: [
              // use current location
              Material(
                color: Colors.white,
                child: InkWell(
                  onTap: locating ? null : _locate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                        child: locating
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                            : const AppIcon('locate', size: 18, color: AppColors.orange, stroke: 2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(locating ? 'Finding your location…' : 'Use my current location', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w700)),
                          Text(formatted.isNotEmpty ? 'Location found · $formatted' : 'Fills the address for you',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12, color: AppColors.muted)),
                        ]),
                      ),
                      const AppIcon('right', size: 16, color: AppColors.line2, stroke: 2.2),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text('ADDRESS', style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
              ),
              block(rows),
              if (showDefault) ...[
                const SizedBox(height: 16),
                block([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Set as default address', style: AppText.b(14, color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text('Picked first next time you book or buy', style: AppText.b(12, color: AppColors.muted)),
                        ]),
                      ),
                      Switch(
                        value: isDefault,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.orange,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: AppColors.line2,
                        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                        onChanged: (v) => setState(() => isDefault = v),
                      ),
                    ]),
                  ),
                ]),
              ],
            ]),
          ),
          FootBar(child: AppButton(widget.forBooking ? 'Save address' : (_editing ? 'Save changes' : (_branch ? 'Add branch' : 'Add address')), icon: 'check', loading: busy, onTap: _save)),
        ]),
      ),
    );
  }
}
