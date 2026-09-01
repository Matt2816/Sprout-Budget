import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../features/insights/insights_state.dart';
import 'insights_cal_button.dart';
import 'insights_compact_segmented.dart';

/// Sticky header — `.insights-sticky` in `screens-insights.html`.
class InsightsStickyHeader extends StatelessWidget {
  const InsightsStickyHeader({
    super.key,
    required this.rangeState,
    required this.onRangeSegmentChanged,
    required this.onLensChanged,
    required this.onDateRangeTap,
    this.showBack = false,
    this.title = 'Insights',
    this.onBack,
  });

  final InsightsUiState rangeState;
  final ValueChanged<int> onRangeSegmentChanged;
  final ValueChanged<int> onLensChanged;
  final VoidCallback onDateRangeTap;
  final bool showBack;
  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.hair)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBack)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 34),
                    icon: const Icon(Icons.chevron_left_rounded, size: 26),
                    onPressed: onBack,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      style: SproutFonts.body(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  InsightsCalButton(onTap: onDateRangeTap),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: SproutFonts.body(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        height: 1.2,
                      ),
                    ),
                  ),
                  InsightsCalButton(onTap: onDateRangeTap),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: InsightsCompactSegmented(
                  labels: const ['Month', '12 mo', 'All'],
                  selectedIndex: rangeState.segmentedRangeIndex,
                  onSelected: onRangeSegmentChanged,
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 108,
                child: InsightsCompactSegmented(
                  labels: const ['Spend', 'Surplus'],
                  selectedIndex: rangeState.lensIndex,
                  onSelected: onLensChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
