import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import 'budget_bar.dart';
import 'sprout_icon_button.dart';

/// Category list row with budget progress — `.category-row` in
/// `screens-manage-forms.html`.
class CategoryRow extends StatelessWidget {
  const CategoryRow({
    super.key,
    required this.name,
    required this.icon,
    required this.iconColor,
    required this.spent,
    required this.limit,
    required this.status,
    this.overAmount,
    this.onEdit,
    this.onDelete,
  });

  final String name;
  final IconData icon;
  final Color iconColor;
  final double spent;
  final double limit;
  final BudgetFillStatus status;
  final double? overAmount;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final formatter = NumberFormat('#,##0', 'en_US');
    final fraction = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
    final fillColor = switch (status) {
      BudgetFillStatus.ok => colors.income,
      BudgetFillStatus.warn => colors.gold,
      BudgetFillStatus.over => colors.expense,
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 17, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: SproutFonts.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '\$${formatter.format(spent)} spent',
                        style: SproutFonts.mono(
                          fontSize: 10.5,
                          color: colors.inkSoft,
                        ),
                      ),
                      Text(
                        'of \$${formatter.format(limit)}',
                        style: SproutFonts.mono(
                          fontSize: 10.5,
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
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: colors.expense,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SproutIconButton(
                  icon: Icons.edit_outlined,
                  onTap: onEdit,
                ),
                if (onDelete != null) ...[
                  const SizedBox(width: 6),
                  SproutIconButton(
                    icon: Icons.delete_outline_rounded,
                    iconColor: colors.expense,
                    onTap: onDelete,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
