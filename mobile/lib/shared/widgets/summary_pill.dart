import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';

/// Which temperature a [SummaryPill] uses — income (teal) or expense (rust).
/// Sprout never uses a red/green stoplight pairing.
enum SummaryPillKind { income, expense }

/// A single stat pill — matches `.pill.income` / `.pill.expense` in
/// `css_components.css`.
class SummaryPill extends StatelessWidget {
  const SummaryPill({
    super.key,
    required this.kind,
    required this.label,
    required this.amount,
    this.compact = false,
  });

  final SummaryPillKind kind;
  final String label;
  final double amount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final isIncome = kind == SummaryPillKind.income;
    final background = isIncome ? colors.incomeTint : colors.expenseTint;
    final foreground = isIncome ? colors.income : colors.expense;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: SproutFonts.body(
                fontSize: 11,
                color: foreground.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              compact
                  ? formatSignedAmountCompact(amount)
                  : formatSignedAmount(amount),
              style: SproutFonts.mono(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays out two (or more) [SummaryPill]s side by side — matches `.pill-row`.
class SummaryPillRow extends StatelessWidget {
  const SummaryPillRow({super.key, required this.pills});

  final List<SummaryPill> pills;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < pills.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          pills[i],
        ],
      ],
    );
  }
}
