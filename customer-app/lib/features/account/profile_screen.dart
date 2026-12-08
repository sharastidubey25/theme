import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// RN UpdateAccount — profile fields, account type, partner code, avatar. Design: design-html/25-profile.html (generator: _generators/gen_profile.py).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late User u = ref.read(sessionProvider)!;
  late final fullName = TextEditingController(text: u.fullName);
  late final mobile = TextEditingController(text: u.mobile);
  late final email = TextEditingController(text: u.email);
  late final firm = TextEditingController(text: u.firmName);
  late final partnerCode = TextEditingController(text: '${u['partner_code'] ?? ''}');
  late String type = u.accountType;
  late int hasPartnerCode = int.tryParse('${u['has_partner_code'] ?? 0}') ?? 0;
  final err = <String, String?>{};
  bool busy = false, avatarBusy = false;

  void _fill(User x) {
    u = x;
    fullName.text = x.fullName;
    mobile.text = x.mobile;
    email.text = x.email;
    firm.text = x.firmName;
    partnerCode.text = '${x['partner_code'] ?? ''}';
    type = x.accountType;
    hasPartnerCode = int.tryParse('${x['has_partner_code'] ?? 0}') ?? 0;
  }

  Future<void> _save() async {
    err
      ..clear()
      ..['mobile'] = Validate.mobile(mobile.text, empty: 'Please enter your mobile number')
      ..['fullName'] = Validate.field(fullName.text, empty: 'Please enter your name')
      ..['email'] = Validate.email(email.text, empty: 'Please enter your email')
      ..['firm'] = type == 'firm' ? Validate.field(firm.text, empty: 'Please enter your firm name') : null
      ..['partner'] = hasPartnerCode == 1 ? Validate.field(partnerCode.text, empty: 'Please enter your partner code') : null;
    err.removeWhere((_, v) => v == null);
    setState(() {});
    if (err.isNotEmpty) return;
    setState(() => busy = true);
    try {
      await ref.read(apiProvider).updateCustomerProfile(
            fullName: fullName.text.trim(),
            firmName: firm.text.trim(),
            mobile: mobile.text.trim(),
            email: email.text.trim(),
            hasPartnerCode: hasPartnerCode,
            partnerCode: partnerCode.text.trim(),
            customerAccountType: type,
          );
      await ref.read(sessionProvider.notifier).refresh();
      if (!mounted) return;
      setState(() => _fill(ref.read(sessionProvider)!));
      toast(context, 'Profile updated');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _avatar() async {
    final path = await pickPhoto(context, title: 'Profile photo', sub: 'Take a new photo or choose one from your gallery.');
    if (path == null || !mounted) return;
    setState(() => avatarBusy = true);
    try {
      await ref.read(apiProvider).updateCustomerAvatar(path);
      await ref.read(sessionProvider.notifier).refresh();
      if (mounted) setState(() => u = ref.read(sessionProvider)!);
    } on ApiException catch (e) {
      if (mounted) showAlert(context, title: 'Oops!', message: e.message);
    }
    if (mounted) setState(() => avatarBusy = false);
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

  /// Borderless input row: small grey label above the value, red error under it.
  Widget _field(String label, TextEditingController c, {String? error, String hint = '', String? prefix, TextInputType? keyboard, List<TextInputFormatter>? formatters, TextCapitalization caps = TextCapitalization.none}) =>
      Padding(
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
                cursorColor: AppColors.orange,
                onChanged: (_) {
                  if (error != null) setState(() => err.removeWhere((_, v) => v == error));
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

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.bg2,
          body: Column(children: [
            Container(
              width: double.infinity,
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
                Text('Personal details', style: AppText.h(22, color: Colors.white, height: 27)),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                // avatar
                Container(
                  padding: const EdgeInsets.fromLTRB(0, 20, 0, 16),
                  decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
                  child: GestureDetector(
                    onTap: avatarBusy ? null : _avatar,
                    behavior: HitTestBehavior.opaque,
                    child: Column(children: [
                      Stack(clipBehavior: Clip.none, children: [
                        ClipOval(
                          child: u.avatar.isEmpty
                              ? Container(
                                  width: 80,
                                  height: 80,
                                  color: AppColors.bg2,
                                  alignment: Alignment.center,
                                  child: Text(u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(), style: AppText.h(30, color: AppColors.ink3)),
                                )
                              : NetImg(CdnPath.url(CdnPath.customerAvatar, u.avatar), width: 80, height: 80),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: AppColors.ink, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                            child: avatarBusy
                                ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const AppIcon('camera', size: 14, color: Colors.white, stroke: 2),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Text('Change photo', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                    ]),
                  ),
                ),
                _label('YOUR DETAILS'),
                _block([
                  _field('Full name', fullName, error: err['fullName'], hint: 'Enter your name', caps: TextCapitalization.words),
                  _field('Mobile number', mobile,
                      error: err['mobile'],
                      hint: '10-digit mobile number',
                      prefix: '+91',
                      keyboard: TextInputType.phone,
                      formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]),
                  _field('Email', email, error: err['email'], hint: 'Enter your email address', keyboard: TextInputType.emailAddress),
                ]),
                _label('ACCOUNT TYPE'),
                _block([
                  for (final (k, l) in const [('individual', 'Individual'), ('firm', 'Firm / business'), ('government', 'Government organisation')])
                    InkWell(
                      onTap: () => setState(() => type = k),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
                        child: Row(children: [
                          Expanded(child: Text(l, style: AppText.b(14, color: AppColors.ink))),
                          _Radio(on: type == k),
                        ]),
                      ),
                    ),
                  if (type != 'individual') _field('Firm / organisation name', firm, error: err['firm'], hint: 'Enter your firm or organisation name', caps: TextCapitalization.words),
                ]),
                _label('PARTNER CODE'),
                _block([
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 10, 10, 10),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('I have a partner code', style: AppText.b(14, color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text('From a FixPapa partner or dealer', style: AppText.b(12, color: AppColors.muted)),
                        ]),
                      ),
                      Switch(
                        value: hasPartnerCode == 1,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.orange,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: AppColors.line2,
                        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                        onChanged: (v) => setState(() => hasPartnerCode = v ? 1 : 0),
                      ),
                    ]),
                  ),
                  if (hasPartnerCode == 1) _field('Partner code', partnerCode, error: err['partner'], hint: 'Enter your partner code', caps: TextCapitalization.characters),
                ]),
              ]),
            ),
            FootBar(child: AppButton('Save changes', loading: busy, onTap: _save)),
          ]),
        ),
      );
}

class _Radio extends StatelessWidget {
  const _Radio({required this.on});
  final bool on;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? AppColors.orange : AppColors.line2, width: 1.5)),
        child: on ? Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle)) : null,
      );
}
