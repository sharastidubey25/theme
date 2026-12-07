/// Port of `app/lib/validation.js`. Each validator returns an error message, or null when valid.
abstract final class Validate {
  static bool _empty(String? v) => v == null || v.trim().isEmpty;

  static final _email = RegExp(
      r'''^(([^<>()[\]\\.,;:\s@"]+(\.[^<>()[\]\\.,;:\s@"]+)*)|(".+"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$''');

  static String? email(String? v, {String? empty, String? invalid}) {
    if (_empty(v)) return empty ?? 'Email cannot be empty';
    return _email.hasMatch(v!) ? null : (invalid ?? 'Please enter a valid email');
  }

  static String? mobile(String? v, {String? empty, String? invalid}) {
    if (_empty(v)) return empty ?? 'Mobile number cannot be empty';
    if (v!.trim().length != 10) return invalid ?? 'Please enter a valid mobile number';
    return RegExp(r'^\d+$').hasMatch(v) ? null : (invalid ?? 'Please enter a valid mobile number');
  }

  static String? field(String? v, {String? empty}) => _empty(v) ? (empty ?? 'Field cannot be empty') : null;

  /// validateNumericField: non-empty, non-zero, numeric.
  static String? numeric(String? v, {String? invalid}) {
    final n = num.tryParse((v ?? '').trim());
    return (n == null || n == 0) ? (invalid ?? 'Please enter only numeric value') : null;
  }

  static String? name(String? v, {String? empty, String? invalid}) {
    if (_empty(v)) return empty ?? 'Name cannot be empty';
    return RegExp(r'^[a-zA-Z\s]+$').hasMatch(v!) ? null : (invalid ?? 'Name can only contain alphabets and spaces');
  }

  static String? gst(String? v, {String? empty, String? invalid}) {
    if (_empty(v)) return empty ?? 'Field cannot be empty';
    return RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$').hasMatch(v!) ? null : (invalid ?? 'Please enter a valid GST number');
  }
}
