import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/kit.dart';

/// Everything the RN flow passed from screen to screen in `route.params`
/// (productCategoryID, brandID, serviceID, subServiceID, taskTitle, …, preferredTime).
class BookingDraft extends ChangeNotifier {
  Map<String, dynamic>? category; // master/product-categories row
  Map<String, dynamic>? brand; // master/product-category-brands row
  bool brandSkipped = false;
  Map<String, dynamic>? service; // master/services row

  String taskTitle = '';
  String taskDescription = '';
  final Set<String> tags = {};
  final List<String> images = [];

  // address (FillAddress)
  String address = '', street = '', formattedAddress = '', compoundAddress = '', pincode = '';
  Object lat = '', long = '';
  Object stateID = 0, cityID = 0, addressID = 0, branchID = 0;
  String stateName = '', cityName = '';
  bool hasAddress = false;

  // visit (SelectDateTime)
  DateTime? preferredDate;
  String preferredTime = '';
  bool someoneElse = false;
  String alternativePersonName = '', alternativeMobile = '';

  Object get productCategoryID => category?['id'] ?? 0;
  Object get brandID => brand?['brand_id'] ?? 0;
  Object get serviceID => service?['id'] ?? 0;
  Object get subServiceID => service?['primary_sub_service_id'] ?? 0;
  String get categoryName => shortCategory('${category?['product_category_name'] ?? ''}');
  String get art => deviceArtFor('${category?['product_category_name'] ?? ''}');
  String get brandName => '${brand?['brand_name'] ?? ''}'.trim();
  String get deviceLabel => brandName.isEmpty ? categoryName : '$categoryName · $brandName';
  num get price => toNum(service?['minimum_service_price']);

  void setCategory(Map<String, dynamic> c) {
    if (category?['id'] != c['id']) {
      brand = null;
      service = null;
      brandSkipped = false;
    }
    category = c;
    notifyListeners();
  }

  void setBrand(Map<String, dynamic>? b, {bool skipped = false}) {
    brand = b;
    brandSkipped = skipped;
    notifyListeners();
  }

  void setService(Map<String, dynamic> s) {
    service = s;
    notifyListeners();
  }

  void setAddress({
    required String address,
    String street = '',
    String formattedAddress = '',
    String compoundAddress = '',
    Object lat = '',
    Object long = '',
    required Object stateID,
    required Object cityID,
    required String pincode,
    Object addressID = 0,
    Object branchID = 0,
    String stateName = '',
    String cityName = '',
  }) {
    this
      ..address = address
      ..street = street
      ..formattedAddress = formattedAddress
      ..compoundAddress = compoundAddress
      ..lat = lat
      ..long = long
      ..stateID = stateID
      ..cityID = cityID
      ..pincode = pincode
      ..addressID = addressID
      ..branchID = branchID
      ..stateName = stateName
      ..cityName = cityName
      ..hasAddress = true;
    notifyListeners();
  }

  void touch() => notifyListeners();

  String get addressLine {
    final parts = [address, if (street.isNotEmpty) street, if (cityName.isNotEmpty) cityName].join(', ');
    return pincode.isNotEmpty ? '$parts $pincode' : parts;
  }

  void reset() {
    category = brand = service = null;
    brandSkipped = false;
    taskTitle = taskDescription = '';
    tags.clear();
    images.clear();
    address = street = formattedAddress = compoundAddress = pincode = stateName = cityName = '';
    lat = long = '';
    stateID = cityID = addressID = branchID = 0;
    hasAddress = false;
    preferredDate = null;
    preferredTime = '';
    someoneElse = false;
    alternativePersonName = alternativeMobile = '';
    notifyListeners();
  }
}

final bookingProvider = ChangeNotifierProvider<BookingDraft>((ref) => BookingDraft());

/// "Laptop Repair" → "Laptop".
String shortCategory(String n) => n.replaceAll(RegExp(r'\s*repair\s*$', caseSensitive: false), '').trim();

String brandLogo(Map<String, dynamic> b) => CdnPath.url(CdnPath.brandLogo, b['logo']);

/// Keyword → icon (same map as the design's svc_icon()).
String serviceIcon(String name) {
  final t = name.toLowerCase();
  const m = [
    ('software', 'code'),
    ('display', 'monitor'),
    ('screen', 'monitor'),
    ('motherboard', 'chip'),
    ('hardware', 'chip'),
    ('damage', 'crack'),
    ('power', 'bolt'),
    ('battery', 'bolt'),
    ('other', 'help'),
  ];
  for (final (k, v) in m) {
    if (t.contains(k)) return v;
  }
  return 'wrench';
}

// ============================================================== shared booking chrome
const _steps = ['Device', 'Issue', 'Visit', 'Confirm'];

/// `topbar(step)`: back · "Book a repair" · "Step n of 4", 4-segment progress and labels.
class BookTopBar extends StatelessWidget {
  const BookTopBar({super.key, required this.step, this.onBack});
  final int step;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(children: [
          Row(children: [
            BackBtn(onTap: onBack),
            const SizedBox(width: 12),
            Expanded(child: Text('Book a repair', style: AppText.h(17))),
            Text('Step ${step + 1} of 4', style: AppText.b(12.5, color: AppColors.muted, w: FontWeight.w600)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(child: Container(height: 4, decoration: BoxDecoration(color: i <= step ? AppColors.orange : AppColors.line, borderRadius: BorderRadius.circular(2)))),
            ],
          ]),
          const SizedBox(height: 7),
          Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Text(_steps[i], style: AppText.b(11, color: i == step ? AppColors.orange : AppColors.muted, w: i == step ? FontWeight.w700 : FontWeight.w500)),
              ),
          ]),
        ]),
      );
}

class BookScaffold extends StatelessWidget {
  const BookScaffold({super.key, required this.step, required this.children, this.footer, this.onBack, this.scroll = true});
  final int step;
  final List<Widget> children;
  final Widget? footer;
  final VoidCallback? onBack;
  final bool scroll;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          bottom: footer == null,
          child: Column(children: [
            BookTopBar(step: step, onBack: onBack),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
              ),
            ),
            ?footer,
          ]),
        ),
      );
}

class BookTitle extends StatelessWidget {
  const BookTitle(this.title, {super.key, this.sub, this.top = 20});
  final String title;
  final String? sub;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppText.h(24, height: 30)),
        if (sub != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(sub!, style: AppText.b(13.5, color: AppColors.ink3)),
          ),
      ],
    ),
  );
}

/// `.mini` — compact chosen-device strip with "Change".
class MiniDevice extends ConsumerWidget {
  const MiniDevice({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(bookingProvider);
    return Container(
      margin: const EdgeInsets.only(top: 16),
      height: 52,
      padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
      decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          DeviceArt(d.art, width: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              d.deviceLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600),
            ),
          ),
          LinkText('Change', size: 12.5, onTap: () => context.go('/book')),
        ],
      ),
    );
  }
}

/// RN generateTimeSlots(date, 9, 21, 2): 2-hour windows; today only up to 3 PM and only hours after now.
/// Returns every window with an `available` flag so the grid can grey out the rest.
List<({String id, String label, bool available})> timeSlots(DateTime date) {
  final now = DateTime.now();
  final isToday = DateUtils.isSameDay(now, date);
  String fmt(int h) {
    final p = h >= 12 ? 'PM' : 'AM';
    final hh = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '${hh.toString().padLeft(2, '0')}:00$p';
  }

  String pretty(int a, int b) {
    String h(int x) => '${x > 12 ? x - 12 : x}';
    final pa = a >= 12 ? 'PM' : 'AM', pb = b >= 12 ? 'PM' : 'AM';
    return pa == pb ? '${h(a)} – ${h(b)} $pb' : '${h(a)} $pa – ${h(b)} $pb';
  }

  return [for (var h = 9; h < 21; h += 2) (id: '${fmt(h)} - ${fmt(h + 2)}', label: pretty(h, h + 2), available: !isToday || (h < 15 && h > now.hour))];
}

String prettySlot(String id) {
  final m = RegExp(r'(\d{2}):00(AM|PM) - (\d{2}):00(AM|PM)').firstMatch(id);
  if (m == null) return id;
  final a = int.parse(m[1]!), b = int.parse(m[3]!);
  return m[2] == m[4] ? '$a – $b ${m[4]}' : '$a ${m[2]} – $b ${m[4]}';
}
