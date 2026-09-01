import '../../../core/utils/money_format.dart';

/// Computed average and peak for a trend series.
class TrendStats {
  const TrendStats({
    required this.average,
    required this.peak,
    required this.peakIndex,
  });

  final double average;
  final double peak;
  final int peakIndex;
}

/// Computes average and peak from aligned value arrays.
TrendStats computeTrendStats(List<double> values) {
  if (values.isEmpty) {
    return const TrendStats(average: 0, peak: 0, peakIndex: 0);
  }
  final total = values.fold<double>(0, (sum, value) => sum + value);
  final average = total / values.length;
  var peak = values.first;
  var peakIndex = 0;
  for (var i = 0; i < values.length; i++) {
    if (values[i] > peak) {
      peak = values[i];
      peakIndex = i;
    }
  }
  return TrendStats(average: average, peak: peak, peakIndex: peakIndex);
}

String peakLabelForStats(List<String> labels, TrendStats stats) {
  if (stats.peakIndex < 0 || stats.peakIndex >= labels.length) return '';
  return labels[stats.peakIndex];
}

bool valuesAreEmpty(TrendStats stats) =>
    stats.average == 0 && stats.peak == 0;

/// Indices into [values] for evenly spaced x-axis labels (max 5).
List<int> spreadXLabelIndices(int count, {int maxLabels = 5}) {
  if (count <= 0) return const [];
  if (count <= maxLabels) {
    return [for (var i = 0; i < count; i++) i];
  }
  final step = (count - 1) / (maxLabels - 1);
  final indices = <int>{0, count - 1};
  for (var i = 1; i < maxLabels - 1; i++) {
    indices.add((step * i).round().clamp(0, count - 1));
  }
  return indices.toList()..sort();
}

/// Compact y-axis tick label for trend charts.
String formatTrendAxisValue(double amount) {
  if (amount >= 1000) {
    final k = amount / 1000;
    final formatted = k == k.roundToDouble()
        ? k.toStringAsFixed(0)
        : k.toStringAsFixed(1);
    return '\$$formatted k';
  }
  return formatCurrencyCompact(amount);
}

/// Placeholder monthly dual-line series until API trends are wired (Phase 1).
class InsightsPlaceholderTrends {
  static const _monthlySpent = [
    2100.0, 2280.0, 2050.0, 2420.0, 2310.0, 2520.0, 2180.0, 2368.0,
    2290.0, 2450.0, 2200.0, 2380.0,
  ];
  static const _monthlySaved = [
    280.0, 320.0, 250.0, 410.0, 350.0, 420.0, 300.0, 362.0, 340.0,
    390.0, 310.0, 370.0,
  ];
  static const _monthLabels12 = [
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr',
    'May', 'Jun',
  ];

  static ({List<double> spent, List<double> saved, List<String> labels})
      monthlyForPreset(InsightsPresetLike preset) {
    return switch (preset) {
      InsightsPresetLike.thisMonth => (
          spent: _monthlySpent.sublist(8),
          saved: _monthlySaved.sublist(8),
          labels: const ['W1', 'W2', 'W3', 'W4'],
        ),
      InsightsPresetLike.allTime => (
          spent: _monthlySpent,
          saved: _monthlySaved,
          labels: _monthLabels12,
        ),
      _ => (
          spent: _monthlySpent,
          saved: _monthlySaved,
          labels: _monthLabels12,
        ),
    };
  }

  static ({List<double> spent, List<double> saved, List<String> labels})
      weeklyThisMonth() {
    return (
      spent: const [620.0, 580.0, 710.0, 670.0],
      saved: const [120.0, 95.0, 140.0, 110.0],
      labels: const ['W1', 'W2', 'W3', 'W4'],
    );
  }
}

/// Minimal preset enum for placeholder helpers (avoids circular imports).
enum InsightsPresetLike { thisMonth, trailing12Months, allTime }

InsightsPresetLike presetLikeFromIndex(int segmentedRangeIndex) {
  return switch (segmentedRangeIndex) {
    0 => InsightsPresetLike.thisMonth,
    1 => InsightsPresetLike.trailing12Months,
    _ => InsightsPresetLike.allTime,
  };
}
