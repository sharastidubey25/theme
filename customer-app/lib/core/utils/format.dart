import 'package:intl/intl.dart';

import 'enums.dart';

final _inr2 = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final _inr0 = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

num toNum(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
int toInt(Object? v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0);
String str(Object? v, [String fallback = '-']) {
  final s = v == null ? '' : '$v'.trim();
  return s.isEmpty || s == 'null' ? fallback : s;
}

/// Utils.convertToPriceFormat — `toLocaleString('en-IN', {style:'currency', maximumFractionDigits: 2})`.
String inr(Object? v, {bool decimals = true}) {
  final n = toNum(v);
  if (!decimals || n == n.roundToDouble()) return _inr0.format(n);
  return _inr2.format(n);
}

/// Always two decimals (bill rows).
String inr2(Object? v) => _inr2.format(toNum(v));

/// Dates.localDate(unixSeconds, format). RN formats: 'DD MMM, YYYY', 'DD MMM YYYY, hh:mm A'.
DateTime? fromUnix(Object? seconds) {
  final s = toNum(seconds);
  if (s <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch((s * 1000).round());
}

String date(Object? unix) {
  final d = fromUnix(unix);
  return d == null ? '-' : DateFormat('dd MMM, yyyy').format(d);
}

String dateTime(Object? unix) {
  final d = fromUnix(unix);
  return d == null ? '-' : DateFormat('dd MMM yyyy, hh:mm a').format(d);
}

/// Dates.getUTCTimestamp(new Date()) — seconds.
int nowUnix() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

String status(Object? key) => enumStatus['${key ?? ''}'] ?? str(key);

String titleCase(String s) => s.isEmpty ? s : s.split(' ').map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)).join(' ');
