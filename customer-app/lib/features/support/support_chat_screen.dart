import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api.dart';
import '../../core/network/api_client.dart';
import '../../core/session/session.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/enums.dart';
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../bookings/booking_detail_screen.dart' show Stars;
import 'support_common.dart';

// ============================================================== Chat
/// RN TechnicalSupportChat PROBLEM_CATEGORIES.
const _problems = <String, List<String>>{
  'laptop': ['Won’t turn on', 'Slow performance', 'OS/Software error', 'No display / boot issues', 'Wi-Fi or Network problem', 'Battery not charging or draining fast', 'Overheating', 'Keyboard or touchpad not working', 'Screen cracked or flickering', 'Motherboard or hardware issue', 'Others'],
  'desktop': ['Won’t turn on', 'Slow performance', 'OS/Software error', 'No display / boot issues', 'Wi-Fi or Network problem', 'Mouse/keyboard not working', 'Power supply issues', 'Overheating', 'Motherboard or hardware issue', 'Others'],
  'server': ['Won’t turn on', 'Slow performance', 'OS/Software error', 'Boot failure', 'Network or connectivity issues', 'Disk/RAID failure', 'Power supply problems', 'Overheating', 'Motherboard or hardware issue', 'Others'],
  'printer': ['Not printing / paper jam', 'Driver/software error', 'Ink/toner issue', 'Power or connection issue', 'Print alignment or quality issue', 'Scanner not working', 'Fuser or roller problems', 'Others'],
  'cctv': ['No video / blurred feed', 'DVR/NVR not recording', 'Night vision issue', 'Network/remote access problem', 'Power supply or adapter issues', 'Storage/Disk full or failed', 'Camera alignment or angle issue', 'Others'],
};

class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key, required this.args});
  final ChatArgs args;
  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  Map<String, dynamic> chat = {};
  List<Map<String, dynamic>> history = [];
  bool loading = true, sending = false;
  int secondsLeft = 0;
  Timer? detailTimer, historyTimer, clock;
  final msg = TextEditingController();
  String category = '', problem = '';
  final images = <String>[];
  int ratings = 0;
  final comments = TextEditingController();

  ChatArgs get a => widget.args;

  @override
  void initState() {
    super.initState();
    _detail();
    detailTimer = Timer.periodic(const Duration(seconds: 20), (_) => _detail());
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && chat['status'] == 'active') setState(() => secondsLeft--);
    });
  }

  @override
  void dispose() {
    detailTimer?.cancel();
    historyTimer?.cancel();
    clock?.cancel();
    super.dispose();
  }

  /// getTechnicalSupportChatDetail: compute minutes left from wallet credit, auto-complete at 0.
  Future<void> _detail() async {
    final api = ref.read(apiProvider);
    try {
      final d = (await api.getTechnicalSupportChatDetail(chatID: a.chatID)).map;
      final w = (await api.getWalletTransactions(page: 1, limit: 2)).map;
      final credits = toNum(w['information'] is Map ? w['information']['amount'] : 0);
      final elapsedMin = ((nowUnix() - toNum(d['call_started_at'])) / 60).ceil();
      final left = (a.engineerCharge == 0 ? 0 : (credits / a.engineerCharge).ceil()) - elapsedMin;
      if (!mounted) return;
      setState(() {
        chat = d;
        secondsLeft = left * 60;
      });
      final st = '${d['status']}';
      if (st == 'pending' || st == 'active') {
        if (left < 1 && st == 'active') _status('completed', refresh: false);
        historyTimer ??= Timer.periodic(const Duration(seconds: 8), (_) => _history());
      } else {
        detailTimer?.cancel();
        historyTimer?.cancel();
        historyTimer = null;
      }
      await _history();
    } on ApiException catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _history() async {
    try {
      final r = await ref.read(apiProvider).getTechnicalSupportChatHistory(chatID: a.chatID);
      if (mounted) setState(() { history = r.list; loading = false; });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  /// updateTechnicalSupportChatStatus — bills elapsed minutes when ending an active chat.
  Future<void> _status(String status, {bool refresh = true}) async {
    num charge = 0, duration = 0;
    if ((status == 'cancelled_by_customer' || status == 'completed') && chat['status'] != 'pending') {
      duration = ((nowUnix() - toNum(chat['call_started_at'])) / 60).ceil();
      charge = duration * a.engineerCharge;
    }
    try {
      await ref.read(apiProvider).updateTechnicalSupportChatStatus(chatID: a.chatID, callCharge: charge, chatDuration: duration, status: status, customerComments: '');
      refresh ? await _detail() : await _history();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _send({String? text, String? image}) async {
    setState(() => sending = true);
    try {
      await ref.read(apiProvider).technicalSupportChat(chatID: a.chatID, message: text, imagePath: image);
      msg.clear();
      await _history();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
    if (mounted) setState(() => sending = false);
  }

  Future<void> _review() async {
    try {
      await ref.read(apiProvider).updateTechnicalSupportChatReview(chatID: a.chatID, engineerID: a.engineerID, ratings: ratings, customerComments: comments.text.trim());
      await _detail();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  /// enumChatStatus maps 'completed' to 'Available' (engineer side) — for the customer it is a finished chat.
  String _label(String st) => st == 'completed' ? 'Chat completed' : (enumChatStatus[st] ?? status(st));

  String get _clock {
    if (secondsLeft < 0) return 'Recharge your wallet';
    final m = (secondsLeft ~/ 60).toString().padLeft(2, '0'), s = (secondsLeft % 60).toString().padLeft(2, '0');
    return 'Time left $m:$s';
  }

  static const _peach = [Color(0xFFFFF1E6), Color(0xFFFFDDC2)];

  @override
  Widget build(BuildContext context) {
    final st = '${chat['status'] ?? ''}';
    final live = st == 'pending' || st == 'active';
    final me = ref.watch(sessionProvider);
    final low = secondsLeft < 60;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.bg2,
        body: Column(children: [
          // ---- light-orange header: back · avatar · name/status · End, then the timer strip
          Container(
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: _peach)),
            padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 6, 16, 14),
            child: Column(children: [
              Row(children: [
                GestureDetector(
                  onTap: () => context.canPop() ? context.pop() : context.go('/support'),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFFD3B0))),
                    alignment: Alignment.center,
                    child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
                  ),
                ),
                const SizedBox(width: 10),
                Stack(children: [
                  ClipOval(child: NetImg(CdnPath.url(CdnPath.engineerAvatar, a.engineerAvatar.isEmpty ? null : a.engineerAvatar), width: 42, height: 42)),
                  if (live)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(width: 12, height: 12, decoration: BoxDecoration(color: AppColors.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
                    ),
                ]),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(titleCase(a.engineerName.trim()), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(15.5)),
                    Text(st.isEmpty ? a.engineerCode : '${_label(st)} · ${a.engineerCode}', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12, color: AppColors.ink3)),
                  ]),
                ),
                if (live)
                  GestureDetector(
                    onTap: () async {
                      if (await confirm(context, message: 'Are you sure you want to end the chat?', danger: true)) _status('cancelled_by_customer');
                    },
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: AppColors.redSoft, borderRadius: BorderRadius.circular(17)),
                      alignment: Alignment.center,
                      child: Text('End', style: AppText.b(13, color: AppColors.red, w: FontWeight.w700)),
                    ),
                  ),
              ]),
              if (st == 'active') ...[
                const SizedBox(height: 12),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    AppIcon('clock', size: 16, color: low ? AppColors.red : AppColors.green, stroke: 2.2),
                    const SizedBox(width: 8),
                    Text(_clock, style: AppText.b(13, color: low ? AppColors.red : AppColors.green, w: FontWeight.w700)),
                    const Spacer(),
                    Text('${inr(a.engineerCharge, decimals: false)}/min', style: AppText.b(12.5, color: AppColors.ink3, w: FontWeight.w600)),
                  ]),
                ),
              ],
            ]),
          ),
          Expanded(
            child: loading
                ? const Loading(message: 'Getting recent chats')
                // reverse: newest at the bottom (RN inverted FlatList); children are bottom-first.
                : ListView(reverse: true, padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), children: [
                    if (!live) _ended(),
                    if (st == 'pending' && history.isEmpty) _starter(),
                    for (final m in history.reversed) _bubble(m, me?.id ?? 0),
                  ]),
          ),
          if (live) _composer(),
        ]),
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m, int myId) {
    final system = toInt(m['customer_id']) == 0 && toInt(m['engineer_id']) == 0;
    final mine = toInt(m['customer_id']) != 0;
    final body = m['message'] is Map ? m['message'] as Map : {'text': m['message']};
    final text = '${body['text'] ?? body['message'] ?? ''}';
    final imgs = body['image'] is List ? body['image'] as List : const [];
    if (system) {
      return Center(
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFFE9ECF1), borderRadius: BorderRadius.circular(12)),
          child: Text(text, textAlign: TextAlign.center, style: AppText.b(12, color: AppColors.ink3, w: FontWeight.w500)),
        ),
      );
    }
    final other = (toInt(m['customer_id']) > 0 && toInt(m['customer_id']) != myId) || toInt(m['engineer_id']) > 0;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
        decoration: BoxDecoration(
          color: mine ? AppColors.orange : Colors.white,
          gradient: mine ? const LinearGradient(colors: [AppColors.orange, AppColors.orange2]) : null,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          boxShadow: mine ? null : const [BoxShadow(color: Color(0x0D0B1220), blurRadius: 8, offset: Offset(0, 2))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (other)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text('${m['customer_name'] ?? m['engineer_name'] ?? ''} · ${enumUserType['${m['user_type'] ?? ''}'] ?? 'Engineer'}', style: AppText.b(11, color: mine ? const Color(0xE6FFFFFF) : AppColors.orange, w: FontWeight.w600)),
            ),
          for (final im in imgs)
            Padding(padding: const EdgeInsets.only(top: 2, bottom: 4), child: NetImg(CdnPath.url(CdnPath.technicalSupportChat, im), width: 200, height: 150, radius: 12)),
          if (text.isNotEmpty) Text(text, style: AppText.b(13.5, color: mine ? Colors.white : AppColors.ink, height: 19)),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerRight,
            child: Text(dateTime(m['created_at']), style: AppText.b(10, color: mine ? const Color(0xCCFFFFFF) : AppColors.muted)),
          ),
        ]),
      ),
    );
  }

  /// First message helper (device category + problem + optional photo).
  Widget _starter() {
    const icons = {'laptop': 'laptop', 'desktop': 'desktop', 'server': 'server', 'printer': 'printer', 'cctv': 'cctv'};
    Widget pill(String label, bool on, VoidCallback tap, {String? icon}) => GestureDetector(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: on ? AppColors.orangeSoft : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? AppColors.orange : AppColors.line2),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[AppIcon(icon, size: 16, color: on ? AppColors.orange : AppColors.ink3, stroke: 2), const SizedBox(width: 6)],
              Text(label, style: AppText.b(12.5, color: on ? AppColors.orange : AppColors.ink2, w: FontWeight.w600)),
            ]),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Tell the engineer what’s wrong', style: AppText.h(16)),
        const SizedBox(height: 2),
        Text('It helps them start fixing faster.', style: AppText.b(12.5, color: AppColors.ink3)),
        const SizedBox(height: 14),
        Text('Device', style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in _problems.keys) pill(c == 'cctv' ? 'CCTV' : titleCase(c), category == c, () => setState(() { category = c; problem = ''; }), icon: icons[c]),
        ]),
        if (category.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Problem', style: AppText.b(12.5, color: AppColors.ink2, w: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final p in _problems[category]!) pill(p, problem == p, () => setState(() => problem = p))]),
        ],
        if (category.isNotEmpty && problem.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: AppButton(images.isEmpty ? 'Add photo' : 'Photo added', kind: BtnKind.outline, leading: images.isEmpty ? 'camera' : 'check', height: 44, onTap: () async {
                final p = await pickPhoto(context);
                if (p != null) setState(() => images..clear()..add(p));
              }),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton('Send', icon: 'send', height: 44, loading: sending, onTap: () => _send(text: 'Your selected device is $category and your problem is $problem', image: images.firstOrNull)),
            ),
          ]),
        ],
      ]),
    );
  }

  Widget _ended() {
    final reviewed = '${chat['customer_comments'] ?? ''}'.isNotEmpty || toNum(chat['ratings']) > 0;
    final done = '${chat['status']}' == 'completed';
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: done ? AppColors.greenSoft : AppColors.bg2, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: AppIcon(done ? 'check' : 'chat', size: 24, color: done ? AppColors.green : AppColors.ink3, stroke: 2.4),
        ),
        const SizedBox(height: 10),
        Text(done ? 'Chat completed' : _label('${chat['status']}'), textAlign: TextAlign.center, style: AppText.h(16)),
        const SizedBox(height: 14),
        if (reviewed) ...[
          Stars(value: toInt(chat['ratings']), size: 22),
          if ('${chat['customer_comments'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${chat['customer_comments']}', textAlign: TextAlign.center, style: AppText.b(13, color: AppColors.ink3))),
        ] else ...[
          Text('How was ${titleCase(a.engineerName.trim())}?', style: AppText.b(13.5, color: AppColors.ink2, w: FontWeight.w600)),
          const SizedBox(height: 8),
          Stars(value: ratings, size: 30, onChanged: (v) => setState(() => ratings = v)),
          const SizedBox(height: 10),
          AppField(controller: comments, hint: 'Write a short review (optional)', maxLines: 3),
          const SizedBox(height: 10),
          AppButton('Submit review', height: 46, onTap: ratings == 0 ? null : _review),
        ],
        const SizedBox(height: 10),
        AppButton('Book a service call', kind: BtnKind.outline, height: 46, icon: 'arrow', onTap: () => context.push('/book')),
      ]),
    );
  }

  Widget _composer() => Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + MediaQuery.paddingOf(context).bottom),
        child: Row(children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.only(left: 6, right: 14),
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(24)),
              child: Row(children: [
                IconButton(
                  onPressed: sending
                      ? null
                      : () async {
                          final p = await pickPhoto(context);
                          if (p != null) _send(image: p);
                        },
                  icon: const AppIcon('camera', size: 20, color: AppColors.ink3, stroke: 2),
                ),
                Expanded(
                  child: TextField(
                    controller: msg,
                    textInputAction: TextInputAction.send,
                    cursorColor: AppColors.orange,
                    onSubmitted: (v) => v.trim().isEmpty ? null : _send(text: v.trim()),
                    style: AppText.b(14.5, color: AppColors.ink),
                    decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, hintText: 'Type a message…', hintStyle: AppText.b(14.5, color: AppColors.muted)),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: sending ? null : () => msg.text.trim().isEmpty ? null : _send(text: msg.text.trim()),
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.orange, AppColors.orange2]), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const AppIcon('send', size: 20, color: Colors.white, stroke: 2),
            ),
          ),
        ]),
      );
}
