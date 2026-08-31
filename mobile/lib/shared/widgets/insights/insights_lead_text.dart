import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

/// One-line summary sentence — `.insights-lead` in `screens-insights.html`.
class InsightsLeadText extends StatelessWidget {
  const InsightsLeadText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: SproutFonts.body(
          fontSize: 13,
          color: colors.inkSoft,
          height: 1.45,
        ),
      ),
    );
  }
}
