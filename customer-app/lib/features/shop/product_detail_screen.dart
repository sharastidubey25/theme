import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../core/utils/pricing.dart';
import '../../core/utils/validation.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// RN ProductDescription "Technical Details" keys (shown when present).
const _specs = [
  ('processor_brand', 'Processor Brand'), ('processor_type', 'Processor Type'), ('processor', 'Processor Details'), ('processor_speed_ghz', 'Processor Speed (GHz)'),
  ('processor_count', 'No. of Processor Cores'), ('ram', 'RAM Details'), ('memory_type', 'Memory Type'), ('memory_clock_speed_mhz', 'Memory Clock Speed (MHz)'),
  ('max_memory_supported_gb', 'Max RAM Supported (GB)'), ('storage', 'Storage Details'), ('screen_size', 'Screen Size (inches)'), ('screen_type', 'Screen Type'),
  ('graphic_card', 'Graphics Card'), ('graphic_card_type', 'Graphics Card Type'), ('graphic_card_brand', 'Graphics Card Brand'), ('graphics_ram_type', 'Graphics RAM Type'),
  ('graphics_ram_size_gb', 'Graphics RAM Size (GB)'), ('graphics_interface', 'Graphics Interface'), ('audio_details', 'Audio Info'), ('speaker_description', 'Speaker Description'),
  ('os_name', 'Operating System'), ('printer_type', 'Printer Type'), ('printer_cartridge', 'Cartridge Info'), ('ink_color', 'Ink Color'), ('printer_media_size_max', 'Max Paper Size'),
  ('print_resolution_color_dpi', 'Color Print DPI'), ('print_resolution_bw_dpi', 'B/W Print DPI'), ('duplex_printing', 'Supports Duplex Printing?'),
  ('additional_printer_functions', 'Extra Features (Scan/Fax)'), ('scanner_type', 'Scanner Type'), ('sheet_capacity', 'Input Sheet Capacity'), ('number_of_trays', 'No. of Paper Trays'),
  ('print_media_supported', 'Supported Media Types'), ('projector_type', 'Projector Type'), ('projector_lumen', 'Brightness (Lumens)'), ('display_technology', 'Display Technology'),
  ('display_type', 'Panel Type'), ('image_contrast_ratio', 'Contrast Ratio'), ('aspect_ratio', 'Aspect Ratio'), ('refresh_rate_hz', 'Refresh Rate (Hz)'), ('noise_level_db', 'Noise Level (dB)'),
  ('mounting_type', 'Mounting Type'), ('compatible_devices', 'Compatible Devices'), ('connector_type', 'Connector Types'), ('number_of_hdmi_ports', 'HDMI Ports'),
  ('number_of_usb_ports', 'USB Ports'), ('total_usb_ports', 'Total USB Ports'), ('camera_resolution', 'Camera Resolution'), ('camera_chanel', 'Camera Channels'), ('video_format', 'Video Format'),
  ('field_of_view_degrees', 'Viewing Angle (°)'), ('night_vision_range_meters', 'Night Vision Range (m)'), ('low_light_technology', 'Low Light Tech'), ('alert_type', 'Alert Type'),
  ('ip_rating', 'IP Rating'), ('sensor_type', 'Sensor Type'), ('flash_memory_type', 'Memory Type (e.g. SD)'), ('control_method', 'Control Method (App/Remote)'),
  ('network_device_type', 'Device Type'), ('connectivity_type', 'Connectivity Type'), ('wireless_type', 'Wireless Standards'), ('interface_type', 'Interface Type'),
  ('number_of_ethernet_ports', 'Ethernet Ports'), ('os_compatibility', 'OS Compatibility'), ('battery_included', 'Battery Included?'), ('battery_required', 'Battery Required?'),
  ('battery_energy_wh', 'Battery Energy (Wh)'), ('battery_type', 'Battery Type'), ('speaker_type', 'Speaker Type'), ('amplification_type', 'Amplifier Type'),
  ('subwoofer_diameter', 'Subwoofer Size (in)'), ('channel_configuration', 'Sound Channels (e.g. 2.1)'), ('recommended_use', 'Use Case'), ('power_source', 'Power Source'),
  ('special_features', 'Special Features'), ('warranty_type', 'Warranty Type'), ('antivirus', 'Antivirus Name'), ('platform_compatibility', 'Platform Compatibility'),
  ('subscription_term', 'Subscription Term'), ('genre', 'Software Genre'), ('system_requirements', 'System Requirements'), ('gti_number', 'GTIN / Barcode'), ('ups_type', 'UPS Type'),
  ('ups_capacity', 'UPS Capacity'), ('series', 'Series'), ('color', 'Color'), ('country_of_origin', 'Country of Origin'), ('included_components', 'Included Components'),
  ('item_model_number', 'Item Model Number'), ('model_year', 'Model Year'),
];

/// Very small HTML → text for RN RenderHtml blocks (description / highlights).
String htmlToText(Object? html) {
  var s = '${html ?? ''}';
  s = s.replaceAll(RegExp(r'<\s*(br|/p|/li|/h\d|/div)\s*/?>', caseSensitive: false), '\n').replaceAll(RegExp(r'<\s*li[^>]*>', caseSensitive: false), '• ');
  s = s.replaceAll(RegExp(r'<[^>]+>'), '');
  const ent = {'&nbsp;': ' ', '&amp;': '&', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&rsquo;': '’', '&ndash;': '–'};
  ent.forEach((k, v) => s = s.replaceAll(k, v));
  return s.replaceAll(RegExp(r'\n\s*\n+'), '\n').trim();
}

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.slug, required this.productID, this.title});
  final String slug, productID;
  final String? title;
  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  Map<String, dynamic>? p;
  String? error;
  int image = 0;
  bool cartBusy = false, wishBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(apiProvider).getProductDetail(productSlug: widget.slug, productID: widget.productID);
      if (mounted) setState(() { p = r.map; error = null; });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  List<Map<String, dynamic>> get _offers => asList(p?['product_offers']);
  Map<String, dynamic> get _cartItem => asList(p?['cart_item']).firstOrNull ?? {};
  bool get _inCart => asList(p?['cart_item']).isNotEmpty;
  bool get _inWish => asList(p?['wishlist_item']).isNotEmpty;

  /// ProductHighlightsAndPrice effect: selected partner = cart partner or the listing partner.
  Map<String, dynamic> get _selectedOffer {
    final pid = _cartItem['partner_id'] ?? p?['partnerID'];
    return _offers.where((o) => '${o['partner_id']}' == '$pid').firstOrNull ?? {};
  }

  OfferPrice get _price {
    final o = _selectedOffer;
    return OfferPrice.of(productCost: p?['cost_price'], offerSelling: o['selling_price'], offerDiscount: o['discount'], fallbackDiscount: p?['discount']);
  }

  Map<String, Object> get _ids => {
        'cartID': _cartItem['id'] ?? 0,
        'wishlistID': asList(p?['wishlist_item']).firstOrNull?['id'] ?? 0,
        'masterProductID': p?['id'] ?? 0,
        'productID': _cartItem['product_id'] ?? p?['partnerProductID'] ?? 0,
        'partnerID': _cartItem['partner_id'] ?? p?['partnerID'] ?? 0,
      };

  Future<void> _cart({Map<String, dynamic>? offer, bool remove = false}) async {
    setState(() => cartBusy = true);
    final ids = _ids;
    try {
      await ref.read(apiProvider).addOrUpdateCartItem(
            cartID: ids['cartID']!,
            masterProductID: ids['masterProductID']!,
            productID: offer?['id'] ?? ids['productID']!,
            partnerID: offer?['partner_id'] ?? ids['partnerID']!,
            quantity: remove ? 0 : 1,
          );
      if (mounted) toast(context, remove ? 'Product removed from cart' : 'Product added to cart');
      ref.invalidate(cartProvider);
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message.isEmpty ? 'Unable to add the product. Please try again later!' : e.message, error: true);
    }
    if (mounted) setState(() => cartBusy = false);
  }

  Future<void> _wish() async {
    setState(() => wishBusy = true);
    final ids = _ids;
    try {
      await ref.read(apiProvider).addOrUpdateWishlistItem(
            wishlistID: _inWish ? ids['wishlistID']! : 0,
            masterProductID: ids['masterProductID']!,
            productID: ids['productID']!,
            partnerID: ids['partnerID']!,
          );
      if (mounted) toast(context, _inWish ? 'Product removed from wishlist' : 'Product added to wishlist');
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => wishBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).value ?? const [];
    return PageFrame(
      title: widget.title ?? 'Product detail',
      trailing: RoundIconButton('cart', badge: cart.isNotEmpty, onTap: () => context.push('/cart')),
      footer: p == null
          ? null
          : FootBar(
              child: Row(children: [
                RoundIconButton('heart', size: 54, iconSize: 22, color: _inWish ? AppColors.red : AppColors.ink, onTap: wishBusy ? null : _wish),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(_inCart ? 'Remove from cart' : 'Add to cart',
                      kind: _inCart ? BtnKind.outline : BtnKind.primary, leading: _inCart ? 'trash' : 'cart', loading: cartBusy, onTap: () => _cart(remove: _inCart)),
                ),
              ]),
            ),
      body: p == null ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading()) : _body(),
    );
  }

  Widget _body() {
    final d = p!;
    final gallery = (d['product_gallery'] is List ? d['product_gallery'] as List : const []).map((e) => '$e').toList();
    final pr = _price;
    final inStock = toNum(d['stock']) > toNum(d['reserve_stock']) && toNum(d['stock']) > 0;
    final specs = _specs.where((s) => '${d[s.$1] ?? ''}'.trim().isNotEmpty && '${d[s.$1]}' != 'null').toList();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
      Container(
        height: 280,
        decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(20)),
        child: PageView.builder(
          itemCount: gallery.isEmpty ? 1 : gallery.length,
          onPageChanged: (i) => setState(() => image = i),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.all(24),
            child: NetImg(CdnPath.url(CdnPath.productGallery, gallery.isEmpty ? null : gallery[i]), fit: BoxFit.contain, bg: AppColors.bg2),
          ),
        ),
      ),
      if (gallery.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < gallery.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: i == image ? 16 : 5,
                height: 5,
                decoration: BoxDecoration(color: i == image ? AppColors.orange : AppColors.line2, borderRadius: BorderRadius.circular(3)),
              ),
          ]),
        ),
      const SizedBox(height: 16),
      Wrap(spacing: 6, runSpacing: 6, children: [
        Tag(enumStatus['${d['product_type'] ?? ''}'] ?? str(d['product_type']), bg: AppColors.orangeSoft, fg: AppColors.orange),
        if (d['product_type'] == 'refurbished') Tag(enumStatus['${d['product_condition'] ?? ''}'] ?? '', bg: AppColors.bg2, fg: AppColors.ink3),
        Tag(inStock ? 'In Stock' : 'Out Of Stock', bg: inStock ? AppColors.greenSoft : AppColors.redSoft, fg: inStock ? AppColors.green : AppColors.red),
        if (toNum(d['average_rating']) > 0) Tag('★ ${toNum(d['average_rating']).toStringAsFixed(1)}', bg: AppColors.bg2, fg: AppColors.ink2),
      ]),
      const SizedBox(height: 10),
      Text(str(d['brand_name'], ''), style: AppText.b(12, color: AppColors.muted, w: FontWeight.w600)),
      Text(str(d['product_name']), style: AppText.h(20, height: 26)),
      if (toNum(d['pieces_sold']) > 50) Text('Sold ${d['pieces_sold']} piece(s)', style: AppText.b(12, color: AppColors.ink3)),
      const SizedBox(height: 10),
      Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [
        Text(inr(pr.sellingPrice), style: AppText.h(24)),
        if (pr.percent > 0) Text(inr(pr.costPrice), style: AppText.b(14, color: AppColors.muted, deco: TextDecoration.lineThrough)),
        if (pr.percent > 0) Text('${pr.percent}% off', style: AppText.b(14, color: AppColors.green, w: FontWeight.w700)),
      ]),
      Text('Inclusive of all taxes', style: AppText.b(11.5, color: AppColors.muted)),
      if ('${d['product_highlights'] ?? ''}'.isNotEmpty) _Block('Highlights', Text(htmlToText(d['product_highlights']), style: AppText.b(13.5, color: AppColors.ink2, height: 20))),
      if (_offers.length > 1)
        _Block(
          'Check price of ${_offers.length} seller(s)',
          Column(children: [
            for (final o in _offers)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  border: '${o['partner_id']}' == '${_selectedOffer['partner_id']}' ? AppColors.orange : AppColors.line,
                  color: '${o['partner_id']}' == '${_selectedOffer['partner_id']}' ? AppColors.orangeSoft : Colors.white,
                  onTap: cartBusy ? null : () => _cart(offer: o),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(inr(toNum(o['selling_price']) - toNum(o['discount'])), style: AppText.h(16)),
                        Text('${enumStatus['${o['product_type'] ?? ''}'] ?? ''} · ${enumStatus['${o['product_condition'] ?? ''}'] ?? ''}', style: AppText.b(12, color: AppColors.ink3)),
                      ]),
                    ),
                    if (toNum(o['average_rating']) > 0) Tag('★ ${o['average_rating']}', bg: AppColors.bg2, fg: AppColors.ink2),
                  ]),
                ),
              ),
          ]),
        ),
      _QuoteBlock(product: d, onDone: _load),
      if ('${d['product_description'] ?? ''}'.isNotEmpty) _Block('Description', Text(htmlToText(d['product_description']), style: AppText.b(13.5, color: AppColors.ink2, height: 20))),
      if (specs.isNotEmpty)
        _Block(
          'Technical details',
          Column(children: [for (final s in specs) KV(s.$2, '${d[s.$1]}')]),
        ),
    ]);
  }
}

class _Block extends StatelessWidget {
  const _Block(this.title, this.child);
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: AppText.h(16)), const SizedBox(height: 10), child]),
      );
}

/// "Get a Quote" — Make an offer (price + units) or Get a quote (units), order/quotation/create-quotation.
class _QuoteBlock extends ConsumerStatefulWidget {
  const _QuoteBlock({required this.product, required this.onDone});
  final Map<String, dynamic> product;
  final VoidCallback onDone;
  @override
  ConsumerState<_QuoteBlock> createState() => _QuoteBlockState();
}

class _QuoteBlockState extends ConsumerState<_QuoteBlock> {
  int qty = 3;
  final units = TextEditingController();

  Future<void> _open(String type) async {
    final p = widget.product;
    final cost = TextEditingController();
    final unitsC = TextEditingController(text: '$qty');
    final comments = TextEditingController();
    final err = <String, String?>{};
    var busy = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Center(child: SheetHandle()),
              Text(type == 'offer' ? 'Make an offer' : 'Get a quote', style: AppText.h(19)),
              if (type == 'offer') ...[
                const FieldLabel('Offer price (per unit)', top: 14),
                AppField(controller: cost, hint: 'Enter offer price', keyboard: TextInputType.number, digitsOnly: true, error: err['cost']),
              ],
              const FieldLabel('Units', top: 14),
              AppField(controller: unitsC, hint: 'Enter units', keyboard: TextInputType.number, digitsOnly: true, error: err['qty']),
              const FieldLabel('Comments', top: 14),
              AppField(controller: comments, hint: 'Enter your comments', maxLines: 3, error: err['comments']),
              const SizedBox(height: 16),
              AppButton('Request', loading: busy, onTap: () async {
                // ProductHighlightsAndPrice.handleCreateQuotation
                err
                  ..clear()
                  ..['comments'] = Validate.field(comments.text, empty: 'Please enter comments');
                if (type == 'offer') {
                  err['qty'] = Validate.numeric(unitsC.text, invalid: 'Please enter quantity');
                  err['cost'] = Validate.numeric(cost.text, invalid: 'Please enter cost');
                }
                err.removeWhere((_, v) => v == null);
                if (err.isNotEmpty) {
                  set(() {});
                  return toast(ctx, 'Please check all the field properly', error: true);
                }
                set(() => busy = true);
                try {
                  await ref.read(apiProvider).createQuotationRequest({
                    'masterProductID': p['id'],
                    'productCategoryID': p['product_category_id'],
                    'brandID': p['brand_id'],
                    'productName': p['product_name'],
                    'requestedQuantity': int.tryParse(unitsC.text) ?? qty,
                    'description': comments.text.trim(),
                    if (type == 'offer') 'requestedCost': num.tryParse(cost.text) ?? 0,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) toast(context, 'Quotation requested');
                  widget.onDone();
                } on ApiException catch (e) {
                  set(() => busy = false);
                  if (ctx.mounted) toast(ctx, e.message, error: true);
                }
              }),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requested = asList(widget.product['quotation_request']).isNotEmpty;
    return _Block(
      'Buying in bulk?',
      AppCard(
        color: AppColors.bg2,
        border: AppColors.bg2,
        child: requested
            ? Row(children: [
                const AppIcon('check', size: 18, color: AppColors.green, stroke: 2.4),
                const SizedBox(width: 8),
                Expanded(child: Text('Quotation requested — partners will respond with their best price.', style: AppText.b(13, color: AppColors.ink2))),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choose the best price from partners', style: AppText.b(13, color: AppColors.ink3)),
                const SizedBox(height: 10),
                Row(children: [
                  for (final n in [3, 6, 12, 20]) ...[
                    Expanded(child: PillChip('$n units', selected: qty == n, onTap: () => setState(() => qty = n))),
                    if (n != 20) const SizedBox(width: 6),
                  ],
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: AppButton('Make an offer', kind: BtnKind.outline, height: 44, onTap: () => _open('offer'))),
                  const SizedBox(width: 10),
                  Expanded(child: AppButton('Get a quote', kind: BtnKind.dark, height: 44, onTap: () => _open('quote'))),
                ]),
              ]),
      ),
    );
  }
}
