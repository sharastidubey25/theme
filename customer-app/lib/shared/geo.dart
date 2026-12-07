import 'package:geolocator/geolocator.dart';

import '../core/network/api.dart';

/// Result of master/geo-location or master/reverse-geo-location, normalised the way
/// RN FillAddress.updateAddress() used it.
class GeoResult {
  GeoResult(this.raw);
  final Map<String, dynamic> raw;
  String get formattedAddress => '${raw['formattedAddress'] ?? ''}';
  String get compoundAddress => raw['compoundAddress'] is String ? raw['compoundAddress'] as String : '${raw['compoundAddress'] ?? ''}';
  Object get lat => (raw['latLong'] is Map ? raw['latLong']['lat'] : null) ?? 26.9124;
  Object get long => (raw['latLong'] is Map ? raw['latLong']['lng'] : null) ?? 75.7873;
  String get state => '${raw['state'] ?? ''}';
  String get city => '${raw['city'] ?? ''}';
  String get pincode => '${raw['pincode'] ?? ''}';

  /// `formattedAddress.split(',').slice(0, -3).join(',')`
  String get shortAddress {
    final p = formattedAddress.split(',');
    return p.length > 3 ? p.sublist(0, p.length - 3).join(',').trim() : formattedAddress;
  }

  /// RN matched by `address.state.includes(item.state_name)`.
  Object stateIdIn(List<Map<String, dynamic>> states) {
    for (final s in states) {
      final n = '${s['state_name'] ?? ''}'.toLowerCase();
      if (n.isNotEmpty && state.toLowerCase().contains(n)) return s['id'];
    }
    return 0;
  }

  Object cityIdIn(List<Map<String, dynamic>> cities) {
    for (final c in cities) {
      final n = '${c['city_name'] ?? ''}'.toLowerCase();
      if (n.isNotEmpty && city.toLowerCase().contains(n)) return c['id'];
    }
    return 0;
  }
}

class GeoException implements Exception {
  GeoException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Device GPS → reverse-geo-location. Throws [GeoException] with the RN message when permission is missing.
Future<GeoResult> currentAddress(FixpapaApi api, {bool askPermission = true}) async {
  if (!await Geolocator.isLocationServiceEnabled()) throw GeoException('Please turn on location services.');
  var p = await Geolocator.checkPermission();
  if (p == LocationPermission.denied && askPermission) p = await Geolocator.requestPermission();
  if (p == LocationPermission.denied || p == LocationPermission.deniedForever) throw GeoException('Please grant location permission.');
  final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
  final r = await api.getReverseGeoLocation(lat: pos.latitude, long: pos.longitude);
  return GeoResult(r.map);
}

Future<bool> hasLocationPermission() async {
  final p = await Geolocator.checkPermission();
  return p == LocationPermission.always || p == LocationPermission.whileInUse;
}

Future<GeoResult?> geocode(FixpapaApi api, String address) async {
  try {
    final r = await api.getGeoLocation(address: address);
    return GeoResult(r.map);
  } catch (_) {
    return null;
  }
}
