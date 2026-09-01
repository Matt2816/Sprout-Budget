import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import 'insights_chart_data.dart';
import 'trend_chart_legend.dart';
import 'trend_chart_stats.dart';
import 'trend_line_chart.dart';

/// Shared hero for category + merchant drill-down — `.category-detail-hero`.
class InsightDetailHero extends StatelessWidget {
  const InsightDetailHero({
    super.key,
    required this.total,
    required this.subtitle,
    required this.chartSubtitle,
    required this.trendValues,
    required this.trendLabels,
    required this.legendLabel,
    required this.trendColor,
    this.chartStatsSuffix = '/mo',
  });

  final double total;
  final String subtitle;
  final String chartSubtitle;
  final List<double> trendValues;
  final List<String> trendLabels;
  final String legendLabel;
  final Color trendColor;
  final String chartStatsSuffix;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final stats = computeTrendStats(trendValues);
    final avgStat = stats.average > 0
        ? '${formatCurrency(stats.average)} avg$chartStatsSuffix'
        : '—';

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
            formatCurrency(total),
            style: SproutFonts.display(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: colors.ink,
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
          const SizedBox(height: 12),
          Text(
            chartSubtitle,
            style: SproutFonts.body(
              fontSize: 11,
              color: colors.inkSoft,
            ),
          ),
          TrendChartStats(
            values: trendValues,
            labels: trendLabels,
            periodSuffix: chartStatsSuffix,
            marginTop: 4,
          ),
          const SizedBox(height: 4),
          TrendLineChart(
            values: trendValues,
            xLabels: trendLabels,
            lineColor: trendColor,
            dotMode: TrendDotMode.peakHighlighted,
            showYAxisLabels: trendValues.any((v) => v > 0),
            backgroundColor: colors.card,
          ),
          TrendChartLegend(
            paddingTop: 10,
            items: [
              TrendChartLegendItem(
                color: trendColor,
                label: legendLabel,
                stat: avgStat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
