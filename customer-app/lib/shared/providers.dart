import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api.dart';
import '../core/network/api_client.dart';
import '../core/session/session.dart';

/// master/site-settings (RN BottomNav: whatsapp_number etc.).
final siteSettingsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getSiteSetting()).list);

String? siteSetting(List<Map<String, dynamic>> s, String key) {
  for (final i in s) {
    if (i['setting_title_key'] == key) return '${i['data_value'] ?? ''}';
  }
  return null;
}

final statesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async => (await ref.watch(apiProvider).getAllStates()).list);
final citiesProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, stateID) async {
  if (stateID.isEmpty || stateID == '0') return [];
  return (await ref.watch(apiProvider).getAllCities(stateID: stateID)).list;
});

/// Cart badge count (RN kept `cartItems` in Redux).
final cartProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  if (!ref.watch(isLoggedInProvider)) return [];
  try {
    return asList((await ref.watch(apiProvider).getCartItems()).data);
  } catch (_) {
    return [];
  }
});
