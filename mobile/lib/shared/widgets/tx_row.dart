import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import 'source_chip.dart';

/// Presentation data for a [TxRow].
@immutable
class TxRowData {
  const TxRowData({
    required this.name,
    required this.amount,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    this.category,
    this.categoryBackground,
    this.categoryForeground,
    this.source,
    this.needsReview = false,
    this.dashedReviewIcon = false,
  });

  final String name;
  final double amount;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final String? category;
  final Color? categoryBackground;
  final Color? categoryForeground;
  final String? source;
  final bool needsReview;
  final bool dashedReviewIcon;
}

/// Transaction list row — matches `.tx-row` in `css_components.css`.
class TxRow extends StatelessWidget {
  const TxRow({super.key, required this.data, this.compact = false});

  final TxRowData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final amountColor =
        data.amount >= 0 ? colors.income : colors.expense;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: compact
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: data.dashedReviewIcon
                    ? colors.paper
                    : data.iconBackground,
                borderRadius: BorderRadius.circular(10),
                border: data.dashedReviewIcon
                    ? Border.all(color: colors.gold, width: 1.5)
                    : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                data.icon,
                size: 17,
                color: data.iconForeground,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    data.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SproutFonts.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  if (_hasMeta) ...[
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (data.category != null &&
                            data.categoryBackground != null &&
                            data.categoryForeground != null)
                          CatTag(
                            label: data.category!,
                            background: data.categoryBackground!,
                            foreground: data.categoryForeground!,
                          ),
                        if (data.needsReview)
                          SourceChip(
                            label: 'NEEDS REVIEW',
                            foreground: colors.gold,
                            borderColor: colors.gold,
                          )
                        else if (data.source != null)
                          SourceChip(label: data.source!),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatSignedAmount(data.amount),
              style: SproutFonts.mono(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _hasMeta =>
      data.category != null || data.source != null || data.needsReview;
}

/// Date group header — matches `.eyebrow-sm` section labels on Transactions.
class TxDateHeader extends StatelessWidget {
  const TxDateHeader({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        label.toUpperCase(),
        style: SproutFonts.mono(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.7,
          color: colors.inkSoft,
        ),
      ),
    );
  }
}
