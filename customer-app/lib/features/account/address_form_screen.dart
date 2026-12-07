import 'package:flutter/material.dart';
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

// ============================================================== Address / branch form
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
    final states = ref.read(statesProvider).value ?? const [];
    final cities = ref.read(citiesProvider('$stateID')).value ?? const [];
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
    return PageFrame(
      title: title,
      footer: FootBar(child: AppButton(widget.forBooking ? 'Save address' : (_editing ? 'Save changes' : (_branch ? 'Add branch' : 'Add address')), icon: 'check', loading: busy, onTap: _save)),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        // `.loc` — use current location
        Material(
          color: AppColors.orangeSoft,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: locating ? null : _locate,
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                locating
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
                    : const AppIcon('locate', size: 20, color: AppColors.orange, stroke: 2),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Use my current location', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w700)),
                    Text(formatted.isNotEmpty ? formatted : 'Fills the address for you', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(11.5, color: AppColors.ink3)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        if (_branch) ...[
          const FieldLabel('Firm name', top: 14),
          AppField(controller: firm, hint: 'Enter your firm name', error: err['firm'], onChanged: (_) => setState(() => err.remove('firm'))),
        ],
        const FieldLabel('Full address', trailing: 'Apt, building, area', top: 14),
        AppField(controller: address, hint: 'Apt, Building, Area', maxLength: 36, counter: true, error: err['address'], onChanged: (_) => setState(() => err.remove('address'))),
        const FieldLabel('Landmark / street', optional: true, top: 14),
        AppField(controller: street, hint: 'e.g. Near City Mall', maxLength: 36),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('State', top: 14),
              SelectField<Map<String, dynamic>>(
                items: states.value ?? const [],
                labelOf: (s) => '${s['state_name']}',
                valueOf: (s) => s['id'],
                value: stateID,
                hint: states.isLoading ? 'Loading…' : 'Select state',
                error: err['state'],
                onChanged: (s) => setState(() { stateID = s['id']; cityID = 0; err.remove('state'); }),
              ),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const FieldLabel('City', top: 14),
              SelectField<Map<String, dynamic>>(
                items: cities.value ?? const [],
                labelOf: (c) => '${c['city_name']}',
                valueOf: (c) => c['id'],
                value: cityID,
                hint: cities.isLoading ? 'Loading…' : 'Select city',
                error: err['city'],
                onChanged: (c) => setState(() { cityID = c['id']; err.remove('city'); }),
              ),
            ]),
          ),
        ]),
        const FieldLabel('Pincode', top: 14),
        AppField(controller: pincode, hint: 'Pincode', keyboard: TextInputType.number, digitsOnly: true, maxLength: 6, error: err['pincode'], onChanged: (_) => setState(() => err.remove('pincode'))),
        if (showDefault) ...[
          const SizedBox(height: 16),
          ToggleRow(title: 'Set as default address', sub: 'Used first next time', value: isDefault, onChanged: (v) => setState(() => isDefault = v)),
        ],
      ]),
    );
  }
}
