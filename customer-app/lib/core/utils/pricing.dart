import 'format.dart';

/// The product price maths repeated in RN ProductCard / Cart / Checkout / Wishlist.
class OfferPrice {
  const OfferPrice({required this.costPrice, required this.discount});
  final num costPrice;
  final num discount;
  num get sellingPrice => costPrice - discount;
  int get percent => costPrice == 0 ? 0 : ((discount / costPrice) * 100).round();

  /// `if (cost_price > selling_price) discount = (cost - selling) + offer.discount; costPrice = cost
  ///  else discount = offer.discount (or item.discount); costPrice = selling`.
  factory OfferPrice.of({required Object? productCost, required Object? offerSelling, required Object? offerDiscount, Object? fallbackDiscount}) {
    final cost = toNum(productCost), selling = toNum(offerSelling), disc = toNum(offerDiscount);
    if (cost > selling) return OfferPrice(costPrice: cost, discount: (cost - selling) + disc);
    return OfferPrice(costPrice: selling, discount: fallbackDiscount != null ? toNum(fallbackDiscount) : disc);
  }

  /// Listing card (ProductCard): uses the item's own selling_price/discount.
  factory OfferPrice.listing(Map<String, dynamic> item) =>
      OfferPrice.of(productCost: item['cost_price'], offerSelling: item['selling_price'], offerDiscount: item['discount'], fallbackDiscount: item['discount']);
}

/// Cart / checkout / wishlist rows: pick the selected partner offer.
Map<String, dynamic> selectedOffer(Map<String, dynamic> item) {
  final offers = item['product_offers'];
  if (toInt(item['rental_product_id']) > 0) return offers is Map ? Map<String, dynamic>.from(offers) : {};
  if (offers is List) {
    for (final o in offers) {
      if (o is Map && '${o['id']}' == '${item['product_id']}') return Map<String, dynamic>.from(o);
    }
    return {};
  }
  return offers is Map ? Map<String, dynamic>.from(offers) : {};
}

OfferPrice cartLinePrice(Map<String, dynamic> item) {
  final info = item['product_info'] is Map ? item['product_info'] as Map : const {};
  final o = selectedOffer(item);
  return OfferPrice.of(productCost: info['cost_price'], offerSelling: o['selling_price'], offerDiscount: o['discount']);
}

/// Cart.calculatePrice: (subTotal, discount).
({num subTotal, num discount}) cartTotals(List<Map<String, dynamic>> items) {
  num total = 0, disc = 0;
  for (final i in items) {
    final p = cartLinePrice(i);
    final q = toNum(i['quantity']);
    total += p.costPrice * q;
    disc += p.discount * q;
  }
  return (subTotal: total, discount: disc);
}
