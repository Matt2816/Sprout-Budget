import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import '../../../features/insights/data/insights_models.dart';
import '../../../features/insights/insights_state.dart';
import 'insight_rank_row.dart';

/// Unified period-compare card for Direction C (totals + sentence + deltas).
class InsightsCompareCard extends StatelessWidget {
  const InsightsCompareCard({
    super.key,
    required this.compare,
    required this.lens,
    required this.preset,
    required this.onRowTap,
  });

  final InsightsCompare compare;
  final InsightsLens lens;
  final InsightsPreset preset;
  final void Function(InsightRankEntry entry) onRowTap;

  @override
  Widget build(BuildContext context) {
    if (!compare.available || compare.current == null || compare.prior == null) {
      return const SizedBox.shrink();
    }

    final colors = context.sproutColors;
    final isSpend = lens == InsightsLens.spend;
    final currentAmount =
        isSpend ? compare.current!.expenses : compare.current!.surplus;
    final priorAmount =
        isSpend ? compare.prior!.expenses : compare.prior!.surplus;
    final delta = isSpend
        ? (compare.spendDelta ?? 0)
        : (compare.surplusDelta ?? 0);
    final rows = isSpend ? compare.categoryDeltas : compare.incomeSourceDeltas;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            compare.label ?? 'Compared to prior period',
            style: SproutFonts.mono(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: colors.inkSoft,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _CompareCol(
                  whenLabel: _currentWhenLabel(isSpend),
                  whenSub: _sideSubLabel(compare.current!),
                  amount: currentAmount,
                  emphasize: true,
                  teal: !isSpend,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: colors.hair,
              ),
              Expanded(
                child: _CompareCol(
                  whenLabel: _priorWhenLabel(isSpend),
                  whenSub: _sideSubLabel(compare.prior!),
                  amount: priorAmount,
                  emphasize: false,
                  teal: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              style: SproutFonts.body(
                fontSize: 13,
                color: colors.ink,
                height: 1.35,
              ),
              children: [
                TextSpan(text: isSpend ? 'You spent ' : 'You kept '),
                TextSpan(
                  text: _sentenceDelta(delta),
                  style: SproutFonts.mono(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _sentenceColor(colors, delta, isSpend),
                  ),
                ),
                TextSpan(text: ' than ${_thanClause()}.'),
              ],
            ),
          ),
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: colors.hair),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isSpend
                        ? 'Where the change came from'
                        : 'Where income changed',
                    style: SproutFonts.body(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
                Text(
                  'tap for txs',
                  style: SproutFonts.mono(
                    fontSize: 9.5,
                    color: colors.inkSoft,
                  ),
                ),
              ],
            ),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: colors.hair),
              InsightRankRow(
                entry: rows[i],
                rank: i + 1,
                mode: InsightRankMode.delta,
                onTap: () => onRowTap(rows[i]),
              ),
            ],
          ],
        ],
      ),
    );
  }

  String _currentWhenLabel(bool isSpend) {
    if (preset == InsightsPreset.thisMonth) {
      return isSpend
          ? 'This month · ${_monthShort(compare.current!.from)}'
          : 'Kept · ${_monthShort(compare.current!.from)}';
    }
    return isSpend ? 'This range' : 'Kept · this range';
  }

  String _priorWhenLabel(bool isSpend) {
    if (preset == InsightsPreset.thisMonth) {
      return isSpend
          ? 'Last month · ${_monthShort(compare.prior!.from)}'
          : 'Kept · ${_monthShort(compare.prior!.from)}';
    }
    return isSpend ? 'Prior period' : 'Kept · prior';
  }

  String? _sideSubLabel(InsightsCompareSide side) {
    if (preset == InsightsPreset.thisMonth) return null;
    return _shortRange(side.from, side.to);
  }

  String _thanClause() {
    if (preset == InsightsPreset.thisMonth) {
      return DateFormat('MMMM').format(DateTime.parse(compare.prior!.from));
    }
    return 'the prior period';
  }

  static String _monthShort(String isoDate) {
    final date = DateTime.tryParse(isoDate);
    if (date == null) return '';
    return DateFormat('MMM').format(date);
  }

  static String _shortRange(String from, String to) {
    final start = DateTime.tryParse(from);
    final end = DateTime.tryParse(to);
    if (start == null || end == null) return '';
    final sameYear = start.year == end.year;
    final startFmt = DateFormat(sameYear ? "MMM d" : "MMM d ''yy");
    final endFmt = DateFormat(sameYear ? 'MMM d' : "MMM d ''yy");
    return '${startFmt.format(start)} – ${endFmt.format(end)}';
  }

  static String _sentenceDelta(double delta) {
    final abs = formatCurrency(delta.abs());
    if (delta.abs() < 0.005) return 'the same';
    if (delta > 0) return '$abs more';
    return '$abs less';
  }

  static Color _sentenceColor(SproutColors colors, double delta, bool isSpend) {
    if (delta.abs() < 0.005) return colors.inkSoft;
    if (isSpend) {
      return delta > 0 ? colors.expense : colors.income;
    }
    return delta > 0 ? colors.income : colors.expense;
  }
}

class _CompareCol extends StatelessWidget {
  const _CompareCol({
    required this.whenLabel,
    required this.amount,
    required this.emphasize,
    required this.teal,
    this.whenSub,
  });

  final String whenLabel;
  final String? whenSub;
  final double amount;
  final bool emphasize;
  final bool teal;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: SproutFonts.mono(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: teal ? colors.income : (emphasize ? colors.navy : colors.inkSoft),
            ),
            children: [
              TextSpan(text: whenLabel),
              if (whenSub != null)
                TextSpan(
                  text: '\n$whenSub',
                  style: SproutFonts.mono(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: colors.inkSoft,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatCurrency(amount),
          style: SproutFonts.display(
            fontSize: emphasize ? 24 : 20,
            fontWeight: FontWeight.w600,
            color: teal
                ? colors.income
                : (emphasize ? colors.ink : colors.inkSoft),
          ),
        ),
      ],
    );
  }
}
