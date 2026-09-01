import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/theme/sprout_theme.dart';
import 'package:sprout_mobile/shared/widgets/insights/trend_chart_stats.dart';
import 'package:sprout_mobile/shared/widgets/insights/trend_line_chart.dart';

void main() {
  testWidgets('TrendLineChart renders peak summary', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SproutTheme.light(),
        home: Scaffold(
          body: TrendChartStats(
            values: const [100, 250, 180],
            labels: const ['Jan', 'Feb', 'Mar'],
          ),
        ),
      ),
    );

    expect(find.textContaining('Avg'), findsOneWidget);
    expect(find.textContaining('Peak'), findsOneWidget);
    expect(find.textContaining('Feb'), findsOneWidget);
  });

  testWidgets('TrendLineChart builds without error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SproutTheme.light(),
        home: const Scaffold(
          body: TrendLineChart(
            values: [100, 200, 150],
            xLabels: ['Jan', 'Feb', 'Mar'],
            lineColor: Colors.orange,
            dotMode: TrendDotMode.peakHighlighted,
          ),
        ),
      ),
    );

    expect(find.byType(TrendLineChart), findsOneWidget);
  });
}
