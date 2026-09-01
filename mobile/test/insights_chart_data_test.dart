import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/shared/widgets/insights/insights_chart_data.dart';

void main() {
  group('computeTrendStats', () {
    test('computes average and peak index', () {
      final stats = computeTrendStats([100, 200, 150]);
      expect(stats.average, closeTo(150, 0.01));
      expect(stats.peak, 200);
      expect(stats.peakIndex, 1);
    });

    test('handles empty values', () {
      final stats = computeTrendStats([]);
      expect(stats.average, 0);
      expect(stats.peak, 0);
      expect(stats.peakIndex, 0);
    });
  });

  group('spreadXLabelIndices', () {
    test('returns all indices when count is small', () {
      expect(spreadXLabelIndices(4), [0, 1, 2, 3]);
    });

    test('samples evenly for long series', () {
      final indices = spreadXLabelIndices(12);
      expect(indices.first, 0);
      expect(indices.last, 11);
      expect(indices.length, lessThanOrEqualTo(5));
    });
  });

  group('formatTrendAxisValue', () {
    test('formats thousands as k', () {
      expect(formatTrendAxisValue(2500), '\$2.5 k');
    });
  });
}
