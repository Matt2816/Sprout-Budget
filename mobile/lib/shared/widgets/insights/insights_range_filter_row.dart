import 'package:flutter/material.dart';

import '../chip_select_row.dart';
import 'insights_cal_button.dart';

/// Period chips + inline calendar — `.insights-filter-row` in
/// `screens-insights.html`.
class InsightsRangeFilterRow extends StatelessWidget {
  const InsightsRangeFilterRow({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onDateTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onDateTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: SproutChipSelect<int>(
            options: const [0, 1, 2],
            selected: selectedIndex,
            labelBuilder: (i) => switch (i) {
              0 => 'Month',
              1 => '12 mo',
              _ => 'All',
            },
            onSelected: onSelected,
          ),
        ),
        const SizedBox(width: 8),
        InsightsCalButton(small: true, onTap: onDateTap),
      ],
    );
  }
}
