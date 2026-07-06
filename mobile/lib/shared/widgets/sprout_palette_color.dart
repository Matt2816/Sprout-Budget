import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';

/// Core palette swatches used by category color pickers — maps to the six
/// accent tokens in `screens-manage-forms.html` (navy, income, slate, gold,
/// plum, expense).
enum SproutPaletteColor {
  navy,
  income,
  slate,
  gold,
  plum,
  expense,
}

extension SproutPaletteColorX on SproutPaletteColor {
  Color resolve(SproutColors colors) {
    return switch (this) {
      SproutPaletteColor.navy => colors.navy,
      SproutPaletteColor.income => colors.income,
      SproutPaletteColor.slate => colors.slate,
      SproutPaletteColor.gold => colors.gold,
      SproutPaletteColor.plum => colors.plum,
      SproutPaletteColor.expense => colors.expense,
    };
  }

  (Color background, Color foreground) tagColors(SproutColors colors) {
    return switch (this) {
      SproutPaletteColor.navy => (colors.navy, colors.navy),
      SproutPaletteColor.income => (colors.incomeTint, colors.income),
      SproutPaletteColor.slate => (colors.slateTint, colors.slate),
      SproutPaletteColor.gold => (colors.goldTint, colors.gold),
      SproutPaletteColor.plum => (colors.plumTint, colors.plum),
      SproutPaletteColor.expense => (colors.expenseTint, colors.expense),
    };
  }
}
