import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_auth/smart_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/device/device_meta.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// After a successful login: go back to where the user came from (sheet flows pop),
/// otherwise RN behaviour — `navigation.navigate("Home")`.
void _afterLogin(BuildContext context, String? from) {
  final pop = GoRouterState.of(context).uri.queryParameters['pop'] == '1';
  if (pop) {
    // OTP was pushed on top of the screen that asked for login (and maybe Register below it).
    final router = GoRouter.of(context);
    while (router.canPop()) {
      final loc = router.routerDelegate.currentConfiguration.uri.path;
      if (loc != '/otp' && loc != '/register' && loc != '/login') break;
      router.pop();
    }
    return;
  }
  if (from != null && from.isNotEmpty) {
    context.go(Uri.decodeComponent(from));
  } else {
    context.go('/');
  }
}

// ============================================================== 02 · Verify OTP
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.mobile, this.from});
  final String mobile;
  final String? from;
  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final otp = TextEditingController();
  final focus = FocusNode();
  String? otpError;
  bool busy = false;
  int seconds = 30;
  Timer? timer;
  final _smart = SmartAuth.instance;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _listenSms();
  }

  void _startTimer() {
    timer?.cancel();
    setState(() => seconds = 30);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (seconds <= 1) t.cancel();
      if (mounted) setState(() => seconds = math.max(0, seconds - 1));
    });
  }

  /// RN used RNOtpVerify on Android: read the 6-digit code and verify automatically.
  Future<void> _listenSms() async {
    if (!Platform.isAndroid) return;
    try {
      final res = await _smart.getSmsWithUserConsentApi();
      final code = res.data?.code ?? RegExp(r'(\d{6})').firstMatch(res.data?.sms ?? '')?.group(1);
      if (mounted && code != null && code.length == 6) {
        otp.text = code;
        setState(() {});
        _verify();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    timer?.cancel();
    if (Platform.isAndroid) _smart.removeUserConsentApiListener();
    otp.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() => busy = true);
    try {
      final r = await ref.read(apiProvider).sendVerificationOTP(mobile: widget.mobile);
      if (!mounted) return;
      otp.clear();
      setState(() {
        busy = false;
        otpError = r.ok ? null : r.message;
      });
      if (r.ok) {
        _startTimer();
        toast(context, 'A new code has been sent');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      _startTimer();
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  /// OTP.doOTPVerification (auth/otp-verification) → save user → Home.
  Future<void> _verify() async {
    final e = Validate.field(otp.text, empty: 'OTP cannot be blank');
    if (e != null) return setState(() => otpError = e);
    setState(() => busy = true);
    try {
      final m = await DeviceMeta.load();
      final r = await ref.read(apiProvider).verifyOTP(
            mobile: widget.mobile,
            otp: otp.text.trim(),
            deviceIP: m.deviceIP,
            deviceID: m.deviceID,
            deviceType: m.deviceType,
            appVersion: m.appVersion,
          );
      if (!mounted) return;
      if (!r.ok) return setState(() { busy = false; otpError = r.message; });
      await ref.read(sessionProvider.notifier).signIn(r.map);
      if (!mounted) return;
      _afterLogin(context, widget.from);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  String get _pretty => widget.mobile.length == 10 ? '${widget.mobile.substring(0, 5)} ${widget.mobile.substring(5)}' : widget.mobile;

  @override
  Widget build(BuildContext context) {
    final filled = otp.text.length == 6;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 4),
            const BackBtn(),
            const SizedBox(height: 22),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(20)),
              alignment: Alignment.center,
              child: const AppIcon('phone', size: 30, color: AppColors.orange, stroke: 1.7),
            ),
            const SizedBox(height: 20),
            Text('Enter the code', style: AppText.h(26, height: 32)),
            const SizedBox(height: 6),
            Text.rich(TextSpan(style: AppText.b(14, color: AppColors.ink3, height: 20), children: [
              const TextSpan(text: 'Sent by SMS to '),
              TextSpan(text: '+91 $_pretty', style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
              const TextSpan(text: ' · '),
              WidgetSpan(child: LinkText('Edit', size: 14, onTap: () => context.pop())),
            ])),
            const SizedBox(height: 26),
            _OtpBoxes(controller: otp, focus: focus, error: otpError != null, onChanged: (_) => setState(() => otpError = null), onCompleted: (_) => _verify()),
            if (otpError != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(otpError!, style: AppText.b(12.5, color: AppColors.red))),
            const SizedBox(height: 18),
            seconds > 0
                ? Row(children: [
                    const AppIcon('clock', size: 15, color: AppColors.ink3, stroke: 2),
                    const SizedBox(width: 6),
                    Text.rich(TextSpan(style: AppText.b(13.5, color: AppColors.ink3), children: [
                      const TextSpan(text: 'Resend code in '),
                      TextSpan(text: '0:${seconds.toString().padLeft(2, '0')}', style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w700)),
                    ])),
                  ])
                : LinkText("Didn't get it? Resend code", size: 13.5, onTap: busy ? null : _resend),
            const Spacer(),
            AppButton('Verify & continue', loading: busy, onTap: filled ? _verify : null),
            const SizedBox(height: 12),
            Center(
              child: Text.rich(
                TextSpan(style: AppText.b(12, color: AppColors.muted, height: 17), children: [
                  const TextSpan(text: 'By continuing you agree to our '),
                  WidgetSpan(child: LinkText('Terms', size: 12, color: AppColors.ink3, onTap: () => launchUrl(Uri.parse(AppConfig.termsUrl)))),
                  const TextSpan(text: ' & '),
                  WidgetSpan(child: LinkText('Privacy Policy', size: 12, color: AppColors.ink3, onTap: () => launchUrl(Uri.parse(AppConfig.privacyUrl)))),
                ]),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }
}

class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focus, required this.onChanged, required this.onCompleted, this.error = false});
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged, onCompleted;
  final bool error;
  @override
  Widget build(BuildContext context) => Stack(children: [
        // invisible field that owns the keyboard / paste / autofill
        Opacity(
          opacity: 0,
          child: SizedBox(
            height: 56,
            child: TextField(
              controller: controller,
              focusNode: focus,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              onChanged: (v) {
                onChanged(v);
                if (v.length == 6) onCompleted(v);
              },
            ),
          ),
        ),
        GestureDetector(
          onTap: () => focus.requestFocus(),
          child: ListenableBuilder(
            listenable: Listenable.merge([controller, focus]),
            builder: (context, _) {
              final t = controller.text;
              return Row(children: [
                for (var i = 0; i < 6; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 56,
                      constraints: const BoxConstraints(maxWidth: 52),
                      decoration: BoxDecoration(
                        color: i < t.length ? AppColors.bg2 : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: error ? AppColors.red : (i == t.length && focus.hasFocus ? AppColors.orange : (i < t.length ? AppColors.bg2 : AppColors.line)),
                          width: 1.5,
                        ),
                        boxShadow: i == t.length && focus.hasFocus ? const [BoxShadow(color: AppColors.orangeRing, spreadRadius: 4)] : null,
                      ),
                      alignment: Alignment.center,
                      child: i < t.length
                          ? Text(t[i], style: AppText.h(22))
                          : (i == t.length && focus.hasFocus ? Container(width: 2, height: 20, color: AppColors.orange) : null),
                    ),
                  ),
                ],
              ]);
            },
          ),
        ),
      ]);
}
