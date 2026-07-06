import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

enum SproutButtonVariant { primary, secondary, danger }

/// Modal / form action button — `.btn` variants in `css_components.css`.
class SproutButton extends StatelessWidget {
  const SproutButton({
    super.key,
    required this.label,
    required this.variant,
    this.onPressed,
    this.expanded = true,
  });

  final String label;
  final SproutButtonVariant variant;
  final VoidCallback? onPressed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    final (background, foreground, border) = switch (variant) {
      SproutButtonVariant.primary => (colors.navy, Colors.white, colors.navy),
      SproutButtonVariant.secondary => (colors.paper, colors.ink, colors.hair),
      SproutButtonVariant.danger => (colors.expense, Colors.white, colors.expense),
    };

    final button = Material(
      color: background,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: variant == SproutButtonVariant.secondary
                ? Border.all(color: border)
                : null,
          ),
          child: Text(
            label,
            style: SproutFonts.body(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ),
      ),
    );

    return expanded ? Expanded(child: button) : button;
  }
}
