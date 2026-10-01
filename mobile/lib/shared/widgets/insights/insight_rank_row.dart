import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import '../../../features/insights/data/insights_models.dart';

/// Ranked insight row with chevron — `.rank-row` in `screens-insights.html`.
class InsightRankRow extends StatelessWidget {
  const InsightRankRow({
    super.key,
    required this.entry,
    this.rank,
    this.onTap,
  });

  final InsightRankEntry entry;
  final int? rank;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final barColor = entry.color ?? colors.navy;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (rank != null) ...[
                  SizedBox(
                    width: 18,
                    child: Text(
                      '$rank',
                      style: SproutFonts.mono(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: colors.inkSoft,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SproutFonts.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatCurrencyCompact(entry.amount),
                  style: SproutFonts.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: colors.inkSoft.withValues(alpha: 0.55),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: entry.share.clamp(0, 1),
                minHeight: 4,
                backgroundColor: colors.hair,
                color: barColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card wrapper for ranked rows — `.rank-card` in `screens-insights.html`.
class InsightRankCard extends StatelessWidget {
  const InsightRankCard({
    super.key,
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.hair),
            children[i],
          ],
        ],
      ),
    );
  }
}
