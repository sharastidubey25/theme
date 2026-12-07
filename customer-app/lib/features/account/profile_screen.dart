import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// RN UpdateAccount — profile fields, account type, partner code, avatar.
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

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Personal data',
        footer: FootBar(child: AppButton('Update profile', loading: busy, onTap: _save)),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
          Center(
            child: GestureDetector(
              onTap: avatarBusy ? null : _avatar,
              child: Stack(children: [
                ClipOval(
                  child: u.avatar.isEmpty
                      ? Container(width: 92, height: 92, color: AppColors.orangeSoft, alignment: Alignment.center, child: const AppIcon('user', size: 40, color: AppColors.orange))
                      : NetImg(CdnPath.url(CdnPath.customerAvatar, u.avatar), width: 92, height: 92),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: AppColors.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                    alignment: Alignment.center,
                    child: avatarBusy ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const AppIcon('camera', size: 15, color: Colors.white, stroke: 2),
                  ),
                ),
              ]),
            ),
          ),
          const FieldLabel('Full name'),
          AppField(controller: fullName, icon: 'user', hint: 'Enter your name', error: err['fullName']),
          const FieldLabel('Mobile number'),
          PhoneField(controller: mobile, error: err['mobile']),
          const FieldLabel('Email'),
          AppField(controller: email, icon: 'mail', hint: 'Enter your email address', keyboard: TextInputType.emailAddress, error: err['email']),
          const FieldLabel('Customer type'),
          SelectField<(String, String)>(
            items: const [('individual', 'Individual'), ('firm', 'Firm/Business'), ('government', 'Government Organization')],
            labelOf: (x) => x.$2,
            valueOf: (x) => x.$1,
            value: type,
            search: false,
            hint: 'Select customer type',
            onChanged: (x) => setState(() => type = x.$1),
          ),
          if (type != 'individual') ...[
            const FieldLabel('Firm / organisation name'),
            AppField(controller: firm, icon: 'office', hint: 'Enter your firm/organization name', error: err['firm']),
          ],
          const FieldLabel('Do you have a partner code?'),
          SelectField<(int, String)>(
            items: const [(0, 'No'), (1, 'Yes')],
            labelOf: (x) => x.$2,
            valueOf: (x) => x.$1,
            value: hasPartnerCode,
            search: false,
            onChanged: (x) => setState(() => hasPartnerCode = x.$1),
          ),
          if (hasPartnerCode == 1) ...[
            const FieldLabel('Partner code'),
            AppField(controller: partnerCode, icon: 'tag', hint: 'Enter your partner code', error: err['partner']),
          ],
        ]),
      );
}
