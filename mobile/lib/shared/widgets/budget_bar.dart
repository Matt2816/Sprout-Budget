import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';

/// Budget bar fill state — `.budget-fill.ok|warn|over` in `css_components.css`.
enum BudgetFillStatus { ok, warn, over }

/// Horizontal budget progress track with a colored fill.
class BudgetProgressTrack extends StatelessWidget {
  const BudgetProgressTrack({
    super.key,
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
    this.height = 7,
  });

  final double fraction;
  final Color trackColor;
  final Color fillColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: trackColor),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              heightFactor: 1,
              child: ColoredBox(color: fillColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// Single category budget progress row — matches `.budget-row` in
/// `css_components.css`.
class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.name,
    required this.spent,
    required this.limit,
    required this.fillColor,
    this.overAmount,
  });

  final String name;
  final double spent;
  final double limit;
  final Color fillColor;
  final double? overAmount;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final spentAmount = spent.abs();
    final fraction =
        limit > 0 ? (spentAmount / limit).clamp(0.0, 1.0) : 0.0;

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
                formatBudgetProgress(spentAmount, limit),
                style: SproutFonts.mono(
                  fontSize: 11,
                  color: colors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          BudgetProgressTrack(
            fraction: fraction,
            trackColor: colors.hair,
            fillColor: fillColor,
          ),
          if (overAmount != null) ...[
            const SizedBox(height: 5),
            Text(
              formatOverBudget(overAmount!),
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
