import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';

/// RN Notification (settings): email / WhatsApp / push / call per action type.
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

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Notification settings',
        body: settings == null
            ? (error != null ? ErrorRetry(message: error!, onRetry: _load) : const Loading())
            : ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
                for (final s in settings!) ...[
                  AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(enumNotificationType['${s['notificationActionType'] ?? ''}'] ?? '${s['notificationActionType'] ?? ''}', style: AppText.h(15)),
                      const SizedBox(height: 6),
                      for (final (k, l, ic) in [('emailNotification', 'Emails', 'mail'), ('whatsAppNotification', 'WhatsApp', 'whatsapp'), ('pushNotification', 'Push to your device', 'bell'), ('callNotification', 'Inform via call', 'phone')])
                        Row(children: [
                          AppIcon(ic, size: 18, color: AppColors.ink3),
                          const SizedBox(width: 10),
                          Expanded(child: Text(l, style: AppText.b(13.5, color: AppColors.ink2, w: FontWeight.w500))),
                          Switch(value: '${s[k]}' == '1', onChanged: (v) => _change(s, k, v)),
                        ]),
                    ]),
                  ),
                  const SizedBox(height: 12),
                ],
              ]),
      );
}
