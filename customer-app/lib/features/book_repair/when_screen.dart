import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/tokens.dart';
import '../../core/utils/validation.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/kit.dart';
import 'booking_state.dart';

// ============================================================== Step 3 · When should we come?
class BookWhenScreen extends ConsumerStatefulWidget {
  const BookWhenScreen({super.key});
  @override
  ConsumerState<BookWhenScreen> createState() => _BookWhenScreenState();
}

class _BookWhenScreenState extends ConsumerState<BookWhenScreen> {
  late final d = ref.read(bookingProvider);
  late final altName = TextEditingController(text: d.alternativePersonName);
  late final altMobile = TextEditingController(text: d.alternativeMobile);
  String? dateError, timeError, mobileError;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());

  void _setDate(DateTime day) {
    setState(() {
      d.preferredDate = DateUtils.dateOnly(day);
      dateError = null;
      // keep the slot only if it is still bookable on the new day
      final ok = timeSlots(day).where((s) => s.id == d.preferredTime && s.available);
      if (ok.isEmpty) d.preferredTime = '';
    });
    d.touch();
  }

  Future<void> _calendar() async {
    final p = await showDatePicker(
      context: context,
      initialDate: d.preferredDate ?? _today,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (p != null) _setDate(p);
  }

  /// SelectDateTime.handleForm (T&C moved to the review step, where the booking is confirmed).
  void _continue() {
    d
      ..alternativePersonName = d.someoneElse ? altName.text.trim() : ''
      ..alternativeMobile = d.someoneElse ? altMobile.text.trim() : '';
    setState(() {
      dateError = d.preferredDate == null ? 'Please select the date' : null;
      timeError = d.preferredTime.isEmpty ? 'Please select the time slot' : null;
      mobileError = d.someoneElse && altMobile.text.isNotEmpty ? Validate.mobile(altMobile.text) : null;
    });
    if (dateError != null || timeError != null || mobileError != null) return toast(context, dateError ?? timeError ?? mobileError!, error: true);
    context.push('/book/review');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(bookingProvider);
    final days = [for (var i = 0; i < 7; i++) _today.add(Duration(days: i))];
    final shownMonth = d.preferredDate ?? _today;
    final picked = d.preferredDate;
    final customPick = picked != null && !days.any((x) => DateUtils.isSameDay(x, picked));
    final slots = timeSlots(picked ?? _today);
    final noneToday = picked != null && slots.every((s) => !s.available);
    return BookScaffold(
      step: 2,
      footer: PriceFoot(
        k: picked == null ? 'Visit' : DateFormat('EEE, d MMM').format(picked),
        v: d.preferredTime.isEmpty ? 'Pick a slot' : prettySlot(d.preferredTime),
        button: AppButton('Continue', icon: 'arrow', onTap: _continue),
      ),
      children: [
        const BookTitle('When should we come?'),
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Row(children: [
            Text(DateFormat('MMMM yyyy').format(shownMonth), style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w600)),
            const Spacer(),
            GestureDetector(
              onTap: _calendar,
              child: Row(children: [
                const AppIcon('calendar', size: 15, color: AppColors.orange, stroke: 2),
                const SizedBox(width: 5),
                Text('Calendar', style: AppText.b(13, color: AppColors.orange, w: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
        LayoutBuilder(builder: (context, c) {
          final w = (c.maxWidth - 6 * 7) / 7;
          return Row(children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 7),
              _DayChip(width: w, day: days[i], today: i == 0, selected: picked != null && DateUtils.isSameDay(picked, days[i]), onTap: () => _setDate(days[i])),
            ],
          ]);
        }),
        if (customPick) Padding(padding: const EdgeInsets.only(top: 10), child: StatusChip('Selected: ${DateFormat('EEE, d MMM yyyy').format(picked)}', color: AppColors.orange)),
        if (dateError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(dateError!, style: AppText.b(12, color: AppColors.red))),
        const FieldLabel('Time slot', trailing: 'Engineer arrives within the slot', top: 22),
        if (picked == null)
          Text('Please select a date', style: AppText.b(13, color: AppColors.muted))
        else if (noneToday)
          Text('No time slot for today', style: AppText.b(13, color: AppColors.muted))
        else
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final s in slots)
                _SlotChip(
                  width: w,
                  label: s.label,
                  available: s.available,
                  selected: d.preferredTime == s.id,
                  onTap: () => setState(() { d.preferredTime = s.id; timeError = null; d.touch(); }),
                ),
            ]);
          }),
        if (timeError != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(timeError!, style: AppText.b(12, color: AppColors.red))),
        const SizedBox(height: 20),
        ToggleRow(
          icon: 'user',
          title: 'Someone else will be there?',
          sub: 'Add their name & mobile',
          value: d.someoneElse,
          onChanged: (v) => setState(() => d.someoneElse = v),
        ),
        if (d.someoneElse) ...[
          const FieldLabel('Contact person name', optional: true, top: 14),
          AppField(controller: altName, icon: 'user', hint: 'Enter alternative name', capitalization: TextCapitalization.words),
          const FieldLabel('Contact person mobile', optional: true, top: 14),
          PhoneField(controller: altMobile, error: mobileError, onChanged: (_) => setState(() => mobileError = null)),
        ],
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.width, required this.day, required this.today, required this.selected, required this.onTap});
  final double width;
  final DateTime day;
  final bool today, selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: width,
          height: 66,
          decoration: BoxDecoration(
            color: selected ? AppColors.orange : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            FittedBox(child: Text(today ? 'Today' : DateFormat('EEE').format(day), style: AppText.b(11, color: selected ? Colors.white : AppColors.ink3, w: FontWeight.w500))),
            const SizedBox(height: 4),
            Text('${day.day}', style: AppText.h(18, color: selected ? Colors.white : AppColors.ink)),
          ]),
        ),
      );
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({required this.width, required this.label, required this.available, required this.selected, required this.onTap});
  final double width;
  final String label;
  final bool available, selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fg = !available ? const Color(0xFFB6C0CE) : (selected ? AppColors.orange : AppColors.ink2);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: available ? onTap : null,
      child: Container(
        width: width,
        height: 50,
        decoration: BoxDecoration(
          color: !available ? AppColors.bg2 : (selected ? AppColors.orangeSoft : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: !available ? AppColors.bg2 : (selected ? AppColors.orange : AppColors.line), width: 1.5),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          AppIcon('clock', size: 15, color: selected ? AppColors.orange : (available ? AppColors.ink3 : fg), stroke: 2),
          const SizedBox(width: 7),
          Text(label, style: AppText.b(13.5, color: fg, w: FontWeight.w600, deco: available ? null : TextDecoration.lineThrough)),
        ]),
      ),
    );
  }
}
