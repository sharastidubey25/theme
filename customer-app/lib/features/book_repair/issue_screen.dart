import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';

/// Quick-pick symptoms per device (design chips); tapping one adds it to the issue text.
const _tags = <String, List<String>>{
  'laptop': ['Shuts down', 'Overheating', 'Not turning on', 'Very slow', 'Loud fan', 'Battery drains'],
  'apple': ['Not turning on', 'Battery drains', 'Screen issue', 'Very slow', 'Overheating', 'Keyboard issue'],
  'desktop': ['Not turning on', 'No display', 'Very slow', 'Restarts', 'Loud fan', 'Overheating'],
  'printer': ['Paper jam', 'Not printing', 'Ink / toner', 'Faded print', 'Not connecting', 'Error light'],
  'cctv': ['No video', 'Blurry feed', 'Not recording', 'Night vision', 'Remote access', 'Power issue'],
  'monitor': ['No display', 'Flickering', 'Lines on screen', 'Not turning on', 'Dead pixels', 'Cracked'],
  'server': ['Not booting', 'Disk failure', 'Overheating', 'Network down', 'Very slow', 'Power issue'],
};

const _maxPhotos = 5;

class BookIssueScreen extends ConsumerStatefulWidget {
  const BookIssueScreen({super.key});
  @override
  ConsumerState<BookIssueScreen> createState() => _BookIssueScreenState();
}

class _BookIssueScreenState extends ConsumerState<BookIssueScreen> {
  late final d = ref.read(bookingProvider);
  late final title = TextEditingController(text: d.taskTitle);
  late final desc = TextEditingController(text: d.taskDescription);
  String? titleError;

  void _toggleTag(String t) {
    final parts = title.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (d.tags.remove(t)) {
      parts.removeWhere((p) => p.toLowerCase() == t.toLowerCase());
    } else {
      d.tags.add(t);
      if (!parts.any((p) => p.toLowerCase() == t.toLowerCase())) parts.add(t);
    }
    final text = parts.join(', ');
    title.text = text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
    d.taskTitle = title.text;
    setState(() => titleError = null);
  }

  Future<void> _addPhoto() async {
    if (d.images.length >= _maxPhotos) return toast(context, 'You have uploaded maximum images', error: true);
    final p = await pickPhoto(context);
    if (p == null) return;
    setState(() => d.images.add(p));
  }

  /// FillProblem.handleForm — the issue (taskTitle) is required.
  void _continue() {
    d
      ..taskTitle = title.text.trim()
      ..taskDescription = desc.text.trim();
    final e = Validate.field(d.taskTitle, empty: 'Please enter the issue');
    if (e != null) return setState(() => titleError = e);
    context.push('/book/address');
  }

  @override
  Widget build(BuildContext context) {
    final tags = _tags[d.art] ?? _tags['laptop']!;
    return BookScaffold(
      step: 1,
      footer: FootBar(child: AppButton('Continue', icon: 'arrow', onTap: _continue)),
      children: [
        const BookTitle('Tell us more', sub: 'Helps the engineer bring the right parts.'),
        const FieldLabel("What's the issue?", trailing: 'Required'),
        AppField(
          controller: title,
          hint: 'Write the issue',
          error: titleError,
          capitalization: TextCapitalization.sentences,
          onChanged: (v) {
            d.taskTitle = v;
            setState(() => titleError = null);
          },
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in tags) PillChip(t, check: true, selected: d.tags.contains(t), onTap: () => _toggleTag(t)),
        ]),
        const FieldLabel('More details', trailing: 'Optional'),
        AppField(
          controller: desc,
          hint: 'Describe the issue',
          maxLines: 4,
          minLines: 3,
          maxLength: 1000,
          counter: true,
          capitalization: TextCapitalization.sentences,
          onChanged: (v) => d.taskDescription = v,
        ),
        FieldLabel('Photos', trailing: 'Optional · ${d.images.length}/$_maxPhotos'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final p in List.of(d.images))
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(p), width: 76, height: 76, fit: BoxFit.cover)),
                Positioned(
                  right: 5,
                  top: 5,
                  child: GestureDetector(
                    onTap: () => setState(() => d.images.remove(p)),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(color: Color(0xB30B1220), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const AppIcon('x', size: 11, color: Colors.white, stroke: 2.8),
                    ),
                  ),
                ),
              ]),
            ),
          if (d.images.length < _maxPhotos)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _addPhoto,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line2, width: 1.5)),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const AppIcon('camera', size: 20, color: AppColors.ink3),
                  const SizedBox(height: 4),
                  Text('Add', style: AppText.b(11.5, color: AppColors.ink3, w: FontWeight.w600)),
                ]),
              ),
            ),
        ]),
      ],
    );
  }
}
