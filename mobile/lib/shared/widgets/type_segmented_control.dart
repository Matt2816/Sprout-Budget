import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// Income / expense type toggle — `.segmented` with `.segment.active.income`
/// / `.segment.active.expense` in `screens-manage-forms.html`.
class SproutTypeSegmentedControl extends StatelessWidget {
  const SproutTypeSegmentedControl({
    super.key,
    required this.isIncome,
    required this.onChanged,
  });

  final bool isIncome;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.paper,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          _Segment(
            label: 'Income',
            selected: isIncome,
            activeBackground: colors.incomeTint,
            activeForeground: colors.income,
            onTap: () => onChanged(true),
          ),
          _Segment(
            label: 'Expense',
            selected: !isIncome,
            activeBackground: colors.expenseTint,
            activeForeground: colors.expense,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.activeBackground,
    required this.activeForeground,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeBackground;
  final Color activeForeground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 38),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? activeBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: SproutFonts.body(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? activeForeground : colors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}
