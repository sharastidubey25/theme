import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/tokens.dart';
import 'app_icons_data.dart';

// ============================================================== icons & art
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = 20, this.color = AppColors.ink2, this.stroke = 1.8, this.fill});
  final String name;
  final double size;
  final Color color;
  final double stroke;
  final Color? fill;

  static String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final p = appIconPaths[name] ?? appIconPaths['help']!;
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${fill == null ? 'none' : _hex(fill!)}" '
        'stroke="${_hex(color)}" stroke-opacity="${color.a}" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">$p</svg>';
    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// Device illustrations (website repair.html `bk-*` sprite) — assets/images/devices/*.svg.
class DeviceArt extends StatelessWidget {
  const DeviceArt(this.kind, {super.key, this.width = 64});
  final String kind;
  final double width;
  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/images/devices/$kind.svg', width: width, height: width * .75, fit: BoxFit.contain);
}

/// Maps an API category name ("Laptop Repair", "Wi-Fi Router Repair"…) to an illustration.
String deviceArtFor(String name) {
  final t = name.toLowerCase();
  const keys = [
    ('apple', 'apple'), ('mac', 'apple'), ('laptop', 'laptop'), ('notebook', 'laptop'), ('desktop', 'desktop'), ('computer', 'desktop'),
    ('all in one', 'desktop'), ('printer', 'printer'), ('cctv', 'cctv'), ('camera', 'cctv'), ('monitor', 'monitor'), ('display', 'monitor'),
    ('tablet', 'tablet'), ('ipad', 'tablet'), ('projector', 'projector'), ('scanner', 'scanner'), ('ups', 'ups'), ('inverter', 'ups'),
    ('wi-fi', 'wifi'), ('wifi', 'wifi'), ('router', 'wifi'), ('network', 'network'), ('switch', 'network'), ('server', 'server'),
    ('biometric', 'biometric'), ('attendance', 'biometric'),
  ];
  for (final (k, v) in keys) {
    if (t.contains(k)) return v;
  }
  return 'laptop';
}

class NetImg extends StatelessWidget {
  const NetImg(this.url, {super.key, this.width, this.height, this.fit = BoxFit.cover, this.radius = 0, this.bg = AppColors.bg2});
  final String url;
  final double? width, height, radius;
  final BoxFit fit;
  final Color bg;
  @override
  Widget build(BuildContext context) {
    final img = CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      placeholder: (_, _) => Container(color: bg),
      errorWidget: (_, _, _) => Container(color: bg, alignment: Alignment.center, child: const AppIcon('image', size: 22, color: AppColors.muted)),
    );
    return radius == 0 ? img : ClipRRect(borderRadius: BorderRadius.circular(radius!), child: img);
  }
}

// ============================================================== buttons
enum BtnKind { primary, ghost, dark, outline, danger }

class AppButton extends StatelessWidget {
  const AppButton(this.label, {super.key, this.onTap, this.icon, this.leading, this.loading = false, this.kind = BtnKind.primary, this.height = 54, this.expand = true});
  final String label;
  final VoidCallback? onTap;
  final String? icon;
  final String? leading;
  final bool loading;
  final BtnKind kind;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final off = onTap == null && !loading;
    final (bg, fg, border) = switch (kind) {
      _ when off => (AppColors.disabled, AppColors.muted, Colors.transparent),
      BtnKind.primary => (AppColors.orange, Colors.white, Colors.transparent),
      BtnKind.ghost => (AppColors.bg2, AppColors.ink2, Colors.transparent),
      BtnKind.dark => (AppColors.ink, Colors.white, Colors.transparent),
      BtnKind.outline => (Colors.white, AppColors.ink2, AppColors.line),
      BtnKind.danger => (AppColors.redSoft, AppColors.red, Colors.transparent),
    };
    final child = loading
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (leading != null) ...[AppIcon(leading!, size: 18, color: fg, stroke: 2.2), const SizedBox(width: 8)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: AppText.b(height < 46 ? 13.5 : 15.5, color: fg, w: FontWeight.w600))),
            if (icon != null) ...[const SizedBox(width: 8), AppIcon(icon!, size: 18, color: fg, stroke: 2.3)],
          ]);
    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(height < 46 ? 14 : AppRadius.button), side: BorderSide(color: border, width: 1.5)),
        child: InkWell(
          borderRadius: BorderRadius.circular(height < 46 ? 14 : AppRadius.button),
          onTap: loading ? null : onTap,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: child)),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton(this.icon, {super.key, this.onTap, this.badge = false, this.size = 40, this.iconSize = 20, this.color = AppColors.ink, this.filled = false});
  final String icon;
  final VoidCallback? onTap;
  final bool badge, filled;
  final double size, iconSize;
  final Color color;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: filled ? AppColors.bg2 : Colors.white, border: filled ? null : Border.all(color: AppColors.line)),
          child: Stack(alignment: Alignment.center, children: [
            AppIcon(icon, size: iconSize, color: color, stroke: icon == 'back' ? 2 : 1.8),
            if (badge)
              Positioned(
                top: 9,
                right: 10,
                child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5))),
              ),
          ]),
        ),
      );
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => RoundIconButton('back', onTap: onTap ?? () => context.canPop() ? context.pop() : context.go('/'));
}

class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, this.onTap, this.size = 13, this.color = AppColors.orange});
  final String text;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap, behavior: HitTestBehavior.opaque, child: Text(text, style: AppText.b(size, color: color, w: FontWeight.w600)));
}

// ============================================================== layout
/// Left-to-right, so a [TopBar] and the header part scrolling under it join without a seam.
const orangeBar = LinearGradient(colors: [AppColors.orange, AppColors.orange2]);

/// Bar that stays at the top while the page scrolls, so the white status-bar icons are always on colour.
/// Use as the first child of the body Column, above the scrolling part.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.child, this.colors = const [AppColors.orange, AppColors.orange2], this.top = 6, this.bottom = 8});
  final Widget child;
  final List<Color> colors;
  final double top, bottom;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + top, 16, bottom),
        // the 1px shadow hides the hairline between the bar and the header below on fractional screen densities
        decoration: BoxDecoration(gradient: LinearGradient(colors: colors), boxShadow: [BoxShadow(color: colors.first, offset: const Offset(0, 1))]),
        child: child,
      );
}

/// Product / rent detail: grey strip (same colour as the photo area) that keeps back, heart and cart fixed while the page scrolls.
class DetailBar extends StatelessWidget {
  const DetailBar({super.key, required this.child});
  final Widget child;

  /// Height below the status bar: 6 + 40 px buttons + 8.
  static const height = 54.0;
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.bg2,
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        height: MediaQuery.paddingOf(context).top + height,
        child: child,
      );
}

/// `.foot` / `.foot2` — sticky bottom bar with a top hairline.
class FootBar extends StatelessWidget {
  const FootBar({super.key, required this.child, this.hint});
  final Widget child;
  final Widget? hint;
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [if (hint != null) ...[hint!, const SizedBox(height: 10)], child]),
      );
}

/// foot2: price block on the left + button.
class PriceFoot extends StatelessWidget {
  const PriceFoot({super.key, required this.k, required this.v, required this.button});
  final String k, v;
  final Widget button;
  @override
  Widget build(BuildContext context) => FootBar(
        child: Row(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: AppText.b(11.5, color: AppColors.muted)),
            Text(v, style: AppText.h(17)),
          ]),
          const SizedBox(width: 14),
          Expanded(child: button),
        ]),
      );
}

class WarrantyHint extends StatelessWidget {
  const WarrantyHint({super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const AppIcon('shield', size: 14, color: AppColors.green, stroke: 2),
        const SizedBox(width: 6),
        Text('Genuine parts · 90-day repair warranty', style: AppText.b(12, color: AppColors.ink3)),
      ]);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.sub, this.action, this.onAction});
  final String title;
  final String? sub, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: AppText.h(18, height: 24)),
              if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: AppText.b(12.5, color: AppColors.ink3))),
            ]),
          ),
          if (action != null) LinkText(action!, onTap: onAction),
        ]),
      );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color = Colors.white, this.border = AppColors.line, this.radius = AppRadius.card});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color, border;
  final double radius;
  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: border, width: border == AppColors.line ? 1 : 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// `.row2` key/value row with an icon tile (review screen, detail cards).
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.k, required this.v, this.icon, this.action, this.onAction, this.vColor, this.divider = true});
  final String k, v;
  final String? icon, action;
  final VoidCallback? onAction;
  final Color? vColor;
  final bool divider;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: divider ? const Border(top: BorderSide(color: AppColors.line)) : null),
        child: Row(children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: AppIcon(icon!, size: 17, color: AppColors.orange, stroke: 1.9),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(v, style: AppText.b(13.5, color: vColor ?? AppColors.ink, w: FontWeight.w600, height: 18)),
            ]),
          ),
          if (action != null) LinkText(action!, onTap: onAction, size: 12.5),
        ]),
      );
}

/// Compact label → value line used in ticket / order cards.
class KV extends StatelessWidget {
  const KV(this.k, this.v, {super.key, this.vColor, this.bold = false});
  final String k, v;
  final Color? vColor;
  final bool bold;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(k, style: AppText.b(12.5, color: AppColors.muted, w: FontWeight.w500))),
          const SizedBox(width: 12),
          Text(v, style: AppText.b(13, color: vColor ?? AppColors.ink, w: bold ? FontWeight.w700 : FontWeight.w600)),
        ]),
      );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.label, {super.key, this.color = AppColors.ink3});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: AppText.b(11, color: color, w: FontWeight.w700)),
      );
}

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.bg = AppColors.orange, this.fg = Colors.white});
  final String label;
  final Color bg, fg;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: AppText.b(10.5, color: fg, w: FontWeight.w700)),
      );
}

/// `.chip` — selectable pill.
class PillChip extends StatelessWidget {
  const PillChip(this.label, {super.key, this.selected = false, this.onTap, this.check = false, this.count});
  final String label;
  final bool selected, check;
  final VoidCallback? onTap;
  final int? count;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? AppColors.orangeSoft : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.orange : AppColors.line, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (check && selected) ...[const AppIcon('check', size: 14, color: AppColors.orange, stroke: 2.6), const SizedBox(width: 6)],
            Text(label, style: AppText.b(13, color: selected ? AppColors.orange : AppColors.ink2, w: selected ? FontWeight.w600 : FontWeight.w500)),
            if (count != null) ...[const SizedBox(width: 6), Text('$count', style: AppText.b(12, color: AppColors.muted, w: FontWeight.w600))],
          ]),
        ),
      );
}

class RadioDot extends StatelessWidget {
  const RadioDot(this.on, {super.key});
  final bool on;
  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? AppColors.orange : AppColors.line2, width: 2)),
        alignment: Alignment.center,
        child: on ? Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle)) : null,
      );
}

class CheckBoxRow extends StatelessWidget {
  const CheckBoxRow({super.key, required this.value, required this.onChanged, required this.child, this.error});
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget child;
  final String? error;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!value),
          child: Row(children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value ? AppColors.orange : Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: value ? null : Border.all(color: AppColors.line2, width: 1.5),
              ),
              alignment: Alignment.center,
              child: value ? const AppIcon('check', size: 13, color: Colors.white, stroke: 3) : null,
            ),
            const SizedBox(width: 10),
            Expanded(child: child),
          ]),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: AppText.b(12, color: AppColors.red))),
      ]);
}

class ToggleRow extends StatelessWidget {
  const ToggleRow({super.key, required this.title, this.sub, required this.value, required this.onChanged, this.icon});
  final String title;
  final String? sub, icon;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Row(children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(11)),
              alignment: Alignment.center,
              child: AppIcon(icon!, size: 18, color: AppColors.ink3),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.b(13.5, color: AppColors.ink, w: FontWeight.w600)),
                if (sub != null) Text(sub!, style: AppText.b(11.5, color: AppColors.muted, w: FontWeight.w500)),
              ]),
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ]),
      );
}

// ============================================================== fields
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.optional = false, this.trailing, this.top = 20});
  final String text;
  final bool optional;
  final String? trailing;
  final double top;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 8),
        child: Row(children: [
          Text(text, style: AppText.b(13, color: AppColors.ink2, w: FontWeight.w600)),
          if (optional) Text(' (optional)', style: AppText.b(13, color: AppColors.muted)),
          const Spacer(),
          if (trailing != null) Text(trailing!, style: AppText.b(12.5, color: AppColors.muted)),
        ]),
      );
}

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.controller,
    this.hint,
    this.icon,
    this.prefix,
    this.suffix,
    this.error,
    this.keyboard,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.digitsOnly = false,
    this.enabled = true,
    this.autofocus = false,
    this.counter = false,
    this.textInputAction,
    this.onSubmitted,
    this.capitalization = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String? hint, icon, error;
  final Widget? prefix, suffix;
  final TextInputType? keyboard;
  final int? maxLength, minLines;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final bool digitsOnly, enabled, autofocus, counter;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization capitalization;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  final _focus = FocusNode();
  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    final err = widget.error != null;
    final multi = widget.maxLines > 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: BoxConstraints(minHeight: multi ? 92 : 54),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: multi ? 10 : 0),
        decoration: BoxDecoration(
          color: widget.enabled ? Colors.white : AppColors.bg2,
          borderRadius: BorderRadius.circular(AppRadius.field),
          border: Border.all(color: err ? AppColors.red : (on ? AppColors.orange : AppColors.line), width: 1.5),
          boxShadow: on ? [BoxShadow(color: err ? AppColors.red.withValues(alpha: .1) : AppColors.orangeRing, spreadRadius: 4)] : null,
        ),
        child: Row(crossAxisAlignment: multi ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
          if (widget.icon != null) ...[AppIcon(widget.icon!, size: 19, color: AppColors.ink3), const SizedBox(width: 10)],
          ?widget.prefix,
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              keyboardType: widget.keyboard ?? (multi ? TextInputType.multiline : null),
              textCapitalization: widget.capitalization,
              maxLines: widget.maxLines,
              minLines: widget.minLines,
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              inputFormatters: [
                if (widget.digitsOnly) FilteringTextInputFormatter.digitsOnly,
                if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength),
              ],
              onChanged: (v) {
                widget.onChanged?.call(v);
                if (widget.counter) setState(() {});
              },
              style: AppText.b(15, color: AppColors.ink, height: multi ? 21 : null),
              cursorColor: AppColors.orange,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: AppText.b(15, color: AppColors.muted),
                contentPadding: EdgeInsets.symmetric(vertical: multi ? 2 : 16),
              ),
            ),
          ),
          ?widget.suffix,
        ]),
      ),
      if (err || (widget.counter && widget.maxLength != null))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            if (err) Expanded(child: Text(widget.error!, style: AppText.b(12, color: AppColors.red))) else const Spacer(),
            if (widget.counter && widget.maxLength != null)
              Text('${widget.controller.text.length}/${widget.maxLength}', style: AppText.b(11, color: AppColors.muted)),
          ]),
        ),
    ]);
  }
}

/// Indian flag + "+91" prefix (`.cc`).
class CountryCode extends StatelessWidget {
  const CountryCode({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(right: 12),
        margin: const EdgeInsets.only(right: 10),
        decoration: const BoxDecoration(border: Border(right: BorderSide(color: AppColors.line))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              width: 20,
              height: 14,
              child: Column(children: [
                Expanded(child: Container(color: const Color(0xFFFF9933))),
                Expanded(child: Container(color: Colors.white)),
                Expanded(child: Container(color: const Color(0xFF138808))),
              ]),
            ),
          ),
          const SizedBox(width: 6),
          Text('+91', style: AppText.b(15, color: AppColors.ink, w: FontWeight.w600)),
        ]),
      );
}

class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, this.error, this.onChanged, this.autofocus = false, this.suffix, this.enabled = true, this.onSubmitted});
  final TextEditingController controller;
  final String? error;
  final ValueChanged<String>? onChanged;
  final bool autofocus, enabled;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;
  @override
  Widget build(BuildContext context) => AppField(
        controller: controller,
        prefix: const CountryCode(),
        hint: '98765 43210',
        keyboard: TextInputType.phone,
        digitsOnly: true,
        maxLength: 10,
        error: error,
        onChanged: onChanged,
        autofocus: autofocus,
        suffix: suffix,
        enabled: enabled,
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
      );
}

/// Dropdown replacement (`.inp` with chevron) that opens a searchable bottom sheet.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.items,
    required this.labelOf,
    required this.valueOf,
    required this.value,
    required this.onChanged,
    this.hint = 'Select',
    this.title,
    this.error,
    this.search = true,
    this.icon,
  });
  final List<T> items;
  final String Function(T) labelOf;
  final Object? Function(T) valueOf;
  final Object? value;
  final ValueChanged<T> onChanged;
  final String hint;
  final String? title, error, icon;
  final bool search;

  @override
  Widget build(BuildContext context) {
    T? current;
    for (final i in items) {
      if ('${valueOf(i)}' == '$value') current = i;
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
        borderRadius: BorderRadius.circular(AppRadius.field),
        onTap: () async {
          final picked = await pickFromSheet<T>(context, title: title ?? hint, items: items, labelOf: labelOf, search: search, selected: current);
          if (picked != null) onChanged(picked);
        },
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.field),
            border: Border.all(color: error != null ? AppColors.red : AppColors.line, width: 1.5),
          ),
          child: Row(children: [
            if (icon != null) ...[AppIcon(icon!, size: 18, color: AppColors.ink3), const SizedBox(width: 10)],
            Expanded(
              child: Text(current == null ? hint : labelOf(current as T),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.b(14.5, color: current == null ? AppColors.muted : AppColors.ink)),
            ),
            const AppIcon('down', size: 17, color: AppColors.ink3, stroke: 2),
          ]),
        ),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: AppText.b(12, color: AppColors.red))),
    ]);
  }
}

Future<T?> pickFromSheet<T>(BuildContext context, {required String title, required List<T> items, required String Function(T) labelOf, bool search = true, T? selected}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _PickSheet<T>(title: title, items: items, labelOf: labelOf, search: search, selected: selected),
  );
}

class _PickSheet<T> extends StatefulWidget {
  const _PickSheet({required this.title, required this.items, required this.labelOf, required this.search, this.selected});
  final String title;
  final List<T> items;
  final String Function(T) labelOf;
  final bool search;
  final T? selected;
  @override
  State<_PickSheet<T>> createState() => _PickSheetState<T>();
}

class _PickSheetState<T> extends State<_PickSheet<T>> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.items.where((i) => widget.labelOf(i).toLowerCase().contains(q.toLowerCase())).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .75),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: Align(alignment: Alignment.centerLeft, child: Text(widget.title, style: AppText.h(19)))),
          if (widget.search && widget.items.length > 7)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: SearchBox(hint: 'Search', onChanged: (v) => setState(() => q = v), autofocus: false),
            ),
          Flexible(
            child: list.isEmpty
                ? Padding(padding: const EdgeInsets.all(30), child: Text('No results', style: AppText.b(14, color: AppColors.muted)))
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final on = widget.selected != null && widget.labelOf(widget.selected as T) == widget.labelOf(list[i]);
                      return ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        tileColor: on ? AppColors.orangeSoft : null,
                        title: Text(widget.labelOf(list[i]), style: AppText.b(14.5, color: on ? AppColors.orange : AppColors.ink, w: on ? FontWeight.w600 : FontWeight.w500)),
                        trailing: on ? const AppIcon('check', size: 18, color: AppColors.orange, stroke: 2.4) : null,
                        onTap: () => Navigator.pop(context, list[i]),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10, bottom: 18),
        width: 40,
        height: 4,
        decoration: BoxDecoration(color: AppColors.line2, borderRadius: BorderRadius.circular(2)),
      );
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, this.onChanged, this.onTap, this.controller, this.autofocus = false, this.onSubmitted, this.trailing});
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final bool autofocus;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: AppColors.bg2, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const AppIcon('search', size: 18, color: AppColors.muted),
            const SizedBox(width: 10),
            Expanded(
              child: onTap != null
                  ? Text(hint, style: AppText.b(14, color: AppColors.muted))
                  : TextField(
                      controller: controller,
                      autofocus: autofocus,
                      onChanged: onChanged,
                      onSubmitted: onSubmitted,
                      textInputAction: TextInputAction.search,
                      cursorColor: AppColors.orange,
                      style: AppText.b(14, color: AppColors.ink),
                      decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: hint, hintStyle: AppText.b(14, color: AppColors.muted)),
                    ),
            ),
            ?trailing,
          ]),
        ),
      );
}

// ============================================================== states
class Loading extends StatelessWidget {
  const Loading({super.key, this.message});
  final String? message;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6)),
          if (message != null) ...[const SizedBox(height: 12), Text(message!, style: AppText.b(13, color: AppColors.ink3))],
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.icon = 'box', required this.title, this.message, this.action, this.onAction});
  final String icon, title;
  final String? message, action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: AppColors.orangeSoft, borderRadius: BorderRadius.circular(20)),
              alignment: Alignment.center,
              child: AppIcon(icon, size: 28, color: AppColors.orange),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: AppText.h(18)),
            if (message != null) ...[const SizedBox(height: 6), Text(message!, textAlign: TextAlign.center, style: AppText.b(13.5, color: AppColors.ink3, height: 19))],
            if (action != null) ...[const SizedBox(height: 18), AppButton(action!, onTap: onAction, expand: false, height: 46)],
          ]),
        ),
      );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(icon: 'info', title: 'Something went wrong', message: message, action: 'Try again', onAction: onRetry);
}
