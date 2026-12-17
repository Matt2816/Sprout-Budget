import 'package:intl/intl.dart';

/// Spend vs surplus lens — client-only toggle.
enum InsightsLens { spend, surplus }

/// Date range presets aligned with `GET /api/v1/insights?preset=`.
enum InsightsPreset {
  thisMonth,
  trailing12Months,
  allTime,
  trailing30Days,
  custom,
}

extension InsightsPresetApi on InsightsPreset {
  String? get apiValue => switch (this) {
        InsightsPreset.thisMonth => 'this_month',
        InsightsPreset.trailing12Months => 'trailing_12_months',
        InsightsPreset.allTime => 'all_time',
        InsightsPreset.trailing30Days => 'trailing_30_days',
        InsightsPreset.custom => null,
      };

  static InsightsPreset fromApi(String? value) => switch (value) {
        'this_month' => InsightsPreset.thisMonth,
        'trailing_12_months' => InsightsPreset.trailing12Months,
        'all_time' => InsightsPreset.allTime,
        'trailing_30_days' => InsightsPreset.trailing30Days,
        _ => InsightsPreset.custom,
      };
}

/// UI state for Insights tab and category drill screens.
class InsightsUiState {
  const InsightsUiState({
    this.lens = InsightsLens.spend,
    this.preset = InsightsPreset.thisMonth,
    this.customStart,
    this.customEnd,
  });

  final InsightsLens lens;
  final InsightsPreset preset;
  final DateTime? customStart;
  final DateTime? customEnd;

  InsightsUiState copyWith({
    InsightsLens? lens,
    InsightsPreset? preset,
    DateTime? customStart,
    DateTime? customEnd,
    bool clearCustom = false,
  }) {
    return InsightsUiState(
      lens: lens ?? this.lens,
      preset: preset ?? this.preset,
      customStart: clearCustom ? null : (customStart ?? this.customStart),
      customEnd: clearCustom ? null : (customEnd ?? this.customEnd),
    );
  }

  /// Index for the three-segment range control (Month / 12 mo / All).
  int get segmentedRangeIndex => switch (preset) {
        InsightsPreset.thisMonth => 0,
        InsightsPreset.trailing12Months => 1,
        InsightsPreset.allTime => 2,
        InsightsPreset.trailing30Days => -1,
        InsightsPreset.custom => -1,
      };

  int get lensIndex => lens == InsightsLens.spend ? 0 : 1;

  /// Inclusive start and exclusive end for filtering.
  (DateTime startInclusive, DateTime endExclusive) resolveBounds([DateTime? now]) {
    final today = now ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    switch (preset) {
      case InsightsPreset.thisMonth:
        return (
          DateTime(today.year, today.month, 1),
          DateTime(today.year, today.month + 1, 1),
        );
      case InsightsPreset.trailing12Months:
        return (
          DateTime(today.year, today.month - 11, 1),
          DateTime(today.year, today.month + 1, 1),
        );
      case InsightsPreset.allTime:
        return (DateTime(1970), todayDate.add(const Duration(days: 1)));
      case InsightsPreset.trailing30Days:
        return (
          todayDate.subtract(const Duration(days: 29)),
          todayDate.add(const Duration(days: 1)),
        );
      case InsightsPreset.custom:
        final start = customStart ?? DateTime(today.year, today.month, 1);
        final end = customEnd ?? todayDate;
        return (
          DateTime(start.year, start.month, start.day),
          DateTime(end.year, end.month, end.day).add(const Duration(days: 1)),
        );
    }
  }

  String periodLabel([DateTime? now]) {
    return switch (preset) {
      InsightsPreset.thisMonth => 'this month',
      InsightsPreset.trailing12Months => 'the last 12 months',
      InsightsPreset.allTime => 'all time',
      InsightsPreset.trailing30Days => 'the last 30 days',
      InsightsPreset.custom => 'this period',
    };
  }

  String formatDateRangeLabel([DateTime? now]) {
    if (preset == InsightsPreset.allTime) {
      return 'All time';
    }
    final (start, end) = resolvedDisplayDates(now);
    final fmt = DateFormat('MMM d, yyyy');
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }

  /// Human-readable share subtitle for category drill hero.
  String shareOfSpendingLabel(int sharePercent) {
    return '$sharePercent% of total spending';
  }

  /// Inclusive start/end dates shown in the date picker and range label.
  (DateTime start, DateTime end) resolvedDisplayDates([DateTime? now]) {
    if (preset == InsightsPreset.custom &&
        customStart != null &&
        customEnd != null) {
      return (
        DateTime(customStart!.year, customStart!.month, customStart!.day),
        DateTime(customEnd!.year, customEnd!.month, customEnd!.day),
      );
    }
    final (start, endExclusive) = resolveBounds(now);
    return (start, endExclusive.subtract(const Duration(days: 1)));
  }

  InsightsUiState withSegmentedRange(int index) {
    final preset = switch (index) {
      0 => InsightsPreset.thisMonth,
      1 => InsightsPreset.trailing12Months,
      _ => InsightsPreset.allTime,
    };
    return copyWith(preset: preset, clearCustom: true);
  }

  bool get isCustomRange =>
      preset == InsightsPreset.custom || preset == InsightsPreset.trailing30Days;

  /// Clears custom/30-day selection and restores Month (Direction C default).
  InsightsUiState clearCustomToMonth() {
    return copyWith(preset: InsightsPreset.thisMonth, clearCustom: true);
  }

  /// Compact pill label for an active custom range.
  String customRangePillLabel([DateTime? now]) {
    final (start, end) = resolvedDisplayDates(now);
    final sameYear = start.year == end.year;
    final startFmt = DateFormat(sameYear ? 'MMM d' : 'MMM d, yyyy');
    final endFmt = DateFormat('MMM d, yyyy');
    return '${startFmt.format(start)} – ${endFmt.format(end)}';
  }
}
