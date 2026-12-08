import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// RN Notification (settings): email / WhatsApp / push / call per action type.
/// Design: design-html/28-notifications.html (generator: _generators/gen_notifications.py).
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  ConsumerState<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  List<Map<String, dynamic>>? settings;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(apiProvider).getNotificationSetting();
      if (!mounted) return;
      setState(() {
        error = null;
        settings = [
          for (final i in r.list)
            {
              'notificationActionTypeID': i['notification_action_type_id'],
              'notificationActionType': i['notification_action_types'],
              'emailNotification': i['email_notification'],
              'pushNotification': i['push_notification'],
              'whatsAppNotification': i['whatsApp_notification'],
              'callNotification': i['call_notification'],
            }
        ];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  /// NotificationSetting.changeSetting → update-notifications-settings with the full list.
  Future<void> _change(Map<String, dynamic> item, String key, bool v) async {
    setState(() => item[key] = v ? 1 : 0);
    try {
      await ref.read(apiProvider).updateNotificationSetting(settings!);
      await _load();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  static const _channels = [
    ('emailNotification', 'Email', 'mail'),
    ('whatsAppNotification', 'WhatsApp', 'whatsapp'),
    ('pushNotification', 'Push notifications', 'bell'),
    ('callNotification', 'Phone call', 'phone'),
  ];

  /// One-line note under each action type label.
  static const _notes = {
    'OrderUpdates': 'Delivery, repair and payment updates',
    'newProductAvailable': 'When new or refurbished devices arrive',
    'DiscountSell': 'Offers and sale alerts',
  };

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
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Notifications', style: AppText.h(22, color: Colors.white, height: 27)),
                    Text('Choose how we reach you', style: AppText.b(12.5, color: Colors.white.withValues(alpha: .88))),
                  ]),
                ),
              ]),
            ),
            Expanded(
              child: settings == null
                  ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading())
                  : RefreshIndicator(
                      color: AppColors.orange,
                      onRefresh: _load,
                      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.only(bottom: 24), children: [
                        if (settings!.isEmpty) const SizedBox(height: 300, child: EmptyState(icon: 'bell', title: 'Nothing to set up yet')),
                        for (final s in settings!) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                            child: Text(
                              (enumNotificationType['${s['notificationActionType'] ?? ''}'] ?? '${s['notificationActionType'] ?? ''}').toUpperCase(),
                              style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w700).copyWith(letterSpacing: .6),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                            child: Text(_notes['${s['notificationActionType'] ?? ''}'] ?? '', style: AppText.b(12, color: AppColors.muted)),
                          ),
                          Container(
                            decoration: const BoxDecoration(color: Colors.white, border: Border.symmetric(horizontal: BorderSide(color: AppColors.line))),
                            child: Column(children: [
                              for (final (n, (k, l, icon)) in _channels.indexed)
                                InkWell(
                                  onTap: () => _change(s, k, '${s[k]}' != '1'),
                                  child: SizedBox(
                                    height: 50,
                                    child: Row(children: [
                                      const SizedBox(width: 16),
                                      AppIcon(icon, size: 19, color: AppColors.ink3),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Container(
                                          height: 50,
                                          padding: const EdgeInsets.only(right: 10),
                                          decoration: BoxDecoration(border: n > 0 ? const Border(top: BorderSide(color: AppColors.line)) : null),
                                          child: Row(children: [
                                            Expanded(child: Text(l, style: AppText.b(14, color: AppColors.ink))),
                                            Switch(
                                              value: '${s[k]}' == '1',
                                              activeThumbColor: Colors.white,
                                              activeTrackColor: AppColors.orange,
                                              inactiveThumbColor: Colors.white,
                                              inactiveTrackColor: AppColors.line2,
                                              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                                              onChanged: (v) => _change(s, k, v),
                                            ),
                                          ]),
                                        ),
                                      ),
                                    ]),
                                  ),
                                ),
                            ]),
                          ),
                        ],
                      ]),
                    ),
            ),
          ]),
        ),
      );
}
