import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';

/// Compact segmented control for Insights sticky chrome — matches
/// `.insights-sticky .segment` in `screens-insights.html`.
class InsightsCompactSegmented extends StatelessWidget {
  const InsightsCompactSegmented({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 28),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedIndex >= 0 && selectedIndex == i ? colors.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: selectedIndex >= 0 && selectedIndex == i
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SproutFonts.body(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: selectedIndex >= 0 && selectedIndex == i ? colors.ink : colors.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
