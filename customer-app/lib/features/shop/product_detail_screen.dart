import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../shared/widgets/login_sheet.dart';
import '../rental/rental_detail_screen.dart' show parseRentalDescription;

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

String _clean(Object? v) => str(v, '').replaceAll(RegExp('[​‎‏﻿]'), '').trim();

/// Long listing names ("Dell Latitude 5420 /Core i5 / 11th Gen/ 16 GB …") → short title + spec chips (max 6).
/// Same rules as split_name() in design-html/_generators/gen_product_detail.py.
(String, List<String>) splitProductName(Object? name) {
  final n = _clean(name).replaceAll(RegExp(r'^"+|"+$'), '').trim();
  final parts = n.split(RegExp(r'\s*\|\s*|\s+/\s*|\s*/\s+|(?<=[A-Za-z])-\s+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  if (parts.isEmpty) return (n, const []);
  return (parts.first, parts.skip(1).take(6).toList());
}

// Product detail — design-html/17-product-detail.html (generator: _generators/gen_product_detail.py).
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
  bool cartBusy = false, wishBusy = false, allSpecs = false, allAbout = false;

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
    if (!await ensureLoggedIn(context, ref)) return;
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
    if (!await ensureLoggedIn(context, ref)) return;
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
    final top = _TopBar(cartCount: cart.length, inWish: _inWish, onWish: p == null || wishBusy ? null : _wish, floating: p != null);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: p == null
            ? SafeArea(child: Column(children: [top, Expanded(child: error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading())]))
            : Column(children: [Expanded(child: _body(top)), _foot()]),
      ),
    );
  }

  Widget _body(Widget topBar) {
    final d = p!;
    final gallery = (d['product_gallery'] is List ? d['product_gallery'] as List : const []).map((e) => '$e').where((e) => !e.toLowerCase().endsWith('.avif')).toList();
    final photos = gallery.isEmpty ? [CdnPath.url(CdnPath.productGallery, null)] : [for (final g in gallery) CdnPath.url(CdnPath.productGallery, g)];
    final pr = _price;
    final avail = toNum(d['stock']) - toNum(d['reserve_stock']);
    final inStock = avail > 0 && toNum(d['stock']) > 0;
    final rating = toNum(d['average_rating']);
    final refurb = d['product_type'] == 'refurbished';
    final condition = enumStatus['${d['product_condition'] ?? ''}'] ?? '';
    final (title, chips) = splitProductName(d['product_name']);
    final hl = parseRentalDescription(d['product_highlights']);
    final specRows = hl.rows.isNotEmpty
        ? hl.rows
        : [for (final s in _specs) if (_clean(d[s.$1]).isNotEmpty && '${d[s.$1]}' != 'null') (s.$2, _clean(d[s.$1]))];
    final shownRows = allSpecs ? specRows : specRows.take(6).toList();
    final highlights = hl.rows.isEmpty ? hl.intro.where((t) => t.length > 24).toList() : const <String>[];
    final about = htmlToText(d['product_description']).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final topPad = MediaQuery.paddingOf(context).top;
    final tag = [
      if (refurb) 'Refurbished' else (enumStatus['${d['product_type'] ?? ''}'] ?? '').replaceAll(' Product', ''),
      if (refurb && condition.isNotEmpty) condition,
    ].where((e) => e.isNotEmpty && e != '-').join(' · ');

    return ListView(padding: EdgeInsets.zero, children: [
      // gallery
      SizedBox(
        height: 320 + topPad,
        child: Stack(children: [
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.bg2,
              child: PageView.builder(
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => image = i),
                itemBuilder: (_, i) => Padding(
                  padding: EdgeInsets.fromLTRB(50, topPad + 60, 50, 44),
                  child: NetImg(photos[i], fit: BoxFit.contain, bg: AppColors.bg2),
                ),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, top: topPad, child: topBar),
          if (tag.isNotEmpty)
            Positioned(
              left: 16,
              bottom: 16,
              child: Container(
                height: 24,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Text(tag, style: AppText.b(11.5, color: AppColors.ink3, w: FontWeight.w600)),
              ),
            ),
          if (photos.length > 1)
            Positioned(
              right: 16,
              bottom: 25,
              child: Row(children: [
                for (var i = 0; i < photos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(left: 4),
                    width: i == image ? 14 : 5,
                    height: 5,
                    decoration: BoxDecoration(color: i == image ? AppColors.ink3 : AppColors.line2, borderRadius: BorderRadius.circular(3)),
                  ),
              ]),
            ),
        ]),
      ),
      // summary
      Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text([_clean(d['brand_name']), _clean(d['product_category_name'])].where((e) => e.isNotEmpty).join(' · '), style: AppText.b(12.5, color: AppColors.muted)),
            ),
            if (rating > 0) Text('★ ${rating.toStringAsFixed(1)}', style: AppText.b(12.5, color: AppColors.ink3, w: FontWeight.w600)),
          ]),
          const SizedBox(height: 4),
          Text(title.isEmpty ? (widget.title ?? '') : title, maxLines: 3, overflow: TextOverflow.ellipsis, style: AppText.h(21, height: 27)),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(chips.join(' · '), style: AppText.b(13, color: AppColors.ink3, height: 19)),
          ],
          const SizedBox(height: 14),
          Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 8, children: [
            Text(inr(pr.sellingPrice), style: AppText.h(24)),
            if (pr.percent > 0) ...[
              Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(inr(pr.costPrice), style: AppText.b(14, color: AppColors.muted, deco: TextDecoration.lineThrough))),
              Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('${pr.percent}% off', style: AppText.b(14, color: AppColors.green, w: FontWeight.w600))),
            ],
          ]),
          const SizedBox(height: 4),
          Text.rich(TextSpan(children: [
            TextSpan(text: 'Inclusive of all taxes · ', style: AppText.b(12, color: AppColors.muted)),
            TextSpan(
              text: inStock ? (avail <= 5 ? 'In stock · only ${avail.toInt()} left' : 'In stock') : 'Out of stock',
              style: AppText.b(12, color: inStock ? AppColors.ink3 : AppColors.red, w: FontWeight.w600),
            ),
            if (toNum(d['pieces_sold']) > 50) TextSpan(text: ' · ${d['pieces_sold']} sold', style: AppText.b(12, color: AppColors.muted)),
          ])),
        ]),
      ),
      if (refurb)
        _Rows(label: 'WHY BUY REFURBISHED', rows: [
          for (final (t, s) in [
            ('Quality tested', 'CPU, RAM, storage, ports, display & thermals checked'),
            ('FixPapa warranty', 'Up to 3 years cover on hardware faults'),
            (condition.isEmpty ? 'Graded condition' : condition, 'Deep-cleaned, graded & packed'),
          ])
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.only(top: 1), child: AppIcon('check', size: 15, color: AppColors.ink3, stroke: 2.2)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
                  Text(s, style: AppText.b(12.5, color: AppColors.muted)),
                ]),
              ),
            ]),
        ]),
      if (_offers.length > 1)
        _Rows(label: 'CHOOSE A SELLER', rows: [
          for (final o in _offers) _OfferRow(offer: o, selected: '${o['partner_id']}' == '${_selectedOffer['partner_id']}', onTap: cartBusy ? null : () => _cart(offer: o)),
        ]),
      if (highlights.isNotEmpty)
        _Rows(label: 'HIGHLIGHTS', rows: [
          for (final h in highlights) Text(h.replaceFirst(RegExp(r'^•\s*'), ''), style: AppText.b(13, color: AppColors.ink2, height: 19)),
        ]),
      if (specRows.isNotEmpty)
        _Rows(
          label: 'SPECIFICATIONS',
          rows: [
            for (final (k, val) in shownRows)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 130, child: Text(k, style: AppText.b(13, color: AppColors.ink3))),
                const SizedBox(width: 12),
                Expanded(child: Text(val, style: AppText.b(13, color: AppColors.ink, w: FontWeight.w600))),
              ]),
            if (specRows.length > 6)
              GestureDetector(
                onTap: () => setState(() => allSpecs = !allSpecs),
                behavior: HitTestBehavior.opaque,
                child: Text(allSpecs ? 'Show less' : 'Show all ${specRows.length}', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
              ),
          ],
        ),
      if (about.isNotEmpty) ...[
        const _Label('ABOUT'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            allAbout ? about.join('\n\n') : about.first,
            maxLines: allAbout ? null : 7,
            overflow: allAbout ? null : TextOverflow.ellipsis,
            style: AppText.b(13, color: AppColors.ink2, height: 20),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: (about.length > 1 || about.first.length > 330)
              ? GestureDetector(
                  onTap: () => setState(() => allAbout = !allAbout),
                  child: Text(allAbout ? 'Read less' : 'Read more', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                )
              : const SizedBox.shrink(),
        ),
      ],
      _BulkRow(product: d, unitPrice: pr.sellingPrice, title: title, onDone: _load),
      const SizedBox(height: 24),
    ]);
  }

  /// Sticky price + Add to cart / (trash + Go to cart).
  Widget _foot() {
    final pr = _price;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
      child: Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(inr(pr.sellingPrice), style: AppText.h(19, height: 24)),
          Text('incl. taxes', style: AppText.b(11.5, color: AppColors.muted)),
        ]),
        const SizedBox(width: 12),
        if (_inCart) ...[
          SizedBox(
            width: 50,
            height: 50,
            child: OutlinedButton(
              onPressed: cartBusy ? null : () => _cart(remove: true),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: const BorderSide(color: AppColors.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: cartBusy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.orange))
                  : const AppIcon('trash', size: 19, color: AppColors.ink3, stroke: 2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: AppButton('Go to cart', height: 50, onTap: () => context.push('/cart'))),
        ] else
          Expanded(child: AppButton('Add to cart', height: 50, loading: cartBusy, onTap: () => _cart())),
      ]),
    );
  }
}

/// Grey uppercase section label.
class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 6),
        child: Text(text, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
      );
}

/// Label + rows with thin inset dividers (no boxes).
class _Rows extends StatelessWidget {
  const _Rows({required this.label, required this.rows});
  final String label;
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _Label(label),
        Container(
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.line))),
          child: Column(children: [
            for (final (n, r) in rows.indexed)
              Container(
                margin: const EdgeInsets.only(left: 16),
                padding: const EdgeInsets.fromLTRB(0, 12, 16, 12),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(border: n > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                child: r,
              ),
          ]),
        ),
      ]);
}

/// One partner offer (only shown when more than one seller lists the product).
class _OfferRow extends StatelessWidget {
  const _OfferRow({required this.offer, required this.selected, required this.onTap});
  final Map<String, dynamic> offer;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(children: [
          RadioDot(selected),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(inr(toNum(offer['selling_price']) - toNum(offer['discount'])), style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
              Text(
                [enumStatus['${offer['product_type'] ?? ''}'], enumStatus['${offer['product_condition'] ?? ''}']].whereType<String>().where((e) => e.isNotEmpty && e != '-').join(' · '),
                style: AppText.b(12.5, color: AppColors.muted),
              ),
            ]),
          ),
          if (toNum(offer['average_rating']) > 0) Text('★ ${toNum(offer['average_rating']).toStringAsFixed(1)}', style: AppText.b(12.5, color: AppColors.ink3, w: FontWeight.w600)),
        ]),
      );
}

/// Back + wishlist + cart circles over the gallery (or above the loader).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.cartCount, required this.inWish, required this.onWish, required this.floating});
  final int cartCount;
  final bool inWish, floating;
  final VoidCallback? onWish;

  Widget _circ(String icon, VoidCallback? onTap, {int badge = 0, Color color = AppColors.ink, Color? fill}) => GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: floating ? null : Border.all(color: AppColors.line),
              boxShadow: floating ? const [BoxShadow(color: Color(0x0F0B1220), blurRadius: 8, offset: Offset(0, 2))] : null,
            ),
            child: AppIcon(icon, size: 20, color: color, fill: fill, stroke: icon == 'back' ? 2 : 1.9),
          ),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white, width: 1.5)),
                child: Text(badge > 9 ? '9+' : '$badge', style: AppText.b(10, color: Colors.white, w: FontWeight.w700)),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Row(children: [
          _circ('back', () => context.canPop() ? context.pop() : context.go('/refurbished')),
          const Spacer(),
          if (onWish != null || inWish) ...[
            _circ('heart', onWish, color: inWish ? AppColors.orange : AppColors.ink, fill: inWish ? AppColors.orange : null),
            const SizedBox(width: 10),
          ],
          _circ('cart', () => context.push('/cart'), badge: cartCount),
        ]),
      );
}

/// "Buying in bulk?" row → sheet with Get a quote / Make an offer toggle (order/quotation/create-quotation).
class _BulkRow extends ConsumerStatefulWidget {
  const _BulkRow({required this.product, required this.unitPrice, required this.title, required this.onDone});
  final Map<String, dynamic> product;
  final num unitPrice;
  final String title;
  final VoidCallback onDone;
  @override
  ConsumerState<_BulkRow> createState() => _BulkRowState();
}

class _BulkRowState extends ConsumerState<_BulkRow> {
  Future<void> _open() async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    final p = widget.product;
    final cost = TextEditingController();
    final unitsC = TextEditingController(text: '3');
    final comments = TextEditingController();
    final err = <String, String?>{};
    var busy = false;
    var type = 'quote';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom + MediaQuery.paddingOf(ctx).bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Center(child: SheetHandle()),
              Text('Buying in bulk?', style: AppText.h(19)),
              const SizedBox(height: 3),
              Text(
                type == 'offer' ? 'Tell us your price per unit (now ${inr(widget.unitPrice)}).' : 'Partners reply with their best price for your order.',
                style: AppText.b(12.5, color: AppColors.ink3),
              ),
              Container(
                margin: const EdgeInsets.only(top: 16),
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  for (final (id, label) in const [('quote', 'Get a quote'), ('offer', 'Make an offer')])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => set(() => type = id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: type == id ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: type == id ? const [BoxShadow(color: Color(0x1A0B1220), blurRadius: 3, offset: Offset(0, 1))] : null,
                          ),
                          child: Text(label, style: AppText.b(13, color: type == id ? AppColors.ink : AppColors.ink3, w: FontWeight.w600)),
                        ),
                      ),
                    ),
                ]),
              ),
              if (type == 'offer') ...[
                const FieldLabel('Your price (per unit)', top: 16),
                AppField(controller: cost, hint: 'Enter offer price', keyboard: TextInputType.number, digitsOnly: true, error: err['cost']),
              ],
              const FieldLabel('Units', top: 16),
              AppField(controller: unitsC, hint: 'Enter units', keyboard: TextInputType.number, digitsOnly: true, error: err['qty']),
              const FieldLabel('Comments', top: 16),
              AppField(controller: comments, hint: 'E.g. delivery city, configuration, timeline', maxLines: 3, error: err['comments']),
              const SizedBox(height: 18),
              AppButton(type == 'offer' ? 'Send offer' : 'Request quote', loading: busy, onTap: () async {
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
                    'requestedQuantity': int.tryParse(unitsC.text) ?? 3,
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
    return InkWell(
      onTap: requested ? null : _open,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(requested ? 'Quotation requested' : 'Buying in bulk?', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
              Text(requested ? 'Partners will respond with their best price.' : 'Get the best price from our partners', style: AppText.b(12.5, color: AppColors.muted)),
            ]),
          ),
          if (requested)
            const AppIcon('check', size: 18, color: AppColors.green, stroke: 2.4)
          else
            Text('Get a quote ›', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
        ]),
      ),
    );
  }
}
