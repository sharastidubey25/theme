import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api.dart';
import '../../core/utils/format.dart';

/// master/product-category-brands?productCategoryID= (RN SelectBrand).
final categoryBrandsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, id) async {
  final r = await ref.watch(apiProvider).getAllProductCategoryBrands(productCategoryID: id);
  final l = r.list..sort((a, b) => toInt(a['display_order']).compareTo(toInt(b['display_order'])));
  return l;
});
