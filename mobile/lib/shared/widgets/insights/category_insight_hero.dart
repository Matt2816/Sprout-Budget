import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import 'insight_sparkline.dart';

/// Category drill hero — `.category-detail-hero` in `screens-insights.html`.
class CategoryInsightHero extends StatelessWidget {
  const CategoryInsightHero({
    super.key,
    required this.totalSpent,
    required this.shareLabel,
    required this.sparklineValues,
    required this.sparklineMonths,
    this.sparklineColor,
  });

  final double totalSpent;
  final String shareLabel;
  final List<double> sparklineValues;
  final List<String> sparklineMonths;
  final Color? sparklineColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatCurrency(totalSpent),
            style: SproutFonts.display(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: colors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            shareLabel,
            style: SproutFonts.body(
              fontSize: 12,
              color: colors.inkSoft,
            ),
          ),
          InsightSparkline(
            values: sparklineValues,
            monthLabels: sparklineMonths,
            color: sparklineColor,
          ),
        ],
      ),
    );
  }
}
