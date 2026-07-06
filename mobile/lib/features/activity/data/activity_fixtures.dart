import '../../../core/theme/sprout_colors.dart';
import '../../../shared/widgets/chart_card.dart';

/// Mock chart data for the Reports screen (not yet backed by API).
abstract final class ReportsFixtures {
  static const stackedMonths = [
    StackedBarMonth(label: 'Jan', other: 19, food: 15, transport: 29, housing: 34),
    StackedBarMonth(label: 'Feb', other: 14, food: 20, transport: 24, housing: 38),
    StackedBarMonth(label: 'Mar', other: 26, food: 17, transport: 19, housing: 34),
    StackedBarMonth(label: 'Apr', other: 17, food: 26, transport: 22, housing: 40),
    StackedBarMonth(label: 'May', other: 22, food: 14, transport: 31, housing: 33),
    StackedBarMonth(label: 'Jun', other: 15, food: 22, transport: 26, housing: 44),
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
