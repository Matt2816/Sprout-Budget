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
  });

  final String label;
  final double amount;
  final double share;
  final Color? color;
  final String? categoryId;
  final String? merchantKey;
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
    this.leadSpend,
    this.leadSurplus,
    this.largestCategoryDelta,
    this.isEstimate = false,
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
  final String? leadSpend;
  final String? leadSurplus;
  final String? largestCategoryDelta;
  final bool isEstimate;

  bool get hasData => transactionCount > 0;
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
    this.isEstimate = false,
  });

  final double totalSpent;
  final double shareOfSpending;
  final List<double> sparklineValues;
  /// Short month labels aligned with [sparklineValues] (e.g. Mar, Apr).
  final List<String> sparklineMonths;
  final List<TransactionItem> transactions;
  final bool isEstimate;
}
