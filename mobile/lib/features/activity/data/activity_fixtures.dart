import '../../../core/theme/sprout_colors.dart';
import '../../../shared/widgets/chart_card.dart';

/// Mock chart data for the Reports screen (not yet backed by API).
abstract final class ReportsFixtures {
  static List<StackedBarMonth> stackedMonths(SproutColors colors) => [
        StackedBarMonth(
          label: 'Jan',
          segments: [
            BarSegment(label: 'Housing', amount: 34, color: colors.navy),
            BarSegment(label: 'Transport', amount: 29, color: colors.slate),
            BarSegment(label: 'Food', amount: 15, color: colors.gold),
            BarSegment(label: 'Other', amount: 19, color: colors.expense),
          ],
        ),
        StackedBarMonth(
          label: 'Feb',
          segments: [
            BarSegment(label: 'Housing', amount: 38, color: colors.navy),
            BarSegment(label: 'Transport', amount: 24, color: colors.slate),
            BarSegment(label: 'Food', amount: 20, color: colors.gold),
            BarSegment(label: 'Other', amount: 14, color: colors.expense),
          ],
        ),
      ];

  static List<DonutSlice> donutSlices(SproutColors colors) => [
        DonutSlice(label: 'Housing', percent: 28, color: colors.navy),
        DonutSlice(label: 'Savings', percent: 18, color: colors.income),
        DonutSlice(label: 'Transport', percent: 16, color: colors.slate),
        DonutSlice(label: 'Food', percent: 14, color: colors.gold),
        DonutSlice(label: 'Subscriptions', percent: 14, color: colors.plum),
        DonutSlice(label: 'Other', percent: 10, color: colors.expense),
      ];
}
