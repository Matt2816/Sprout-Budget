import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Uppercase source badge — matches `.tx-source` in `css_components.css`.
class SourceChip extends StatelessWidget {
  const SourceChip({
    super.key,
    required this.label,
    this.foreground,
    this.borderColor,
  });

  final String label;
  final Color? foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final fg = foreground ?? colors.inkSoft;
    final border = borderColor ?? colors.hair;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label.toUpperCase(),
        style: SproutFonts.mono(
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.24,
        ),
      ),
    );
  }
}

/// Category pill — matches `.cat-tag` in `css_components.css`.
class CatTag extends StatelessWidget {
  const CatTag({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: SproutFonts.body(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
