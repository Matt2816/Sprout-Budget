import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import 'insights_chart_data.dart';

/// Avg / peak summary row — `.month-summary` in `screens-insights.html`.
class TrendChartStats extends StatelessWidget {
  const TrendChartStats({
    super.key,
    required this.values,
    required this.labels,
    this.periodSuffix = '/mo',
    this.marginTop = 0,
  });

  final List<double> values;
  final List<String> labels;
  final String periodSuffix;
  final double marginTop;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final stats = computeTrendStats(values);
    final peakLabel = peakLabelForStats(labels, stats);

    if (stats.average <= 0 && stats.peak <= 0) {
      return const SizedBox.shrink();
    }

    final avgText = formatCurrency(stats.average);
    final peakText = peakLabel.isNotEmpty
        ? '$peakLabel ${formatCurrency(stats.peak)}'
        : formatCurrency(stats.peak);

    return Padding(
      padding: EdgeInsets.only(top: marginTop),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Avg ',
              style: SproutFonts.body(fontSize: 11, color: colors.inkSoft),
            ),
            TextSpan(
              text: '$avgText$periodSuffix',
              style: SproutFonts.body(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            TextSpan(
              text: ' · Peak ',
              style: SproutFonts.body(fontSize: 11, color: colors.inkSoft),
            ),
            TextSpan(
              text: peakText,
              style: SproutFonts.body(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
