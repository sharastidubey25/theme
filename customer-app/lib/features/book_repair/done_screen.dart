import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../shared/widgets/kit.dart';

// ============================================================== Request submitted
class BookDoneScreen extends StatelessWidget {
  const BookDoneScreen({super.key, required this.result});
  final Map<String, dynamic> result;
  @override
  Widget build(BuildContext context) {
    final tl = [('Request received', 'Just now', true), ('Engineer assigned', "We'll call you to confirm", false), ('Engineer visits', '${result['when'] ?? ''}', false)];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => didPop ? null : context.go('/'),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                child: Column(children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: const BoxDecoration(color: AppColors.greenSofter, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: const BoxDecoration(color: AppColors.greenSoft, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Container(
                        width: 74,
                        height: 74,
                        decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: const AppIcon('check', size: 38, color: Colors.white, stroke: 3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Request submitted!', style: AppText.h(26)),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 300,
                    child: Text('${result['device'] ?? ''} · ${result['problem'] ?? ''}. Track it any time from Bookings.',
                        textAlign: TextAlign.center, style: AppText.b(13.5, color: AppColors.ink3)),
                  ),
                  if (result['serviceCallID'] != null)
                    Container(
                      margin: const EdgeInsets.only(top: 18),
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Request ID ', style: AppText.b(12.5, color: AppColors.ink3)),
                        Text('#${result['serviceCallID']}', style: AppText.mono(12.5)),
                      ]),
                    ),
                  const SizedBox(height: 24),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      for (var i = 0; i < tl.length; i++)
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SizedBox(
                            width: 22,
                            child: Column(children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: tl[i].$3 ? AppColors.green : Colors.white,
                                  shape: BoxShape.circle,
                                  border: tl[i].$3 ? null : Border.all(color: AppColors.line2, width: 2),
                                ),
                                alignment: Alignment.center,
                                child: tl[i].$3 ? const AppIcon('check', size: 12, color: Colors.white, stroke: 3) : null,
                              ),
                              if (i < tl.length - 1) Container(width: 2, height: 30, color: AppColors.line),
                            ]),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(tl[i].$1, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(tl[i].$2, style: AppText.b(12, color: AppColors.ink3)),
                              ]),
                            ),
                          ),
                        ]),
                    ]),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(children: [
                AppButton('View my bookings', icon: 'arrow', onTap: () => context.go('/bookings?status=pending')),
                const SizedBox(height: 10),
                AppButton('Back to home', kind: BtnKind.ghost, height: 50, onTap: () => context.go('/')),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
