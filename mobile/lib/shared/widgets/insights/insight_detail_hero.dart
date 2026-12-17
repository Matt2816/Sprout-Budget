import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';

/// List-first hero for category / merchant drill — no charts (Direction C).
class InsightDetailHero extends StatelessWidget {
  const InsightDetailHero({
    super.key,
    required this.total,
    required this.subtitle,
    this.eyebrow,
    this.amountColor,
    // Kept for call-site compatibility; charts removed per Direction C.
    this.chartSubtitle = '',
    this.trendValues = const [],
    this.trendLabels = const [],
    this.legendLabel = '',
    this.trendColor,
    this.chartStatsSuffix = '/mo',
  });

  final double total;
  final String subtitle;
  final String? eyebrow;
  final Color? amountColor;
  final String chartSubtitle;
  final List<double> trendValues;
  final List<String> trendLabels;
  final String legendLabel;
  final Color? trendColor;
  final String chartStatsSuffix;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!,
            style: SproutFonts.mono(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: colors.inkSoft,
            ),
          ),
          const SizedBox(height: 4),
        ],
        Text(
          formatCurrency(total),
          style: SproutFonts.display(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: amountColor ?? colors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: SproutFonts.body(
            fontSize: 12,
            color: colors.inkSoft,
          ),
        ),
      ],
    );
  }
}
