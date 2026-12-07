import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import 'feedback.dart';
import 'kit.dart';

/// Returns true when the user is (now) logged in. Shows the design's "Log in to book" sheet otherwise
/// (RN: "Login required — Please login/register first to continue").
Future<bool> ensureLoggedIn(BuildContext context, WidgetRef ref, {String title = 'Login required', String sub = 'Please login/register first to continue.'}) async {
  if (ref.read(isLoggedInProvider)) return true;
  final from = GoRouterState.of(context).uri.toString();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (_) => _LoginSheet(title: title, sub: sub, from: from),
  );
  return ref.read(isLoggedInProvider);
}

class _LoginSheet extends ConsumerStatefulWidget {
  const _LoginSheet({required this.title, required this.sub, required this.from});
  final String title, sub, from;
  @override
  ConsumerState<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends ConsumerState<_LoginSheet> {
  final mobile = TextEditingController();
  String? err;
  bool busy = false;

  Future<void> _send() async {
    final e = Validate.mobile(mobile.text);
    if (e != null) return setState(() => err = e);
    setState(() => busy = true);
    try {
      final r = await ref.read(apiProvider).sendVerificationOTP(mobile: mobile.text.trim());
      if (!mounted) return;
      if (!r.ok) return setState(() { busy = false; err = r.message; });
      final router = GoRouter.of(context);
      Navigator.pop(context);
      await router.push('/otp?mobile=${mobile.text.trim()}&from=${Uri.encodeComponent(widget.from)}&pop=1');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showAlert(context, title: 'Oops!', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(child: SheetHandle()),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(16)),
            alignment: Alignment.center,
            child: const AppIcon('phone', size: 24, color: AppColors.orange),
          ),
          const SizedBox(height: 14),
          Text(widget.title, style: AppText.h(20)),
          const SizedBox(height: 4),
          Text(widget.sub, style: AppText.b(13.5, color: AppColors.ink3)),
          const FieldLabel('Mobile number'),
          PhoneField(controller: mobile, error: err, autofocus: true, onChanged: (_) => setState(() => err = null), onSubmitted: (_) => _send()),
          const SizedBox(height: 18),
          AppButton('Get OTP', icon: 'arrow', loading: busy, onTap: _send),
          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push('/register?from=${Uri.encodeComponent(widget.from)}&pop=1');
              },
              child: Text.rich(TextSpan(style: AppText.b(14, color: AppColors.ink3), children: [
                const TextSpan(text: 'New to FixPapa? '),
                TextSpan(text: 'Create account', style: AppText.b(14, color: AppColors.orange, w: FontWeight.w700)),
              ])),
            ),
          ),
        ]),
      );
}

/// Tab placeholder for signed-out users (Bookings / Account).
class SignedOutView extends StatelessWidget {
  const SignedOutView({super.key, required this.title, required this.message, this.icon = 'user', required this.from});
  final String title, message, icon, from;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: EmptyState(
          icon: icon,
          title: title,
          message: message,
          action: 'Log in or sign up',
          onAction: () => context.push('/login?from=${Uri.encodeComponent(from)}'),
        ),
      );
}
