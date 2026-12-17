import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../features/insights/insights_state.dart';
import 'insights_cal_button.dart';
import 'insights_compact_segmented.dart';

/// Sticky header — title, presets, optional custom range pill, lens bar.
class InsightsStickyHeader extends StatelessWidget {
  const InsightsStickyHeader({
    super.key,
    required this.rangeState,
    required this.onRangeSegmentChanged,
    required this.onLensChanged,
    required this.onDateRangeTap,
    this.onClearCustom,
    this.showBack = false,
    this.title = 'Insights',
    this.onBack,
    this.showLens = true,
  });

  final InsightsUiState rangeState;
  final ValueChanged<int> onRangeSegmentChanged;
  final ValueChanged<int> onLensChanged;
  final VoidCallback onDateRangeTap;
  final VoidCallback? onClearCustom;
  final bool showBack;
  final String title;
  final VoidCallback? onBack;
  final bool showLens;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final custom = rangeState.isCustomRange;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border(bottom: BorderSide(color: colors.hair)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                if (showBack) ...[
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 34),
                    icon: const Icon(Icons.chevron_left_rounded, size: 26),
                    onPressed: onBack,
                  ),
                  const SizedBox(width: 6),
                ],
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
                InsightsCalButton(
                  onTap: onDateRangeTap,
                  isActive: custom,
                ),
              ],
            ),
          ),
          InsightsCompactSegmented(
            labels: const ['Month', '12 mo', 'All'],
            selectedIndex: rangeState.segmentedRangeIndex,
            onSelected: onRangeSegmentChanged,
          ),
          if (custom) ...[
            const SizedBox(height: 8),
            _CustomRangePill(
              label: rangeState.customRangePillLabel(),
              onClear: onClearCustom,
            ),
          ],
          if (showLens) ...[
            const SizedBox(height: 8),
            _LensBar(
              selectedIndex: rangeState.lensIndex,
              onSelected: onLensChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomRangePill extends StatelessWidget {
  const _CustomRangePill({required this.label, this.onClear});

  final String label;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.navy.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SproutFonts.mono(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colors.navy,
              ),
            ),
          ),
          if (onClear != null)
            InkWell(
              onTap: onClear,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: colors.navy,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LensBar extends StatelessWidget {
  const _LensBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _LensSeg(
              label: 'Spend',
              selected: selectedIndex == 0,
              selectedColor: colors.navy,
              onTap: () => onSelected(0),
            ),
          ),
          Expanded(
            child: _LensSeg(
              label: 'Surplus',
              selected: selectedIndex == 1,
              selectedColor: colors.income,
              onTap: () => onSelected(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _LensSeg extends StatelessWidget {
  const _LensSeg({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Material(
      color: selected ? selectedColor : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Center(
          child: Text(
            label,
            style: SproutFonts.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : colors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}
