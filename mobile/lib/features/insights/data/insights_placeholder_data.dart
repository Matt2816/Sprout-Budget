import '../../transactions/models/transaction_item.dart';
import '../insights_state.dart';
import 'insights_models.dart';

/// Placeholder dual-line and merchant insight data for Phase 1 visual QA.
abstract final class InsightsPlaceholderData {
  static int _bucketCount(InsightsUiState range) {
    return switch (range.preset) {
      InsightsPreset.thisMonth => 4,
      InsightsPreset.trailing12Months => 12,
      InsightsPreset.allTime => 12,
      InsightsPreset.trailing30Days => 4,
      InsightsPreset.custom => 6,
    };
  }

  static List<String> _monthLabels(int count) {
    const months = [
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    ];
    if (count <= months.length) {
      return months.sublist(months.length - count);
    }
    return [for (var i = 0; i < count; i++) months[i % months.length]];
  }

  static List<String> _weekLabels(int count) {
    return [for (var i = 0; i < count; i++) 'Wk ${i + 1}'];
  }

  /// Monthly spend vs saved placeholder for Spend lens.
  static ({List<double> spent, List<double> saved, List<String> labels})
      monthlyDualTrend(InsightsUiState range) {
    final count = _bucketCount(range);
    final spentTemplate = [
      2368, 2180, 2450, 1980, 2100, 2520, 2280, 2050, 2320, 2190, 2410, 2368,
    ];
    final savedTemplate = [
      362, 410, 280, 320, 390, 450, 380, 340, 300, 360, 400, 362,
    ];
    final labels = _monthLabels(count);
    final spent = spentTemplate.sublist(spentTemplate.length - count);
    final saved = savedTemplate.sublist(savedTemplate.length - count);
    return (
      spent: spent.map((v) => v.toDouble()).toList(),
      saved: saved.map((v) => v.toDouble()).toList(),
      labels: labels,
    );
  }

  /// Weekly spend vs saved placeholder for Surplus lens.
  static ({List<double> spent, List<double> saved, List<String> labels})
      weeklyDualTrend() {
    return (
      spent: [520, 610, 580, 670].map((v) => v.toDouble()).toList(),
      saved: [120, 95, 110, 85].map((v) => v.toDouble()).toList(),
      labels: _weekLabels(4),
    );
  }

  static MerchantInsightSnapshot mockMerchantInsight(
    String merchantName,
    InsightsUiState range,
  ) {
    final count = _bucketCount(range);
    final monthlyTemplate = [58, 62, 47, 91, 72, 68, 55, 76, 63, 82, 71, 64];
    final labels = _monthLabels(count);
    final trendValues = monthlyTemplate
        .sublist(monthlyTemplate.length - count)
        .map((v) => v.toDouble())
        .toList();
    final total = trendValues.fold<double>(0, (sum, v) => sum + v) * 1.2;
    const txCount = 14;

    final txs = [
      _mockTx('1', 'Jun 12', -64.18, 'Food & Dining', 'WALLET', DateTime(2026, 6, 12)),
      _mockTx('2', 'May 28', -82.41, 'Food & Dining', 'IMPORT', DateTime(2026, 5, 28)),
      _mockTx('3', 'May 14', -71.06, 'Food & Dining', 'PLAID', DateTime(2026, 5, 14)),
      _mockTx('4', 'Apr 22', -58.33, 'Food & Dining', 'WALLET', DateTime(2026, 4, 22)),
      _mockTx('5', 'Apr 8', -89.12, 'Food & Dining', 'WALLET', DateTime(2026, 4, 8)),
      _mockTx('6', 'Mar 19', -47.23, 'Food & Dining', 'EMAIL', DateTime(2026, 3, 19)),
      _mockTx('7', 'Feb 3', -76.55, 'Food & Dining', 'IMPORT', DateTime(2026, 2, 3)),
      _mockTx('8', 'Jan 15', -63.88, 'Food & Dining', 'WALLET', DateTime(2026, 1, 15)),
    ];

    return MerchantInsightSnapshot(
      merchantName: merchantName,
      totalSpent: total,
      transactionCount: txCount,
      trendValues: trendValues,
      trendLabels: labels,
      transactions: txs,
    );
  }

  static TransactionItem _mockTx(
    String id,
    String dateLabel,
    double amount,
    String categoryLabel,
    String source,
    DateTime date,
  ) {
    return TransactionItem(
      id: id,
      name: dateLabel,
      amount: amount,
      category: TransactionCategory.groceries,
      source: source,
      categoryLabel: categoryLabel,
      dateLabel: dateLabel,
      transactionDate: date,
    );
  }
}
