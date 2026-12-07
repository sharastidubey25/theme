import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';

/// RN Account menu (same items and visibility rules).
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
    final groups = <(String, List<(String, String, VoidCallback)>)>[
      ('Activity', [
        ('wrench', 'Service tickets', () => context.go('/bookings')),
        ('bag', 'Orders', () => context.push('/orders')),
        ('heart', 'Wishlist', () => context.push('/wishlist')),
        ('wallet', 'Wallet', () => context.push('/wallet')),
      ]),
      ('Profile', [
        ('user', 'Personal data', () => context.push('/profile')),
        ('pin', 'Addresses', () => context.push('/addresses')),
        if (firmAdmin) ('office', 'Firm branches', () => context.push('/branches')),
        ('bell', 'Notification settings', () => context.push('/notifications')),
      ]),
      ('Help', [
        ('headset', 'Contact us', () => context.push('/web?url=${Uri.encodeComponent(AppConfig.contactUrl)}&title=Contact%20us')),
        ('doc', 'Terms & conditions', () => context.push('/web?url=${Uri.encodeComponent(AppConfig.termsUrl)}&title=Terms%20%26%20conditions')),
        ('lock', 'Privacy policy', () => context.push('/web?url=${Uri.encodeComponent(AppConfig.privacyUrl)}&title=Privacy%20policy')),
      ]),
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(sessionProvider.notifier).refresh(),
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
            Text('Account', style: AppText.h(24)),
            const SizedBox(height: 16),
            AppCard(
              color: AppColors.orangeSoft,
              border: AppColors.orangeSoft,
              onTap: () => context.push('/profile'),
              child: Row(children: [
                ClipOval(
                  child: u.avatar.isEmpty
                      ? Container(width: 56, height: 56, color: Colors.white, alignment: Alignment.center, child: Text(u.fullName.isEmpty ? '?' : u.fullName[0].toUpperCase(), style: AppText.h(22, color: AppColors.orange)))
                      : NetImg(CdnPath.url(CdnPath.customerAvatar, u.avatar), width: 56, height: 56),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.fullName.isEmpty ? 'FixPapa customer' : u.fullName, style: AppText.h(17)),
                    const SizedBox(height: 2),
                    Text('+91 ${u.mobile}', style: AppText.b(13, color: AppColors.ink3)),
                    if (u.firmName.isNotEmpty) Text(u.firmName, style: AppText.b(12.5, color: AppColors.ink3)),
                  ]),
                ),
                const AppIcon('edit', size: 18, color: AppColors.orange),
              ]),
            ),
            for (final (title, rows) in groups) ...[
              Padding(padding: const EdgeInsets.only(top: 22, bottom: 8), child: Text(title.toUpperCase(), style: AppText.b(12, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .5))),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (var i = 0; i < rows.length; i++) _MenuRow(icon: rows[i].$1, label: rows[i].$2, onTap: rows[i].$3, divider: i > 0),
                ]),
              ),
            ],
            const SizedBox(height: 22),
            AppButton('Logout', kind: BtnKind.outline, leading: 'logout', height: 50, onTap: _logout),
            const SizedBox(height: 10),
            Center(child: LinkText('Request account deletion', color: AppColors.red, size: 12.5, onTap: _deleteRequest)),
          ]),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, required this.onTap, this.divider = true});
  final String icon, label;
  final VoidCallback onTap;
  final bool divider;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(10)),
              alignment: Alignment.center,
              child: AppIcon(icon, size: 17, color: AppColors.ink2),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600))),
            const AppIcon('right', size: 16, color: AppColors.muted, stroke: 2.2),
          ]),
        ),
      );
}
