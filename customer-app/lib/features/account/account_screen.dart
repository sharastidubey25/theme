import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';

/// RN Account menu (same items and visibility rules) — design-html/20-account.html (generator: _generators/gen_account.py).
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(sessionProvider.notifier).refresh());
  }

  Future<void> _logout() async {
    if (!await confirm(context, message: 'Are you sure you want to logout?')) return;
    await ref.read(sessionProvider.notifier).logout();
    if (mounted) context.go('/');
  }

  Future<void> _deleteRequest() async {
    if (!await confirm(context, message: 'Account deletion requested?', danger: true)) return;
    if (mounted) {
      showAlert(context, title: 'Account deletion requested', message: 'We have received your request. Within 2-3 working days, we will remove your account');
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(sessionProvider);
    if (u == null) {
      return const SignedOutView(icon: 'user', title: 'Your FixPapa account', message: 'Log in to manage bookings, orders, addresses and your wallet.', from: '/account');
    }
    final firmAdmin = !u.isIndividual && !u.isSubCustomer;
    String web(String url, String title) => '/web?url=${Uri.encodeComponent(url)}&title=${Uri.encodeComponent(title)}';
    final shortcuts = <(String, String, VoidCallback)>[
      ('wrench', 'My repairs', () => context.go('/bookings')),
      ('bag', 'Orders', () => context.push('/orders')),
      ('heart', 'Wishlist', () => context.push('/wishlist')),
      ('wallet', 'Wallet', () => context.push('/wallet')),
    ];
    final groups = <(String, List<(String, String, VoidCallback)>)>[
      ('MY PROFILE', [
        ('user', 'Personal details', () => context.push('/profile')),
        ('pin', 'Saved addresses', () => context.push('/addresses')),
        if (firmAdmin) ('office', 'Firm branches', () => context.push('/branches')),
        ('bell', 'Notifications', () => context.push('/notifications')),
      ]),
      ('HELP & LEGAL', [
        ('headset', 'Contact us', () => context.push(web(AppConfig.contactUrl, 'Contact us'))),
        ('doc', 'Terms & conditions', () => context.push(web(AppConfig.termsUrl, 'Terms & conditions'))),
        ('lock', 'Privacy policy', () => context.push(web(AppConfig.privacyUrl, 'Privacy policy'))),
      ]),
    ];
    final sub = ['+91 ${u.mobile}', if (u.firmName.isNotEmpty) u.firmName].join(' · ');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: RefreshIndicator(
          color: AppColors.orange,
          onRefresh: () => ref.read(sessionProvider.notifier).refresh(),
          child: ListView(padding: EdgeInsets.zero, children: [
            // orange header: title + profile + Edit
            Container(
              padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Account', style: AppText.h(22, color: Colors.white, height: 27)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => context.push('/profile'),
                  child: Row(children: [
                    ClipOval(
                      child: u.avatar.isEmpty
                          ? Container(
                              width: 52,
                              height: 52,
                              color: Colors.white,
                              alignment: Alignment.center,
                              child: Text(u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(), style: AppText.h(20, color: AppColors.orange)),
                            )
                          : NetImg(CdnPath.url(CdnPath.customerAvatar, u.avatar), width: 52, height: 52),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(u.fullName.isEmpty ? 'FixPapa customer' : u.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(17, color: Colors.white)),
                        const SizedBox(height: 2),
                        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: .4)),
                      ),
                      child: Text('Edit', style: AppText.b(12.5, color: Colors.white, w: FontWeight.w600)),
                    ),
                  ]),
                ),
              ]),
            ),
            // shortcuts
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: AppColors.line))),
              child: Row(children: [
                for (final (icon, label, onTap) in shortcuts)
                  Expanded(
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(children: [
                          AppIcon(icon, size: 22, color: AppColors.ink3),
                          const SizedBox(height: 6),
                          Text(label, style: AppText.b(12, color: AppColors.ink2, w: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
            for (final (title, rows) in groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Text(title, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6)),
              ),
              Container(
                decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                child: Column(children: [
                  for (var i = 0; i < rows.length; i++) _MenuRow(icon: rows[i].$1, label: rows[i].$2, onTap: rows[i].$3, divider: i > 0),
                ]),
              ),
            ],
            const SizedBox(height: 20),
            Material(
              color: Colors.white,
              child: InkWell(
                onTap: _logout,
                child: Container(
                  height: 52,
                  decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const AppIcon('logout', size: 18, color: AppColors.red, stroke: 2),
                    const SizedBox(width: 8),
                    Text('Log out', style: AppText.b(14, color: AppColors.red, w: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(child: LinkText('Request account deletion', color: AppColors.muted, size: 12, onTap: _deleteRequest)),
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }
}

/// Plain menu row: grey icon, label, light chevron; divider starts after the icon.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, required this.onTap, this.divider = true});
  final String icon, label;
  final VoidCallback onTap;
  final bool divider;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(children: [
            const SizedBox(width: 16),
            AppIcon(icon, size: 19, color: AppColors.ink3),
            const SizedBox(width: 14),
            Expanded(
              child: Container(
                height: 52,
                padding: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
                child: Row(children: [
                  Expanded(child: Text(label, style: AppText.b(14, color: AppColors.ink))),
                  const AppIcon('right', size: 16, color: AppColors.line2, stroke: 2.2),
                ]),
              ),
            ),
          ]),
        ),
      );
}
