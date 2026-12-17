import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';

/// Direction C hub hero — total + eyebrow + meta (no charts).
class InsightsHubHero extends StatelessWidget {
  const InsightsHubHero({
    super.key,
    required this.eyebrow,
    required this.amount,
    required this.meta,
    this.amountColor,
    this.rateLabel,
  });

  final String eyebrow;
  final double amount;
  final String meta;
  final Color? amountColor;
  final String? rateLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: SproutFonts.mono(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: colors.inkSoft,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatCurrency(amount),
          style: SproutFonts.display(
            fontSize: 34,
            fontWeight: FontWeight.w600,
            color: amountColor ?? colors.expense,
            height: 1.05,
          ),
        ),
        if (rateLabel != null) ...[
          const SizedBox(height: 4),
          Text(
            rateLabel!,
            style: SproutFonts.mono(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.income,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          meta,
          style: SproutFonts.body(
            fontSize: 12,
            color: colors.inkSoft,
          ),
        ),
      ],
    );
  }
}
