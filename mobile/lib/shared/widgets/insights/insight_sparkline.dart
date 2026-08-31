import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

/// Six-bar mini chart — `.sparkline-wrap` / `.spark-bar` in `screens-insights.html`.
/// Each bar is this category's spending in that calendar month (last six months).
class InsightSparkline extends StatelessWidget {
  const InsightSparkline({
    super.key,
    required this.values,
    required this.monthLabels,
    this.color,
  });

  final List<double> values;
  final List<String> monthLabels;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final barColor = color ?? colors.gold;
    final data = values.length >= 6 ? values.sublist(values.length - 6) : values;
    final labels = monthLabels.length >= 6
        ? monthLabels.sublist(monthLabels.length - 6)
        : monthLabels;
    final max = data.fold<double>(0, (a, b) => a > b ? a : b);
    final hasAnySpend = data.any((value) => value > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          'Monthly spend · last 6 months',
          style: SproutFonts.body(
            fontSize: 11,
            color: colors.inkSoft,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 36,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: FractionallySizedBox(
                      heightFactor: _barHeight(data[i], max, hasAnySpend),
                      alignment: Alignment.bottomCenter,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: data[i] > 0
                              ? barColor.withValues(alpha: 0.75)
                              : colors.hair,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (labels.length == data.length) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              for (final label in labels)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SproutFonts.mono(
                      fontSize: 10,
                      color: colors.inkSoft,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  double _barHeight(double value, double max, bool hasAnySpend) {
    if (value <= 0 || max <= 0) {
      return hasAnySpend ? 0.04 : 0;
    }
    return (value / max).clamp(0.12, 1.0);
  }
}
