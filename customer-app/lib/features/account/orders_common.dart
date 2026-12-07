import 'dart:convert';


import '../../core/config/app_config.dart';

Map<String, dynamic> jsonMap(Object? v) {
  if (v is Map) return Map<String, dynamic>.from(v);
  try {
    final d = jsonDecode('${v ?? ''}');
    return d is Map ? Map<String, dynamic>.from(d) : {};
  } catch (_) {
    return {};
  }
}

String firstImage(Map info) {
  final g = info['product_gallery'];
  return CdnPath.url(CdnPath.productGallery, g is List && g.isNotEmpty ? g.first : null);
}
