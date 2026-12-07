import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/tokens.dart';
import 'kit.dart';

/// Replaces RN `Alerts.success / Alerts.error` (snackbar).
void toast(BuildContext context, String message, {bool error = false}) {
  final m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  m
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        AppIcon(error ? 'info' : 'check', size: 18, color: error ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC), stroke: 2.2),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
    ));
}

/// Replaces RN `Dialog.show({type, title, textBody, button: 'Okay'})`.
Future<void> showAlert(BuildContext context, {required String title, required String message, bool success = false, String button = 'Okay'}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _DialogShell(
      icon: success ? 'check' : 'info',
      iconColor: success ? AppColors.green : AppColors.orange,
      iconBg: success ? AppColors.greenSoft : AppColors.orangeSoft,
      title: title,
      message: message,
      actions: [AppButton(button, onTap: () => Navigator.pop(ctx), height: 48)],
    ),
  );
}

/// Replaces RN `PopUpModal` confirm (Yes / No).
Future<bool> confirm(BuildContext context, {String? title, required String message, String yes = 'Yes', String no = 'No', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => _DialogShell(
      icon: danger ? 'info' : 'help',
      iconColor: danger ? AppColors.red : AppColors.orange,
      iconBg: danger ? AppColors.redSoft : AppColors.orangeSoft,
      title: title,
      message: message,
      actions: [
        Expanded(child: AppButton(no, kind: BtnKind.ghost, onTap: () => Navigator.pop(ctx, false), height: 48)),
        const SizedBox(width: 10),
        Expanded(child: AppButton(yes, kind: danger ? BtnKind.danger : BtnKind.primary, onTap: () => Navigator.pop(ctx, true), height: 48)),
      ],
    ),
  );
  return r ?? false;
}

class _DialogShell extends StatelessWidget {
  const _DialogShell({required this.icon, required this.iconColor, required this.iconBg, this.title, required this.message, required this.actions});
  final String icon;
  final Color iconColor, iconBg;
  final String? title;
  final String message;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: AppIcon(icon, size: 24, color: iconColor, stroke: 2),
            ),
            if (title != null) ...[const SizedBox(height: 14), Text(title!, textAlign: TextAlign.center, style: AppText.h(18))],
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: AppText.b(14, color: AppColors.ink3, height: 20)),
            const SizedBox(height: 20),
            Row(children: actions.length == 1 ? [Expanded(child: actions.first)] : actions),
          ]),
        ),
      );
}

/// Design 06 "Add a photo" sheet → camera / gallery. Returns the picked file path.
Future<String?> pickPhoto(BuildContext context, {String title = 'Add a photo', String sub = 'Show the problem: screen, error message or damage.'}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Center(child: SheetHandle()),
        Text(title, style: AppText.h(19)),
        const SizedBox(height: 4),
        Text(sub, style: AppText.b(13.5, color: AppColors.ink3)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: _SourceTile(icon: 'camera', t: 'Camera', d: 'Take a photo', onTap: () => Navigator.pop(ctx, ImageSource.camera))),
          const SizedBox(width: 12),
          Expanded(child: _SourceTile(icon: 'image', t: 'Gallery', d: 'Choose from phone', onTap: () => Navigator.pop(ctx, ImageSource.gallery))),
        ]),
        const SizedBox(height: 14),
        AppButton('Cancel', kind: BtnKind.ghost, height: 50, onTap: () => Navigator.pop(ctx)),
      ]),
    ),
  );
  if (source == null) return null;
  try {
    final f = await ImagePicker().pickImage(source: source, imageQuality: 85, maxWidth: 2000);
    return f?.path;
  } catch (_) {
    if (context.mounted) toast(context, 'Unable to open ${source == ImageSource.camera ? 'camera' : 'gallery'}', error: true);
    return null;
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.icon, required this.t, required this.d, required this.onTap});
  final String icon, t, d;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.bg2,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: SizedBox(
            height: 112,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: AppIcon(icon, size: 22, color: AppColors.orange),
              ),
              const SizedBox(height: 6),
              Text(t, style: AppText.b(14, color: AppColors.ink, w: FontWeight.w700)),
              Text(d, style: AppText.b(11.5, color: AppColors.ink3)),
            ]),
          ),
        ),
      );
}

/// RN "Enter customer comments" modal (required). Returns the comment or null when cancelled.
Future<String?> askComment(BuildContext context, {required String title, String hint = 'Enter customer comments', String confirmLabel = 'Okay', String emptyError = 'Please enter comments'}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _CommentSheet(title: title, hint: hint, confirmLabel: confirmLabel, emptyError: emptyError),
  );
}

class _CommentSheet extends StatefulWidget {
  const _CommentSheet({required this.title, required this.hint, required this.confirmLabel, required this.emptyError});
  final String title, hint, confirmLabel, emptyError;
  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final c = TextEditingController();
  String? err;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Center(child: SheetHandle()),
          Text(widget.title, style: AppText.h(19)),
          const SizedBox(height: 14),
          AppField(controller: c, hint: widget.hint, maxLines: 4, error: err, autofocus: true, onChanged: (_) => setState(() => err = null)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: AppButton('Cancel', kind: BtnKind.ghost, height: 50, onTap: () => Navigator.pop(context))),
            const SizedBox(width: 10),
            Expanded(
              child: AppButton(widget.confirmLabel, height: 50, onTap: () {
                if (c.text.trim().isEmpty) {
                  setState(() => err = widget.emptyError);
                  toast(context, 'Please check all the field properly', error: true);
                  return;
                }
                Navigator.pop(context, c.text.trim());
              }),
            ),
          ]),
        ]),
      );
}
