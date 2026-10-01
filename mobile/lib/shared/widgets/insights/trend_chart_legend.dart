import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

/// One row in `.trend-legend` — swatch, label, and bold stat.
@immutable
class TrendChartLegendItem {
  const TrendChartLegendItem({
    required this.color,
    required this.label,
    required this.stat,
  });

  final Color color;
  final String label;
  final String stat;
}

/// Dual or single trend legend — `.trend-legend` in `screens-insights.html`.
class TrendChartLegend extends StatelessWidget {
  const TrendChartLegend({
    super.key,
    required this.items,
    this.paddingTop = 0,
  });

  final List<TrendChartLegendItem> items;
  final double paddingTop;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Padding(
      padding: EdgeInsets.only(top: paddingTop),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          for (final item in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 18,
                  height: 3,
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${item.label} ',
                        style: SproutFonts.body(
                          fontSize: 11,
                          color: colors.inkSoft,
                        ),
                      ),
                      TextSpan(
                        text: item.stat,
                        style: SproutFonts.body(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: colors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
