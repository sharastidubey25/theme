import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../providers.dart';
import 'kit.dart';

/// Bottom navigation from the v2 home design: Home · Bookings · Shop · Account.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [('home', 'Home'), ('wrench', 'Bookings'), ('bag', 'Shop'), ('user', 'Account')];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(isLoggedInProvider);
    final whatsapp = loggedIn ? siteSetting(ref.watch(siteSettingsProvider).value ?? const [], 'whatsapp_number') : null;
    return Scaffold(
      body: shell,
      floatingActionButton: (whatsapp != null && whatsapp.isNotEmpty && shell.currentIndex == 0)
          ? FloatingActionButton(
              heroTag: 'wa',
              backgroundColor: const Color(0xFF25D366),
              shape: const CircleBorder(),
              onPressed: () => launchUrl(Uri.parse('https://api.whatsapp.com/send?phone=$whatsapp'), mode: LaunchMode.externalApplication),
              child: const AppIcon('whatsapp', size: 26, color: Colors.white, stroke: 1.8),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
        padding: EdgeInsets.only(top: 10, left: 8, right: 8, bottom: 8 + MediaQuery.paddingOf(context).bottom),
        child: Row(children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AppIcon(_items[i].$1, size: 22, color: i == shell.currentIndex ? AppColors.orange : AppColors.muted, stroke: i == shell.currentIndex ? 2 : 1.8),
                  const SizedBox(height: 4),
                  Text(_items[i].$2,
                      style: AppText.b(11, color: i == shell.currentIndex ? AppColors.orange : AppColors.muted, w: i == shell.currentIndex ? FontWeight.w600 : FontWeight.w500)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}
