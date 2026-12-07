import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'auth_common.dart';

// ============================================================== 01 · Login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});
  final String? from;
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final mobile = TextEditingController();
  String? mobileError;
  bool busy = false;

  /// Login.handleLogin → doLogin (auth/send-verification-otp).
  Future<void> _submit() async {
    final e = Validate.mobile(mobile.text);
    if (e != null) return setState(() => mobileError = e);
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      final r = await ref.read(apiProvider).sendVerificationOTP(mobile: mobile.text.trim());
      if (!mounted) return;
      setState(() => busy = false);
      if (!r.ok) return setState(() => mobileError = r.message);
      context.push('/otp?mobile=${mobile.text.trim()}${fromQuery(widget.from)}${popQuery(context)}');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _AuthHero(onClose: () => context.canPop() ? context.pop() : context.go('/')),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Login or sign up', style: AppText.h(26, height: 32)),
                        const SizedBox(height: 6),
                        Text("We'll send a one-time code to verify your number.", style: AppText.b(14, color: AppColors.ink3, height: 20)),
                        const FieldLabel('Mobile number', top: 22),
                        PhoneField(controller: mobile, error: mobileError, onChanged: (_) => setState(() => mobileError = null), onSubmitted: (_) => _submit()),
                        const SizedBox(height: 18),
                        AppButton('Get OTP', icon: 'arrow', loading: busy, onTap: _submit),
                        const SizedBox(height: 18),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const AppIcon('lock', size: 13, color: AppColors.green, stroke: 2),
                          const SizedBox(width: 5),
                          Text('Secure login', style: AppText.b(11.5, color: AppColors.ink3)),
                          const SizedBox(width: 16),
                          const AppIcon('shield', size: 13, color: AppColors.green, stroke: 2),
                          const SizedBox(width: 5),
                          Text('No spam calls', style: AppText.b(11.5, color: AppColors.ink3)),
                        ]),
                        const Spacer(),
                        Padding(
                          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom, top: 24),
                          child: Center(
                            child: GestureDetector(
                              onTap: () => context.push('/register?mobile=${mobile.text.trim()}${fromQuery(widget.from)}${popQuery(context)}'),
                              child: Text.rich(TextSpan(style: AppText.b(14, color: AppColors.ink3), children: [
                                const TextSpan(text: 'New to FixPapa? '),
                                TextSpan(text: 'Create account', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w700)),
                              ])),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

/// `.ahero` — soft orange gradient, concentric rings and three floating device cards.
class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      height: 256 + top,
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppColors.orangeSoft, Colors.white])),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final cx = w - 100;
        const cy = 126.0;
        Widget ring(double d) => Positioned(
              left: cx - d / 2,
              top: top + cy - d / 2,
              child: Container(width: d, height: d, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.orange.withValues(alpha: .14)))),
            );
        Widget float(String art, double dx, double dy, double deg) => Positioned(
              left: cx + dx,
              top: top + dy,
              child: Transform.rotate(
                angle: deg * math.pi / 180,
                child: Container(
                  width: 92,
                  height: 80,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x140B1220), blurRadius: 30, offset: Offset(0, 10))]),
                  alignment: Alignment.center,
                  child: DeviceArt(art, width: 70),
                ),
              ),
            );
        return Stack(clipBehavior: Clip.hardEdge, children: [
          ring(180), ring(300), ring(420),
          float('laptop', -76, 48, -6),
          float('printer', 0, 132, 6),
          float('cctv', -94, 152, 4),
          Positioned(left: 24, top: top + 14, child: Image.asset('assets/images/logo.png', height: 26)),
          Positioned(
            left: 24,
            top: top + 60,
            child: Text('Repairs, rentals &\nrefurbished tech', style: AppText.h(15, color: AppColors.ink3, w: FontWeight.w700, height: 20)),
          ),
          Positioned(right: 16, top: top + 4, child: RoundIconButton('x', onTap: onClose, iconSize: 18)),
        ]);
      }),
    );
  }
}
