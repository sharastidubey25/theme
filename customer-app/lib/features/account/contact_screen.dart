import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/providers.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// Contact us: call / WhatsApp / email / office (master/site-settings) + message form (master/submit-contact-query),
/// the same details and form as fixpapa.com/contact-us.
/// Design: design-html/34-contact-us.html (generator: _generators/gen_contact.py).
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});
  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  late final User? _u = ref.read(sessionProvider);
  late final name = TextEditingController(text: _u?.fullName ?? '');
  late final mobile = TextEditingController(text: _u?.mobile ?? '');
  late final email = TextEditingController(text: _u?.email ?? '');
  final message = TextEditingController();
  final err = <String, String?>{};
  bool busy = false;

  @override
  void dispose() {
    for (final c in [name, mobile, email, message]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _digits(String v) => v.replaceAll(RegExp(r'\D'), '');

  /// '+918696544448' → '+91 86965 44448'
  static String _pretty(String v) {
    final d = _digits(v);
    if (d.length < 10) return v;
    final n = d.substring(d.length - 10);
    return '+91 ${n.substring(0, 5)} ${n.substring(5)}';
  }

  Future<void> _open(String uri) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) toast(context, 'No app found to open this', error: true);
  }

  Future<void> _send() async {
    err
      ..clear()
      ..['name'] = Validate.name(name.text, empty: 'Please enter your name', invalid: 'Please enter a valid name')
      ..['mobile'] = Validate.mobile(mobile.text, empty: 'Please enter your mobile number')
      ..['email'] = Validate.email(email.text.trim(), empty: 'Please enter your email')
      ..['message'] = Validate.field(message.text, empty: 'Please enter your message');
    err.removeWhere((_, v) => v == null);
    setState(() {});
    if (err.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).submitContactQuery(name: name.text.trim(), email: email.text.trim(), mobile: mobile.text.trim(), message: message.text.trim());
      if (!mounted) return;
      message.clear();
      showAlert(context, title: 'Message sent', message: 'Your request has been submitted successfully', success: true);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Text(t, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
      );

  Widget _block(List<Widget> rows) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
        child: Column(children: [
          for (final (i, r) in rows.indexed)
            Container(
              margin: const EdgeInsets.only(left: 16),
              decoration: BoxDecoration(border: i > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
              child: r,
            ),
        ]),
      );

  /// Grey icon, small label above the value, orange action text.
  Widget _row(String icon, String label, String value, {String? action, VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 11, 16, 12),
          child: Row(children: [
            AppIcon(icon, size: 19, color: AppColors.ink3),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: AppText.b(11.5, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(value, style: AppText.b(14, color: AppColors.ink, height: 20)),
              ]),
            ),
            if (action != null) ...[const SizedBox(width: 12), Text(action, style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700))],
          ]),
        ),
      );

  /// Borderless input row, same as Personal details.
  Widget _field(String key, String label, TextEditingController c, {String hint = '', String? prefix, TextInputType? keyboard, List<TextInputFormatter>? formatters, TextCapitalization caps = TextCapitalization.none, int lines = 1}) {
    final error = err[key];
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 16, 11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppText.b(11.5, color: AppColors.muted)),
        const SizedBox(height: 3),
        Row(children: [
          if (prefix != null) ...[Text(prefix, style: AppText.b(15, color: AppColors.ink3)), const SizedBox(width: 8)],
          Expanded(
            child: TextField(
              controller: c,
              keyboardType: keyboard,
              inputFormatters: formatters,
              textCapitalization: caps,
              minLines: lines,
              maxLines: lines == 1 ? 1 : 8,
              cursorColor: AppColors.orange,
              onChanged: (_) {
                if (error != null) setState(() => err.remove(key));
              },
              style: AppText.b(15, color: AppColors.ink),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.b(15, color: AppColors.line2),
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
            ),
          ),
        ]),
        if (error != null) ...[const SizedBox(height: 3), Text(error, style: AppText.b(11.5, color: AppColors.red))],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(siteSettingsProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    // fallbacks = the values on the website, used while settings load or if a key is missing
    String get(String key, String fallback) {
      final v = (siteSetting(s, key) ?? '').trim();
      return v.isEmpty ? fallback : v;
    }

    final care = get('customer_care_number', '+918696544448');
    final tech = get('support_contact_number', '+919588841806');
    final whatsapp = get('whatsapp_number', '+919799044449');
    final mail = get('support_email', 'support@fixpapa.in');
    final office = get('company_address', 'E-262, Jyoti Nagar, Near Water Tank, Jaipur, Rajasthan-302005');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 18),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: Row(children: [
              GestureDetector(
                onTap: () => context.canPop() ? context.pop() : context.go('/account'),
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Contact us', style: AppText.h(22, color: Colors.white, height: 27)),
                  Text('Call, WhatsApp or send a message', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                ]),
              ),
            ]),
          ),
          Expanded(
            child: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
              _label('CALL OR WRITE'),
              _block([
                _row('phone', 'Customer care', _pretty(care), action: 'Call', onTap: () => _open('tel:+91${_last10(care)}')),
                _row('headset', 'Technical support · Hindi & English', _pretty(tech), action: 'Call', onTap: () => _open('tel:+91${_last10(tech)}')),
                _row('whatsapp', 'WhatsApp', _pretty(whatsapp), action: 'Chat', onTap: () => _open('https://api.whatsapp.com/send?phone=91${_last10(whatsapp)}')),
                _row('mail', 'Email', mail, action: 'Email', onTap: () => _open('mailto:$mail')),
              ]),
              _label('OFFICE'),
              _block([
                _row('pin', 'FixPapa Technologies Pvt Ltd', office,
                    action: 'Directions', onTap: () => _open('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('FixPapa, $office')}')),
                _row('clock', 'Working hours', 'Mon – Sat, 9:30 AM – 7:30 PM\nSunday closed'),
              ]),
              _label('SEND US A MESSAGE'),
              _block([
                _field('name', 'Full name', name, hint: 'Enter your name', caps: TextCapitalization.words),
                _field('mobile', 'Mobile number', mobile,
                    hint: '10-digit mobile number',
                    prefix: '+91',
                    keyboard: TextInputType.phone,
                    formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]),
                _field('email', 'Email', email, hint: 'Enter your email address', keyboard: TextInputType.emailAddress),
                _field('message', 'Message', message, hint: 'Write your message', caps: TextCapitalization.sentences, keyboard: TextInputType.multiline, lines: 4),
              ]),
              Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: AppButton('Send message', loading: busy, onTap: _send)),
            ]),
          ),
        ]),
      ),
    );
  }

  static String _last10(String v) {
    final d = _digits(v);
    return d.length > 10 ? d.substring(d.length - 10) : d;
  }
}
