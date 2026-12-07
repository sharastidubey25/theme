import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/device/device_meta.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'auth_common.dart';

// ============================================================== 03 · Create account
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.from, this.mobile});
  final String? from, mobile;
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final fullName = TextEditingController();
  late final mobile = TextEditingController(text: widget.mobile ?? '');
  final email = TextEditingController();
  final firmName = TextEditingController();
  final partnerCode = TextEditingController();
  String accountType = 'individual';
  final err = <String, String?>{};
  bool busy = false;

  /// Register.handleRegistration — same rules as RN (email is required there).
  Future<void> _submit() async {
    err
      ..clear()
      ..['mobile'] = Validate.mobile(mobile.text, empty: 'Please enter your mobile number')
      ..['fullName'] = Validate.field(fullName.text, empty: 'Please enter your name')
      ..['email'] = Validate.email(email.text, empty: 'Please enter your email')
      ..['firmName'] = accountType == 'firm' ? Validate.field(firmName.text, empty: 'Please enter your firm name') : null;
    err.removeWhere((_, v) => v == null);
    setState(() {});
    if (err.isNotEmpty) return;
    setState(() => busy = true);
    try {
      final m = await DeviceMeta.load();
      final r = await ref.read(apiProvider).login(
            mobile: mobile.text.trim(),
            fullName: fullName.text.trim(),
            email: email.text.trim(),
            firmName: firmName.text.trim(),
            partnerCode: partnerCode.text.trim(),
            customerAccountType: accountType,
            deviceIP: m.deviceIP,
            deviceID: m.deviceID,
            deviceToken: null,
            deviceType: m.deviceType,
            appVersion: m.appVersion,
          );
      if (!mounted) return;
      setState(() => busy = false);
      if (!r.ok) return setState(() => err['mobile'] = r.message);
      context.push('/otp?mobile=${mobile.text.trim()}${fromQuery(widget.from)}${popQuery(context)}');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  Widget _seg(String id, String label, String icon) {
    final on = accountType == id;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() { accountType = id; err.remove('firmName'); }),
        child: Container(
          height: 74,
          decoration: BoxDecoration(
            color: on ? AppColors.orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? AppColors.orange : AppColors.line, width: 1.5),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AppIcon(icon, size: 22, color: on ? AppColors.orange : AppColors.ink3, stroke: 1.7),
            const SizedBox(height: 6),
            Text(label, style: AppText.b(12.5, color: on ? AppColors.orange : AppColors.ink2, w: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const BackBtn(),
              const SizedBox(height: 18),
              Text('Create your account', style: AppText.h(26, height: 32)),
              const SizedBox(height: 6),
              Text('Takes 30 seconds. Book repairs and track them in one place.', style: AppText.b(14, color: AppColors.ink3, height: 20)),
              const FieldLabel('I am', top: 22),
              Row(children: [
                _seg('individual', 'Individual', 'user'),
                const SizedBox(width: 8),
                _seg('firm', 'Business', 'office'),
                const SizedBox(width: 8),
                _seg('government', 'Government', 'bank'),
              ]),
              const FieldLabel('Full name'),
              AppField(controller: fullName, icon: 'user', hint: 'Enter your name', error: err['fullName'], capitalization: TextCapitalization.words, onChanged: (_) => setState(() => err.remove('fullName'))),
              const FieldLabel('Mobile number'),
              PhoneField(
                controller: mobile,
                error: err['mobile'],
                onChanged: (_) => setState(() => err.remove('mobile')),
                suffix: Validate.mobile(mobile.text) == null ? const AppIcon('check', size: 18, color: AppColors.green, stroke: 2.4) : null,
              ),
              const FieldLabel('Email'),
              AppField(controller: email, icon: 'mail', hint: 'you@example.com', keyboard: TextInputType.emailAddress, error: err['email'], onChanged: (_) => setState(() => err.remove('email'))),
              if (accountType != 'individual') ...[
                FieldLabel(accountType == 'firm' ? 'Firm / business name' : 'Organisation name', optional: accountType != 'firm'),
                AppField(controller: firmName, icon: 'office', hint: 'Enter your firm/organization name', error: err['firmName'], onChanged: (_) => setState(() => err.remove('firmName'))),
              ],
              const FieldLabel('Partner code', optional: true),
              AppField(controller: partnerCode, icon: 'tag', hint: 'Enter your partner code'),
              const SizedBox(height: 24),
              AppButton('Create account', loading: busy, onTap: _submit),
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/login'),
                  child: Text.rich(TextSpan(style: AppText.b(14, color: AppColors.ink3), children: [
                    const TextSpan(text: 'Already have an account? '),
                    TextSpan(text: 'Log in', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w700)),
                  ])),
                ),
              ),
            ]),
          ),
        ),
      );
}
