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
import '../../core/utils/format.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import '../../shared/widgets/login_sheet.dart';
import 'support_common.dart';

// ============================================================== Engineers
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});
  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final items = <Map<String, dynamic>>[];
  Map<String, dynamic> filters = {};
  Map<String, dynamic> wallet = {};
  String yearFilter = '';
  bool onlineOnly = false;
  int page = 1;
  bool hasNext = false, loading = true, more = false;
  String? error;
  final busy = <Object>{};
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.pixels > scroll.position.maxScrollExtent - 300 && hasNext && !more) _load(page + 1);
    });
    _wallet();
    _load(1);
  }

  Future<void> _wallet() async {
    if (!ref.read(isLoggedInProvider)) return;
    try {
      final d = (await ref.read(apiProvider).getWalletTransactions(page: 1, limit: 2)).map;
      if (mounted) setState(() => wallet = d['information'] is Map ? Map<String, dynamic>.from(d['information'] as Map) : {});
    } catch (_) {}
  }

  Future<void> _load(int p) async {
    setState(() {
      if (p == 1) {
        loading = true;
        error = null;
      } else {
        more = true;
      }
    });
    try {
      final d = (await ref.read(apiProvider).getTechnicalSupportEngineers(page: p, yearFilter: yearFilter)).map;
      if (!mounted) return;
      setState(() {
        if (p == 1) items.clear();
        items.addAll(asList(d['items']));
        if (d['filters'] is Map) filters = Map<String, dynamic>.from(d['filters'] as Map);
        page = p;
        hasNext = d['paginator'] is Map && d['paginator']['hasNextPage'] == true;
        loading = more = false;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() { loading = more = false; error = e.message; });
    }
  }

  ChatArgs _args(Map<String, dynamic> e, Object chatID) => ChatArgs(
        chatID: chatID,
        engineerID: e['id'],
        engineerCharge: toNum(e['chat_charges']),
        engineerName: '${e['full_name'] ?? ''}',
        engineerCode: '${e['unique_code'] ?? ''}',
        engineerAvatar: '${e['avatar'] ?? ''}',
      );

  /// TechnicalSupport.initiateChat: confirm → initiate-chat → open chat.
  Future<void> _start(Map<String, dynamic> e) async {
    if (!await ensureLoggedIn(context, ref)) return;
    if (!mounted) return;
    final ok = await confirm(context, title: 'Start chat with ${e['full_name']}', message: 'You will be charged ${inr(e['chat_charges'])}/min from your FixPapa wallet.', yes: 'Start chat', no: 'Cancel');
    if (!ok || !mounted) return;
    setState(() => busy.add(e['id']));
    try {
      final r = await ref.read(apiProvider).technicalSupportInitiateChat(engineerID: e['id']);
      final d = r.data;
      if (d is List && d.isNotEmpty && mounted) {
        await context.push('/support/chat', extra: _args(e, d.first));
        _load(1);
        _wallet();
      }
    } on ApiException catch (x) {
      if (mounted) toast(context, x.message, error: true);
    }
    if (mounted) setState(() => busy.remove(e['id']));
  }

  bool _online(Map<String, dynamic> e) => '${e['is_available_for_chat']}' == '1' || e['is_available_for_chat'] == true;

  /// Bottom-right action of an engineer card (same rules as RN TechnicalSupport).
  Widget _action(Map<String, dynamic> e) {
    final u = ref.read(sessionProvider);
    final cur = e['current_chat'] is Map ? e['current_chat'] as Map : null;
    var available = false, running = false;
    if (cur == null) {
      available = true;
    } else if ('${cur['customer_id']}' == '${u?.id}' && (cur['status'] == 'pending' || cur['status'] == 'active')) {
      available = running = true;
    } else if (cur['status'] != 'active') {
      available = true;
    }
    Widget chip(String t, Color c) => Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(19)),
          alignment: Alignment.center,
          child: Text(t, style: AppText.b(13, color: c, w: FontWeight.w600)),
        );
    if (!_online(e)) return chip('Offline', AppColors.muted);
    if (!available) return chip('Busy', AppColors.amber);
    if (running) {
      return AppButton('Resume chat', kind: BtnKind.dark, height: 38, expand: false, icon: 'chat', onTap: () async {
        await context.push('/support/chat', extra: _args(e, cur!['id']));
        _load(1);
      });
    }
    // RN: needs at least 5 minutes of credit.
    if (u != null && toNum(wallet['amount']) < toNum(e['chat_charges']) * 5) {
      return AppButton('Add money to chat', kind: BtnKind.outline, height: 38, expand: false, onTap: () async {
        await context.push('/wallet');
        _wallet();
      });
    }
    return AppButton('Chat now', icon: 'chat', height: 38, expand: false, loading: busy.contains(e['id']), onTap: () => _start(e));
  }

  @override
  Widget build(BuildContext context) {
    final years = [for (final x in asList(filters['experience'])) toInt(x['item'])]..sort();
    final loggedIn = ref.watch(isLoggedInProvider);
    final shown = [...items.where((e) => !onlineOnly || _online(e))]..sort((a, b) => (_online(b) ? 1 : 0) - (_online(a) ? 1 : 0));
    Widget chip(String label, bool on, VoidCallback tap) => GestureDetector(
          onTap: tap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: on ? AppColors.ink : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: on ? AppColors.ink : AppColors.line2),
            ),
            alignment: Alignment.center,
            child: Text(label, style: AppText.b(13, color: on ? Colors.white : AppColors.ink2, w: FontWeight.w600)),
          ),
        );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(children: [
          const _Bar(),
          Expanded(child: RefreshIndicator(
          onRefresh: () async {
            await _wallet();
            await _load(1);
          },
          child: ListView(controller: scroll, padding: const EdgeInsets.only(bottom: 28), children: [
            _Header(loggedIn: loggedIn, wallet: toNum(wallet['amount']), onWallet: () async {
              await context.push(loggedIn ? '/wallet' : '/login');
              _wallet();
            }),
            SizedBox(
              height: 36,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                chip('All', !onlineOnly && yearFilter.isEmpty, () {
                  onlineOnly = false;
                  yearFilter = '';
                  _load(1);
                }),
                const SizedBox(width: 8),
                chip('Online now', onlineOnly, () => setState(() => onlineOnly = !onlineOnly)),
                for (final y in years) ...[
                  const SizedBox(width: 8),
                  chip('$y+ yrs', yearFilter == '$y', () {
                    yearFilter = yearFilter == '$y' ? '' : '$y';
                    _load(1);
                  }),
                ],
              ]),
            ),
            const SizedBox(height: 14),
            if (loading)
              const Padding(padding: EdgeInsets.only(top: 60), child: Loading())
            else if (error != null)
              ErrorRetry(message: error!, onRetry: () => _load(1))
            else if (shown.isEmpty)
              const EmptyState(icon: 'headset', title: 'No engineers available', message: 'Please check back in a while.')
            else ...[
              for (final e in shown) _EngineerCard(e: e, online: _online(e), action: _action(e)),
              if (more) const Padding(padding: EdgeInsets.all(16), child: Loading()),
            ],
          ]),
        )),
        ]),
      ),
    );
  }
}

/// Fixed orange bar: back + title; the rest of the header scrolls under it.
class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) => TopBar(
        child: Row(children: [
            GestureDetector(
              onTap: () => context.canPop() ? context.pop() : context.go('/'),
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: const AppIcon('back', size: 20, color: AppColors.ink, stroke: 2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Tech support', style: AppText.h(22, color: Colors.white, height: 27))),
          ]),
      );
}

/// Orange header under the fixed bar (same as AMC): headline, rate line, wallet pill.
class _Header extends StatelessWidget {
  const _Header({required this.loggedIn, required this.wallet, required this.onWallet});
  final bool loggedIn;
  final num wallet;
  final VoidCallback onWallet;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: const BoxDecoration(gradient: orangeBar),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Fix it on a chat with a\ncertified engineer', style: AppText.h(20, color: Colors.white, height: 26)),
          const SizedBox(height: 6),
          Text('From ₹5/min · paid from your FixPapa wallet', style: AppText.b(13, color: Colors.white.withValues(alpha: .88), w: FontWeight.w500)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onWallet,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const AppIcon('wallet', size: 18, color: AppColors.orange, stroke: 2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: loggedIn
                      ? Text.rich(TextSpan(style: AppText.b(13, color: AppColors.ink3), children: [
                          const TextSpan(text: 'Wallet balance  '),
                          TextSpan(text: inr(wallet, decimals: false), style: AppText.h(15)),
                        ]))
                      : Text('Log in to chat with an engineer', style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w500)),
                ),
                Text(loggedIn ? 'Add money' : 'Log in', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w700)),
                const AppIcon('right', size: 15, color: AppColors.orange, stroke: 2.4),
              ]),
            ),
          ),
        ]),
      );
}

/// Engineer card: photo + online dot, name, level, rating · experience · city, skills, about, rate + action.
class _EngineerCard extends StatelessWidget {
  const _EngineerCard({required this.e, required this.online, required this.action});
  final Map<String, dynamic> e;
  final bool online;
  final Widget action;
  @override
  Widget build(BuildContext context) {
    final skills = [for (final x in asList(e['engineer_skills'])) str(x['skill_name'] ?? x['name']).trim()];
    final level = skills.where((x) => x.toLowerCase().startsWith('level')).firstOrNull;
    final rest = skills.where((x) => x != level).toList();
    final about = str(e['about'], '').replaceAll(RegExp(r'\s+'), ' ').trim();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0D0B1220), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Stack(children: [
            ClipOval(child: NetImg(CdnPath.url(CdnPath.engineerAvatar, e['avatar']), width: 56, height: 56)),
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(width: 14, height: 14, decoration: BoxDecoration(color: online ? AppColors.green : AppColors.muted, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
            ),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titleCase(str(e['full_name']).trim()), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h(15.5)),
              if (level != null) Text(level, style: AppText.b(12, color: AppColors.orange, w: FontWeight.w600)),
              const SizedBox(height: 3),
              Row(children: [
                const AppIcon('star', size: 12, color: AppColors.orange, stroke: 0, fill: AppColors.orange),
                const SizedBox(width: 3),
                Flexible(
                  child: Text('${toNum(e['average_ratings']).toStringAsFixed(1)} · ${str(e['total_experience'], '0')} yrs exp · ${str(e['city_name'])}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(12, color: AppColors.ink3)),
                ),
              ]),
            ]),
          ),
        ]),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final x in rest.take(3))
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(8)),
                child: Text(x, style: AppText.b(11.5, color: AppColors.ink2, w: FontWeight.w500)),
              ),
            if (rest.length > 3)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(8)),
                child: Text('+${rest.length - 3}', style: AppText.b(11.5, color: AppColors.ink3, w: FontWeight.w600)),
              ),
          ]),
        ],
        if (about.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(about, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.b(12.5, color: AppColors.ink3, height: 18)),
        ],
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.line),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: inr(e['chat_charges'], decimals: false), style: AppText.h(17)),
              TextSpan(text: ' /min', style: AppText.b(12.5, color: AppColors.ink3)),
            ])),
          ),
          action,
        ]),
      ]),
    );
  }
}
