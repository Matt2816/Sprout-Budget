import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Small uppercase frequency chip — matches `.freq-badge` in
/// `css_components.css` (e.g. `MONTHLY`, `WEEKLY`).
class FreqBadge extends StatelessWidget {
  const FreqBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: SproutFonts.mono(fontSize: 9, color: colors.inkSoft),
      ),
    );
  }
}
