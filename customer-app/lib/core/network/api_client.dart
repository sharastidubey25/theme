import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../utils/enums.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.body, this.network = false});
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? body;

  /// True when the server was never reached (offline, timeout, DNS…).
  final bool network;
  @override
  String toString() => message;
}

/// Body returned by every FixPapa endpoint: `{success, statusCode, message, data}`.
class ApiResponse {
  ApiResponse(this.raw);
  final Map<String, dynamic> raw;
  dynamic get data => raw['data'];
  String get message => '${raw['message'] ?? ''}';
  int get statusCode => (raw['statusCode'] is int) ? raw['statusCode'] as int : int.tryParse('${raw['statusCode']}') ?? 200;
  bool get ok => statusCode == 200;

  List<Map<String, dynamic>> get list => asList(data);
  Map<String, dynamic> get map => data is Map ? Map<String, dynamic>.from(data as Map) : <String, dynamic>{};
}

List<Map<String, dynamic>> asList(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];

/// Port of `app/lib/httpRequest.js`:
///  * URL = base + endPoint + "/" + url
///  * every request carries `Authorization` (empty for guests, `Bearer <token>` otherwise)
///  * JSON bodies for POST, multipart for uploads
///  * `success == false` rejects with the server message.
class ApiClient {
  ApiClient()
      : _dio = Dio(BaseOptions(
          baseUrl: AppConfig.apiBaseUrl,
          connectTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 60),
          headers: {'Accept': 'application/json'},
          // the API answers 4xx with a JSON body we want to read
          validateStatus: (s) => s != null && s < 500,
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (o, h) {
      final t = token;
      o.headers['Authorization'] = t != null && t.isNotEmpty ? 'Bearer $t' : '';
      h.next(o);
    }));
  }

  final Dio _dio;
  String? token;

  /// Called when the server says the session is no longer valid.
  void Function()? onUnauthorized;

  Future<ApiResponse> get(String endPoint, String url, [Map<String, Object?> query = const {}]) =>
      _send(() => _dio.get('$endPoint/$url', queryParameters: _stringify(query)));

  Future<ApiResponse> post(String endPoint, String url, [Map<String, Object?> body = const {}]) =>
      _send(() => _dio.post('$endPoint/$url', data: body, options: Options(contentType: Headers.jsonContentType)));

  Future<ApiResponse> multipart(String endPoint, String url, FormData form) =>
      _send(() => _dio.post('$endPoint/$url', data: form));

  Future<ApiResponse> _send(Future<Response> Function() call) async {
    try {
      final res = await call();
      final data = res.data;
      if (data is! Map) {
        throw ApiException(enumGlobalMessages['somethingWentWrong']!, statusCode: res.statusCode);
      }
      final body = Map<String, dynamic>.from(data);
      if (body['success'] == false || body['success'] == 'false') {
        final code = res.statusCode ?? (body['statusCode'] is int ? body['statusCode'] as int : null);
        if (code == 401) onUnauthorized?.call();
        throw ApiException('${body['message'] ?? enumGlobalMessages['somethingWentWrong']}', statusCode: code, body: body);
      }
      return ApiResponse(body);
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Map && body['message'] != null) {
        throw ApiException('${body['message']}', statusCode: e.response?.statusCode);
      }
      if (e.response != null) {
        throw ApiException(enumGlobalMessages['serverError']!, statusCode: e.response?.statusCode);
      }
      throw ApiException(enumGlobalMessages['networkRequestError']!, network: true);
    }
  }

  // The RN client sends every filter key, even empty ones; the API expects that.
  static Map<String, String> _stringify(Map<String, Object?> q) => q.map((k, v) => MapEntry(k, v?.toString() ?? ''));
}

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
