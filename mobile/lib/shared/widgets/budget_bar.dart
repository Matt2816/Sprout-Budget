import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';

/// Budget bar fill state — `.budget-fill.ok|warn|over` in `css_components.css`.
enum BudgetFillStatus { ok, warn, over }

/// Single category budget progress row — matches `.budget-row` in
/// `css_components.css`.
class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.name,
    required this.spent,
    required this.limit,
    required this.status,
    this.overAmount,
  });

  final String name;
  final double spent;
  final double limit;
  final BudgetFillStatus status;
  final double? overAmount;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final fraction = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final fillColor = switch (status) {
      BudgetFillStatus.ok => colors.income,
      BudgetFillStatus.warn => colors.gold,
      BudgetFillStatus.over => colors.expense,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                name,
                style: SproutFonts.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              Text(
                formatBudgetProgress(spent, limit),
                style: SproutFonts.mono(
                  fontSize: 11,
                  color: colors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: ColoredBox(
                color: colors.hair,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fraction,
                    child: ColoredBox(color: fillColor),
                  ),
                ),
              ),
            ),
          ),
          if (overAmount != null) ...[
            const SizedBox(height: 5),
            Text(
              '\$${overAmount!.toStringAsFixed(0)} over budget',
              style: SproutFonts.body(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: colors.expense,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
