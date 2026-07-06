import 'package:flutter/material.dart';

import 'sprout_colors.dart';
import 'sprout_fonts.dart';

/// Builds the light/dark [ThemeData] for the app, wiring [SproutColors] in
/// as a [ThemeExtension] so every screen/widget can read tokens instead of
/// hardcoding hex values.
abstract final class SproutTheme {
  static ThemeData light() => _build(SproutColors.light, Brightness.light);

  static ThemeData dark() => _build(SproutColors.dark, Brightness.dark);

  static ThemeData _build(SproutColors colors, Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: colors.navy,
      brightness: brightness,
      primary: colors.navy,
      onPrimary: colors.card,
      surface: colors.card,
      onSurface: colors.ink,
      error: colors.expense,
    );

    final bodyFont = SproutFonts.body(color: colors.ink);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.paper,
      canvasColor: colors.paper,
      cardColor: colors.card,
      dividerColor: colors.hair,
      splashFactory: InkRipple.splashFactory,
      fontFamily: bodyFont.fontFamily,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.paper,
        foregroundColor: colors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: SproutFonts.body(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: colors.ink,
        ),
      ),
      textTheme: TextTheme(
        bodyMedium: bodyFont,
        bodyLarge: SproutFonts.body(fontSize: 15, color: colors.ink),
        bodySmall: SproutFonts.body(fontSize: 12, color: colors.inkSoft),
        titleLarge: SproutFonts.display(fontSize: 32, color: colors.ink),
        titleMedium: SproutFonts.display(fontSize: 17, color: colors.ink),
      ),
      extensions: [colors],
    );
  }
}
