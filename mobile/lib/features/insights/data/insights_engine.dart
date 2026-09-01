import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/utils/money_format.dart';
import '../../../shared/widgets/chart_card.dart';
import '../../../shared/widgets/sprout_palette_color.dart';
import '../../categories/models/category_item.dart';
import '../../transactions/models/transaction_item.dart';
import '../insights_constants.dart';
import '../insights_state.dart';
import 'insights_models.dart';

/// Client-side aggregation for Insights — temporary until API is wired.
abstract final class InsightsEngine {
  static const _incomeSlug = 'income';

  static InsightsSnapshot compute({
    required List<TransactionItem> transactions,
    required List<CategoryItem> categories,
    required InsightsUiState rangeState,
    required SproutColors colors,
  }) {
    final now = DateTime.now();
    final (start, endExclusive) = rangeState.resolveBounds(now);

    bool inRange(DateTime? date) {
      if (date == null) return false;
      final d = DateTime(date.year, date.month, date.day);
      return !d.isBefore(start) && d.isBefore(endExclusive);
    }

    final filtered = transactions.where((tx) => inRange(tx.transactionDate)).toList();

    final slugById = {
      for (final c in categories)
        if (c.slug != null) c.id: c.slug!,
    };
    final categoryById = {for (final c in categories) c.id: c};
    final categoryByName = {for (final c in categories) c.name: c};

    var income = 0.0;
    var expenses = 0.0;
    final byCategory = <String, _CategoryBucket>{};
    final byMerchant = <String, double>{};

    for (final tx in filtered) {
      final slug = tx.categoryId != null ? slugById[tx.categoryId] : null;
      final isIncome = tx.amount > 0 || slug == _incomeSlug;
      if (isIncome) {
        income += tx.amount.abs();
        continue;
      }
      if (tx.amount >= 0) continue;

      final spent = tx.amount.abs();
      expenses += spent;
      final categoryKey = tx.categoryId ?? tx.categoryLabel ?? 'uncategorized';
      final label = tx.categoryLabel ?? 'Uncategorized';
      byCategory.putIfAbsent(
        categoryKey,
        () => _CategoryBucket(
          label: label,
          categoryId: tx.categoryId ?? insightsUncategorizedCategoryId,
        ),
      ).amount += spent;

      final merchantKey = (tx.name.trim().isEmpty ? 'Unknown' : tx.name.trim());
      byMerchant[merchantKey] = (byMerchant[merchantKey] ?? 0) + spent;
    }

    final surplus = income - expenses;
    final savingsRate = income > 0 ? (surplus / income) * 100 : null;

    final categorySlices = _donutSlices(byCategory, categoryById, colors);
    final monthlyBars = _monthlyBars(transactions, slugById, start, endExclusive, now);
    final topCategories = _rankedCategories(byCategory, categoryById, categoryByName, colors);
    final topMerchants = _rankedMerchants(byMerchant, expenses);
    final delta = _largestCategoryDelta(transactions, slugById, rangeState, now);

    final period = rangeState.periodLabel(now);
    final leadSpend =
        'You spent ${formatCurrencyCompact(expenses)} across ${filtered.length} transactions in $period.';
    final rateLabel = savingsRate != null ? '${savingsRate.round()}%' : null;
    final leadSurplus = rateLabel == null
        ? null
        : savingsRate! >= 0
            ? 'You kept $rateLabel of income $period.'
            : 'Spending exceeded income $period.';

    return InsightsSnapshot(
      income: income,
      expenses: expenses,
      surplus: surplus,
      savingsRate: savingsRate,
      transactionCount: filtered.length,
      categorySlices: categorySlices,
      monthlyBars: monthlyBars,
      topCategories: topCategories,
      topMerchants: topMerchants,
      leadSpend: leadSpend,
      leadSurplus: leadSurplus,
      largestCategoryDelta: delta,
    );
  }

  static CategoryInsightSnapshot categoryDetail({
    required String categoryId,
    required List<TransactionItem> transactions,
    required List<CategoryItem> categories,
    required InsightsUiState rangeState,
    required double totalExpensesInRange,
  }) {
    final now = DateTime.now();
    final (start, endExclusive) = rangeState.resolveBounds(now);

    bool inRange(DateTime? date) {
      if (date == null) return false;
      final d = DateTime(date.year, date.month, date.day);
      return !d.isBefore(start) && d.isBefore(endExclusive);
    }

    final slugById = {
      for (final c in categories)
        if (c.slug != null) c.id: c.slug!,
    };

    var totalSpent = 0.0;
    final txs = <TransactionItem>[];
    final isUncategorized = categoryId == insightsUncategorizedCategoryId;
    for (final tx in transactions) {
      if (!inRange(tx.transactionDate)) continue;
      if (isUncategorized) {
        if (tx.categoryId != null || tx.amount >= 0) continue;
      } else if (tx.categoryId != categoryId || tx.amount >= 0) {
        continue;
      }
      if (!isUncategorized) {
        final slug = slugById[categoryId];
        if (slug == _incomeSlug) continue;
      }
      totalSpent += tx.amount.abs();
      txs.add(tx);
    }
    txs.sort((a, b) {
      final ad = a.transactionDate ?? DateTime(1970);
      final bd = b.transactionDate ?? DateTime(1970);
      return bd.compareTo(ad);
    });

    final (sparkline, sparklineMonths) = _categorySparkline(
      transactions,
      categoryId,
      slugById,
      now,
      isUncategorized: isUncategorized,
    );
    final share = totalExpensesInRange > 0 ? totalSpent / totalExpensesInRange : 0.0;

    return CategoryInsightSnapshot(
      totalSpent: totalSpent,
      shareOfSpending: share,
      sparklineValues: sparkline,
      sparklineMonths: sparklineMonths,
      transactions: txs,
    );
  }

  static (List<double> values, List<String> labels) _categorySparkline(
    List<TransactionItem> transactions,
    String categoryId,
    Map<String, String> slugById,
    DateTime now, {
    bool isUncategorized = false,
  }) {
    final months = <DateTime>[
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i, 1),
    ];
    final labels = [
      for (final monthStart in months) DateFormat('MMM').format(monthStart),
    ];
    final values = [
      for (final monthStart in months)
        transactions
            .where((tx) {
              final date = tx.transactionDate;
              if (date == null ||
                  date.year != monthStart.year ||
                  date.month != monthStart.month ||
                  tx.amount >= 0) {
                return false;
              }
              if (isUncategorized) {
                return tx.categoryId == null;
              }
              if (tx.categoryId != categoryId) return false;
              final slug = slugById[categoryId];
              return slug != _incomeSlug;
            })
            .fold<double>(0, (sum, tx) => sum + tx.amount.abs()),
    ];
    return (values, labels);
  }

  static List<DonutSlice> _donutSlices(
    Map<String, _CategoryBucket> byCategory,
    Map<String, CategoryItem> categoryById,
    SproutColors colors,
  ) {
    if (byCategory.isEmpty) return const [];

    final sorted = byCategory.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final total = sorted.fold<double>(0, (sum, e) => sum + e.amount);
    final top = sorted.take(5).toList();
    final other = sorted.skip(5).fold<double>(0, (sum, e) => sum + e.amount);

    Color colorFor(String? categoryId, String name) {
      if (categoryId != null && categoryById.containsKey(categoryId)) {
        return categoryById[categoryId]!.paletteColor.resolve(colors);
      }
      return SproutPaletteColor.expense.resolve(colors);
    }

    final slices = <DonutSlice>[
      for (final entry in top)
        DonutSlice(
          label: entry.label,
          percent: total > 0 ? (entry.amount / total) * 100 : 0,
          color: colorFor(entry.categoryId, entry.label),
        ),
    ];
    if (other > 0) {
      slices.add(
        DonutSlice(
          label: 'Other',
          percent: (other / total) * 100,
          color: SproutPaletteColor.slate.resolve(colors),
        ),
      );
    }
    return slices;
  }

  static List<StackedBarMonth> _monthlyBars(
    List<TransactionItem> transactions,
    Map<String, String> slugById,
    DateTime start,
    DateTime endExclusive,
    DateTime now,
  ) {
    final months = <DateTime>[
      for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i, 1),
    ];
    const labels = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final totals = <String, double>{};
    final labelByKey = <String, String>{};
    for (final tx in transactions) {
      if (tx.amount >= 0) continue;
      final slug = tx.categoryId != null ? slugById[tx.categoryId] : null;
      if (slug == _incomeSlug) continue;
      final key = tx.categoryId ?? insightsUncategorizedCategoryId;
      final name = tx.categoryLabel ?? 'Uncategorized';
      labelByKey[key] = name;
      totals[key] = (totals[key] ?? 0) + tx.amount.abs();
    }
    final ranked = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategoryIds = ranked.take(3).map((e) => e.key).toList();

    return [
      for (final monthStart in months)
        _barForMonth(
          monthStart,
          transactions,
          slugById,
          topCategoryIds,
          labelByKey,
          labels[monthStart.month - 1],
          start,
          endExclusive,
        ),
    ];
  }

  static StackedBarMonth _barForMonth(
    DateTime monthStart,
    List<TransactionItem> transactions,
    Map<String, String> slugById,
    List<String> topCategoryIds,
    Map<String, String> labelByKey,
    String label,
    DateTime start,
    DateTime endExclusive,
  ) {
    final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 1);
    if (monthEnd.isBefore(start) || !monthStart.isBefore(endExclusive)) {
      return StackedBarMonth(label: label, segments: const []);
    }

    final bucket = <String, double>{};
    for (final tx in transactions) {
      final date = tx.transactionDate;
      if (date == null ||
          date.year != monthStart.year ||
          date.month != monthStart.month ||
          tx.amount >= 0) {
        continue;
      }
      final slug = tx.categoryId != null ? slugById[tx.categoryId] : null;
      if (slug == _incomeSlug) continue;
      final key = tx.categoryId ?? insightsUncategorizedCategoryId;
      bucket[key] = (bucket[key] ?? 0) + tx.amount.abs();
    }

    final segments = <BarSegment>[];
    for (final key in topCategoryIds) {
      final amount = bucket.remove(key) ?? 0;
      if (amount <= 0) continue;
      segments.add(
        BarSegment(
          categoryId: key == insightsUncategorizedCategoryId ? null : key,
          label: labelByKey[key] ?? 'Other',
          amount: amount,
        ),
      );
    }
    final other = bucket.values.fold<double>(0, (sum, value) => sum + value);
    if (other > 0) {
      segments.add(BarSegment(label: 'Other', amount: other));
    }

    return StackedBarMonth(label: label, segments: segments);
  }

  static List<InsightRankEntry> _rankedCategories(
    Map<String, _CategoryBucket> amounts,
    Map<String, CategoryItem> categoryById,
    Map<String, CategoryItem> categoryByName,
    SproutColors colors,
  ) {
    if (amounts.isEmpty) return const [];
    final sorted = amounts.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    final topAmount = sorted.first.amount;

    return [
      for (final entry in sorted.take(5))
        InsightRankEntry(
          label: entry.label,
          amount: entry.amount,
          share: topAmount > 0 ? entry.amount / topAmount : 0,
          categoryId: entry.categoryId,
          color: () {
            if (entry.categoryId != null &&
                categoryById.containsKey(entry.categoryId)) {
              return categoryById[entry.categoryId]!.paletteColor.resolve(colors);
            }
            final byName = categoryByName[entry.label];
            return byName?.paletteColor.resolve(colors) ??
                SproutPaletteColor.slate.resolve(colors);
          }(),
        ),
    ];
  }

  static List<InsightRankEntry> _rankedMerchants(
    Map<String, double> amounts,
    double total,
  ) {
    if (total <= 0 || amounts.isEmpty) return const [];
    final sorted = amounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topAmount = sorted.first.value;

    return [
      for (final entry in sorted.take(5))
        InsightRankEntry(
          label: entry.key,
          amount: entry.value,
          share: topAmount > 0 ? entry.value / topAmount : 0,
          merchantKey: entry.key,
        ),
    ];
  }

  static String? _largestCategoryDelta(
    List<TransactionItem> transactions,
    Map<String, String> slugById,
    InsightsUiState rangeState,
    DateTime now,
  ) {
    if (rangeState.preset == InsightsPreset.allTime) return null;

    final (currentStart, currentEnd) = rangeState.resolveBounds(now);
    final duration = currentEnd.difference(currentStart);
    final priorStart = currentStart.subtract(duration);
    final priorEnd = currentStart;

    final current = <String, double>{};
    final previous = <String, double>{};

    for (final tx in transactions) {
      final date = tx.transactionDate;
      if (date == null || tx.amount >= 0) continue;
      final slug = tx.categoryId != null ? slugById[tx.categoryId] : null;
      if (slug == _incomeSlug) continue;
      final name = tx.categoryLabel ?? 'Uncategorized';
      final spent = tx.amount.abs();
      final d = DateTime(date.year, date.month, date.day);
      if (!d.isBefore(currentStart) && d.isBefore(currentEnd)) {
        current[name] = (current[name] ?? 0) + spent;
      } else if (!d.isBefore(priorStart) && d.isBefore(priorEnd)) {
        previous[name] = (previous[name] ?? 0) + spent;
      }
    }

    String? bestName;
    double bestDelta = 0;
    for (final name in {...current.keys, ...previous.keys}) {
      final delta = (current[name] ?? 0) - (previous[name] ?? 0);
      if (delta > bestDelta) {
        bestDelta = delta;
        bestName = name;
      }
    }
    if (bestName == null || bestDelta < 1) return null;
    return '$bestName is up ${formatCurrencyCompact(bestDelta)} vs the prior period.';
  }
}

class _CategoryBucket {
  _CategoryBucket({required this.label, this.categoryId});

  final String label;
  final String? categoryId;
  double amount = 0;
}
