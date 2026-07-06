import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sprout Budget type system.
///
/// Source of truth: `--font-display` (Fraunces), `--font-body` (Inter),
/// `--font-mono` (IBM Plex Mono) in `brand/sprout/designV1/css_tokens.css`.
/// Money values always use [mono] with tabular figures so digits align in
/// stacked amount columns.
abstract final class SproutFonts {
  /// Headline / hero numerals — `--font-display`.
  static TextStyle display({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// UI copy — `--font-body`.
  static TextStyle body({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Money, badges, eyebrows — `--font-mono`, always tabular.
  static TextStyle mono({
    double? fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
