import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';

/// One segment in a stacked spending bar (keyed by [categoryId] when present).
@immutable
class BarSegment {
  const BarSegment({
    required this.label,
    required this.amount,
    this.categoryId,
    this.color,
  });

  final String? categoryId;
  final String label;
  final double amount;
  final Color? color;
}

/// One stacked bar column in the spending-by-month chart.
@immutable
class StackedBarMonth {
  const StackedBarMonth({
    required this.label,
    required this.segments,
  });

  final String label;
  final List<BarSegment> segments;

  double get total =>
      segments.fold<double>(0, (sum, segment) => sum + segment.amount);
}

/// Legend row item — `.legend-item` / `.dot` in `css_components.css`.
class ChartLegendItem extends StatelessWidget {
  const ChartLegendItem({
    super.key,
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: SproutFonts.body(fontSize: 11, color: colors.inkSoft),
        ),
      ],
    );
  }
}

/// Card wrapper for chart content — `.chart-card` in `css_components.css`.
class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.hair),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: SproutFonts.display(fontSize: 15, color: colors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: SproutFonts.body(fontSize: 11.5, color: colors.inkSoft),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

/// Stacked bar chart — `.bar-chart` in `css_components.css`.
class SpendingBarChart extends StatelessWidget {
  const SpendingBarChart({super.key, required this.months});

  final List<StackedBarMonth> months;

  static const double _chartHeight = 130;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final maxTotal = months.map((m) => m.total).fold(0.0, math.max);

    return Column(
      children: [
        SizedBox(
          height: _chartHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final month in months) ...[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _BarGroup(
                      month: month,
                      maxTotal: maxTotal,
                      colors: colors,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Container(
          height: 1,
          color: colors.hair,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final month in months)
              Expanded(
                child: Text(
                  month.label,
                  textAlign: TextAlign.center,
                  style: SproutFonts.mono(fontSize: 10, color: colors.inkSoft),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BarGroup extends StatelessWidget {
  const _BarGroup({
    required this.month,
    required this.maxTotal,
    required this.colors,
  });

  final StackedBarMonth month;
  final double maxTotal;
  final SproutColors colors;

  static const double _segmentGap = 2;

  @override
  Widget build(BuildContext context) {
    final segments = month.segments
        .where((segment) => segment.amount > 0)
        .toList();

    final gapTotal =
        segments.length > 1 ? (segments.length - 1) * _segmentGap : 0.0;
    final availableHeight = SpendingBarChart._chartHeight - gapTotal;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        for (var i = 0; i < segments.length; i++) ...[
          Container(
            height: maxTotal > 0
                ? (segments[i].amount / maxTotal) * availableHeight
                : 0,
            width: double.infinity,
            decoration: BoxDecoration(
              color: segments[i].color ?? colors.navy,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(3),
                bottom: Radius.circular(1),
              ),
            ),
          ),
          if (i < segments.length - 1) const SizedBox(height: _segmentGap),
        ],
      ],
    );
  }
}

/// Donut slice for the June spending split card.
@immutable
class DonutSlice {
  const DonutSlice({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;
}

/// Donut chart with legend — "Where it went — June" card in Reports.
class SpendingDonutChart extends StatelessWidget {
  const SpendingDonutChart({super.key, required this.slices});

  final List<DonutSlice> slices;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Row(
      children: [
        SizedBox(
          width: 104,
          height: 104,
          child: CustomPaint(
            painter: _DonutPainter(slices: slices, holeColor: colors.card),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final slice in slices.take(4))
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: ChartLegendItem(
                    color: slice.color,
                    label: '${slice.label} — ${slice.percent.round()}%',
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.holeColor});

  final List<DonutSlice> slices;
  final Color holeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2;
    var startAngle = -math.pi / 2;

    for (final slice in slices) {
      final sweep = 2 * math.pi * (slice.percent / 100);
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.fill;
      canvas.drawArc(rect, startAngle, sweep, true, paint);
      startAngle += sweep;
    }

    canvas.drawCircle(center, radius * 0.69, Paint()..color = holeColor);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.slices != slices;
}
