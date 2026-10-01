import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';

/// Surplus hero card — `.surplus-hero-card` in `screens-insights.html`.
class SurplusHeroCard extends StatelessWidget {
  const SurplusHeroCard({
    super.key,
    required this.surplus,
    required this.note,
    this.observation,
  });

  final double surplus;
  final String note;
  final String? observation;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SURPLUS',
            style: SproutFonts.mono(
              fontSize: 10,
              letterSpacing: 0.8,
              color: colors.inkSoft,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatSignedAmount(surplus),
            style: SproutFonts.display(
              fontSize: 32,
              color: surplus >= 0 ? colors.income : colors.expense,
              letterSpacing: -0.32,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            note,
            style: SproutFonts.body(
              fontSize: 12.5,
              color: colors.inkSoft,
              height: 1.45,
            ),
          ),
          if (observation != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.hair)),
              ),
              child: Text(
                observation!,
                style: SproutFonts.body(
                  fontSize: 11.5,
                  color: colors.inkSoft,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
