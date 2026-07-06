import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Lowercase "sprout" wordmark + optional tagline — brand §4 in DESIGN.md.
class SproutWordmark extends StatelessWidget {
  const SproutWordmark({
    super.key,
    this.showTagline = true,
    this.compact = false,
  });

  final bool showTagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 36 : 44,
              height: compact ? 36 : 44,
              decoration: BoxDecoration(
                color: colors.incomeTint,
                borderRadius: BorderRadius.circular(compact ? 11 : 13),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.eco_outlined,
                size: compact ? 20 : 24,
                color: colors.income,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'sprout',
              style: SproutFonts.display(
                fontSize: compact ? 28 : 34,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 8),
          Text(
            'Grow into your budget.',
            style: SproutFonts.body(
              fontSize: compact ? 12 : 13.5,
              color: colors.inkSoft,
            ),
          ),
        ],
      ],
    );
  }
}
