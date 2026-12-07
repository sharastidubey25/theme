import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette of the v2 designs (design-html/_generators/gen_home_v2.py, gen_flows_v2.py).
abstract final class AppColors {
  static const ink = Color(0xFF0B1220);
  static const ink2 = Color(0xFF1E293B);
  static const ink3 = Color(0xFF475569);
  static const muted = Color(0xFF94A3B8);
  static const orange = Color(0xFFFF6A00);
  static const orange2 = Color(0xFFFF8A1F);
  static const orangeSoft = Color(0xFFFFF4EC);
  static const orangeRing = Color(0x1AFF6A00);
  static const line = Color(0xFFEEF0F4);
  static const line2 = Color(0xFFD5DBE5);
  static const bg2 = Color(0xFFF6F7F9);
  static const disabled = Color(0xFFE2E8F0);
  static const green = Color(0xFF16A34A);
  static const greenSoft = Color(0xFFDCFCE7);
  static const greenSofter = Color(0xFFF0FDF4);

  /// Sell e-waste screen — dark green header, mint cards, green accents (design-html/06-ewaste.html).
  static const ewGreen = Color(0xFF16A34A);
  static const ewMint = Color(0xFFDCFCE7);
  static const ewMint2 = Color(0xFFC3EBD2);
  static const ewDark = Color(0xFF16A34A);
  static const ewDark2 = Color(0xFF1BB257);
  static const blue = Color(0xFF2563EB);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEE2E2);
  static const amber = Color(0xFFB45309);
  static const amberSoft = Color(0xFFFEF3C7);
  static const navy = Color(0xFF1A2540);
  static const page = Colors.white;
}

abstract final class AppText {
  static TextStyle h(double size, {Color color = AppColors.ink, double? height, FontWeight w = FontWeight.w800}) =>
      GoogleFonts.manrope(fontSize: size, fontWeight: w, color: color, height: height == null ? null : height / size);

  static TextStyle b(double size, {Color color = AppColors.ink2, FontWeight w = FontWeight.w400, double? height, TextDecoration? deco}) =>
      GoogleFonts.inter(fontSize: size, fontWeight: w, color: color, height: height == null ? null : height / size, decoration: deco, decorationColor: color);

  static TextStyle mono(double size, {Color color = AppColors.ink}) =>
      GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: FontWeight.w600, color: color, letterSpacing: .5);
}

abstract final class AppRadius {
  static const field = 14.0;
  static const card = 18.0;
  static const button = 16.0;
}
