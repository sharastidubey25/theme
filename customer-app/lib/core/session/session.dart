import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../device/device_meta.dart';
import '../network/api.dart';
import '../network/api_client.dart';

/// Logged-in customer (`auth/otp-verification` data merged with `profile/customer-profile-details`).
/// The raw map is kept because the API returns many fields screens read directly.
class User {
  const User(this.raw);
  final Map<String, dynamic> raw;

  dynamic operator [](String k) => raw[k];
  String get token => '${raw['token'] ?? ''}';
  int get id => int.tryParse('${raw['id']}') ?? 0;
  String get fullName => '${raw['full_name'] ?? ''}';
  String get mobile => '${raw['mobile'] ?? ''}';
  String get email => '${raw['email'] ?? ''}';
  String get firmName => '${raw['firm_name'] ?? ''}';
  String get avatar => '${raw['avatar'] ?? ''}';
  String get accountType => '${raw['customer_account_type'] ?? 'individual'}';
  bool get isIndividual => accountType == 'individual';
  bool get isSubCustomer => '${raw['is_sub_customer']}' == '1';
  Object get partnerId => raw['partner_id'] ?? 0;
  String get amcStatus => '${raw['amc_status'] ?? ''}';
  List<Map<String, dynamic>> get addresses => asList(raw['customer_addresses']);
  List<Map<String, dynamic>> get branches => asList(raw['customer_branches']);
}

/// Replaces Redux `appData.user` + `global.user` + AsyncStorage("appData").
class SessionController extends StateNotifier<User?> {
  SessionController(this._client, this._api, this._prefs) : super(null) {
    _client.onUnauthorized = () => clear();
    final saved = _prefs.getString(_key);
    if (saved != null) {
      try {
        _set(User(Map<String, dynamic>.from(jsonDecode(saved) as Map)));
      } catch (_) {
        _prefs.remove(_key);
      }
    }
  }

  static const _key = 'appData.user';
  final ApiClient _client;
  final FixpapaApi _api;
  final SharedPreferences _prefs;

  bool get isLoggedIn => (state?.token ?? '').isNotEmpty;

  Future<void> signIn(Map<String, dynamic> user) async {
    _set(User(user));
    await _prefs.setString(_key, jsonEncode(user));
    refresh();
  }

  /// Port of Header.refreshUserData(): merge the fresh profile over the stored user.
  /// Blocked / deleted accounts are signed out (RN replaced the user with `{}`).
  /// Returns false when the account is blocked or deleted.
  Future<bool> refresh() async {
    final s = state;
    if (s == null || s.token.isEmpty) return true;
    try {
      final res = await _api.getCustomerProfileDetail();
      final fresh = res.map;
      final status = '${fresh['status'] ?? ''}';
      if (status == 'blocked' || status == 'deleted') {
        await clear();
        return false;
      }
      final merged = {...s.raw, ...fresh};
      _set(User(merged));
      await _prefs.setString(_key, jsonEncode(merged));
    } catch (_) {}
    return true;
  }

  Future<void> logout() async {
    final m = await DeviceMeta.load();
    // RN fires the request and signs out locally regardless of the result.
    _api.logout(deviceID: m.deviceID, deviceIP: m.deviceIP, deviceType: m.deviceType, appVersion: m.appVersion).ignore();
    await clear();
  }

  Future<void> clear() async {
    _set(null);
    await _prefs.remove(_key);
  }

  void _set(User? u) {
    _client.token = u?.token;
    state = u;
  }
}

/// Overridden in main() with the loaded instance.
final sharedPrefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError('sharedPrefsProvider not overridden'));

final sessionProvider = StateNotifierProvider<SessionController, User?>(
  (ref) => SessionController(ref.watch(apiClientProvider), ref.watch(apiProvider), ref.watch(sharedPrefsProvider)),
);

final isLoggedInProvider = Provider<bool>((ref) => (ref.watch(sessionProvider)?.token ?? '').isNotEmpty);
