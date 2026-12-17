import 'package:flutter/material.dart';

import '../../../shared/widgets/chart_card.dart';
import '../../transactions/models/transaction_item.dart';

/// One ranked category or merchant row.
@immutable
class InsightRankEntry {
  const InsightRankEntry({
    required this.label,
    required this.amount,
    required this.share,
    this.color,
    this.categoryId,
    this.merchantKey,
    this.delta,
    this.incomeStyle = false,
  });

  final String label;
  final double amount;
  final double share;
  final Color? color;
  final String? categoryId;
  final String? merchantKey;

  /// Prior-period change; null means no delta chip (All-time absolute ranks).
  final double? delta;

  /// When true, amount renders as teal income (+$).
  final bool incomeStyle;
}

/// One side of a period compare card.
@immutable
class InsightsCompareSide {
  const InsightsCompareSide({
    required this.from,
    required this.to,
    required this.label,
    required this.income,
    required this.expenses,
    required this.surplus,
  });

  final String from;
  final String to;
  final String label;
  final double income;
  final double expenses;
  final double surplus;
}

/// Period-over-period compare payload for Direction C.
@immutable
class InsightsCompare {
  const InsightsCompare({
    required this.available,
    this.label,
    this.current,
    this.prior,
    this.spendDelta,
    this.surplusDelta,
    this.categoryDeltas = const [],
    this.incomeSourceDeltas = const [],
  });

  final bool available;
  final String? label;
  final InsightsCompareSide? current;
  final InsightsCompareSide? prior;
  final double? spendDelta;
  final double? surplusDelta;
  final List<InsightRankEntry> categoryDeltas;
  final List<InsightRankEntry> incomeSourceDeltas;

  static const unavailable = InsightsCompare(available: false);
}

/// One bucket in a spend/saved trend series from the API.
@immutable
class TrendPoint {
  const TrendPoint({required this.period, required this.amount});

  final String period;
  final double amount;
}

/// Monthly or weekly spent/saved series.
@immutable
class TrendSeries {
  const TrendSeries({
    required this.granularity,
    required this.spent,
    required this.saved,
  });

  final String granularity;
  final List<TrendPoint> spent;
  final List<TrendPoint> saved;

  static const empty = TrendSeries(
    granularity: 'monthly',
    spent: [],
    saved: [],
  );

  List<double> get spentValues =>
      spent.map((point) => point.amount).toList();

  List<double> get savedValues =>
      saved.map((point) => point.amount).toList();
}

/// Aggregated numbers for the Insights screen.
@immutable
class InsightsSnapshot {
  const InsightsSnapshot({
    required this.income,
    required this.expenses,
    required this.surplus,
    required this.savingsRate,
    required this.transactionCount,
    required this.categorySlices,
    required this.monthlyBars,
    required this.topCategories,
    required this.topMerchants,
    this.topIncomeSources = const [],
    this.leadSpend,
    this.leadSurplus,
    this.largestCategoryDelta,
    this.monthlyTrends = TrendSeries.empty,
    this.weeklyTrends = TrendSeries.empty,
    this.compare = InsightsCompare.unavailable,
  });

  final double income;
  final double expenses;
  final double surplus;
  final double? savingsRate;
  final int transactionCount;
  final List<DonutSlice> categorySlices;
  final List<StackedBarMonth> monthlyBars;
  final List<InsightRankEntry> topCategories;
  final List<InsightRankEntry> topMerchants;
  final List<InsightRankEntry> topIncomeSources;
  final String? leadSpend;
  final String? leadSurplus;
  final String? largestCategoryDelta;
  final TrendSeries monthlyTrends;
  final TrendSeries weeklyTrends;
  final InsightsCompare compare;

  bool get hasData => transactionCount > 0;

  bool get hasMonthlyTrends =>
      monthlyTrends.spent.isNotEmpty || monthlyTrends.saved.isNotEmpty;

  bool get hasWeeklyTrends =>
      weeklyTrends.spent.isNotEmpty || weeklyTrends.saved.isNotEmpty;
}

/// Category drill snapshot.
@immutable
class CategoryInsightSnapshot {
  const CategoryInsightSnapshot({
    required this.totalSpent,
    required this.shareOfSpending,
    required this.sparklineValues,
    required this.sparklineMonths,
    required this.transactions,
  });

  final double totalSpent;
  final double shareOfSpending;
  final List<double> sparklineValues;
  /// Short month labels aligned with [sparklineValues] (e.g. Mar, Apr).
  final List<String> sparklineMonths;
  final List<TransactionItem> transactions;
}

/// Merchant drill snapshot.
@immutable
class MerchantInsightSnapshot {
  const MerchantInsightSnapshot({
    required this.merchantName,
    required this.totalSpent,
    required this.transactionCount,
    required this.trendValues,
    required this.trendLabels,
    required this.transactions,
  });

  final String merchantName;
  final double totalSpent;
  final int transactionCount;
  final List<double> trendValues;
  final List<String> trendLabels;
  final List<TransactionItem> transactions;
}
