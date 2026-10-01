import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import '../../../core/utils/money_format.dart';
import 'insights_chart_data.dart';

/// Dot rendering mode for [TrendLineChart].
enum TrendDotMode {
  all,
  endOnly,
  peakHighlighted,
}

/// CustomPaint line + area trend chart — `.trend-chart` in `screens-insights.html`.
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({
    super.key,
    required this.values,
    required this.xLabels,
    required this.lineColor,
    this.fillColor,
    this.dotMode = TrendDotMode.all,
    this.showYAxisLabels = false,
    this.height = 96,
    this.backgroundColor,
  });

  final List<double> values;
  final List<String> xLabels;
  final Color lineColor;
  final Color? fillColor;
  final TrendDotMode dotMode;
  final bool showYAxisLabels;
  final double height;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final stats = computeTrendStats(values);
    final labelIndices = spreadXLabelIndices(values.length);
    final displayLabels = [
      for (final i in labelIndices)
        if (i < xLabels.length) xLabels[i],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendLinePainter(
              values: values,
              lineColor: lineColor,
              fillColor: fillColor ?? lineColor,
              dotMode: dotMode,
              showYAxisLabels: showYAxisLabels,
              peakIndex: stats.peakIndex,
              peakValue: stats.peak,
              hairColor: colors.hair,
              inkSoft: colors.inkSoft,
              cardColor: backgroundColor ?? colors.card,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < displayLabels.length; i++)
              Expanded(
                child: Text(
                  displayLabels[i],
                  textAlign: _labelAlign(i, displayLabels.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SproutFonts.mono(
                    fontSize: 10,
                    color: colors.inkSoft,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  TextAlign _labelAlign(int index, int count) {
    if (count <= 1) return TextAlign.center;
    if (index == 0) return TextAlign.left;
    if (index == count - 1) return TextAlign.right;
    return TextAlign.center;
  }
}

class _TrendLinePainter extends CustomPainter {
  _TrendLinePainter({
    required this.values,
    required this.lineColor,
    required this.fillColor,
    required this.dotMode,
    required this.showYAxisLabels,
    required this.peakIndex,
    required this.peakValue,
    required this.hairColor,
    required this.inkSoft,
    required this.cardColor,
  });

  final List<double> values;
  final Color lineColor;
  final Color fillColor;
  final TrendDotMode dotMode;
  final bool showYAxisLabels;
  final int peakIndex;
  final double peakValue;
  final Color hairColor;
  final Color inkSoft;
  final Color cardColor;

  static const double _leftPad = 4;
  static const double _rightPad = 4;
  static const double _topPad = 14;
  static const double _bottomPad = 4;
  static const double _yLabelWidth = 28;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final left = showYAxisLabels ? _yLabelWidth : _leftPad;
    final chartRect = Rect.fromLTWH(
      left,
      _topPad,
      size.width - left - _rightPad,
      size.height - _topPad - _bottomPad,
    );

    final maxVal = values.fold<double>(0, math.max);
    final yMax = maxVal > 0 ? maxVal * 1.08 : 1.0;

    final gridPaint = Paint()
      ..color = hairColor
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = chartRect.top + chartRect.height * i / 4;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
    }

    if (showYAxisLabels && maxVal > 0) {
      final yLabelStyle = SproutFonts.mono(fontSize: 8, color: inkSoft);
      _paintText(
        canvas,
        formatTrendAxisValue(yMax),
        Offset(2, chartRect.top - 4),
        yLabelStyle,
      );
      final minLabel = yMax * 0.25;
      _paintText(
        canvas,
        formatTrendAxisValue(minLabel),
        Offset(2, chartRect.bottom - 10),
        yLabelStyle,
      );
    }

    final points = <Offset>[];
    final count = values.length;
    for (var i = 0; i < count; i++) {
      final x = count <= 1
          ? chartRect.center.dx
          : chartRect.left + chartRect.width * i / (count - 1);
      final normalized = values[i] <= 0 ? 1.0 : 1 - (values[i] / yMax);
      final y = chartRect.top + normalized * chartRect.height;
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final areaPath = Path()..moveTo(points.first.dx, chartRect.bottom);
      for (final p in points) {
        areaPath.lineTo(p.dx, p.dy);
      }
      areaPath.lineTo(points.last.dx, chartRect.bottom);
      areaPath.close();
      canvas.drawPath(
        areaPath,
        Paint()
          ..color = fillColor.withValues(
            alpha: dotMode == TrendDotMode.peakHighlighted ? 0.12 : 0.08,
          ),
      );

      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(
        linePath,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final peakPoint =
        peakIndex >= 0 && peakIndex < points.length ? points[peakIndex] : null;

    for (var i = 0; i < points.length; i++) {
      final isPeak = i == peakIndex && peakValue > 0;
      final showDot = switch (dotMode) {
        TrendDotMode.all => true,
        TrendDotMode.endOnly => i == points.length - 1,
        TrendDotMode.peakHighlighted => true,
      };
      if (!showDot) continue;

      final radius =
          dotMode == TrendDotMode.peakHighlighted && isPeak ? 4.0 : 2.5;
      final fill = dotMode == TrendDotMode.peakHighlighted && isPeak
          ? lineColor
          : cardColor;
      final stroke = dotMode == TrendDotMode.peakHighlighted && isPeak
          ? cardColor
          : lineColor;

      canvas.drawCircle(
        points[i],
        radius,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        points[i],
        radius,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    if (dotMode == TrendDotMode.peakHighlighted &&
        peakPoint != null &&
        peakValue > 0) {
      final peakStyle = SproutFonts.mono(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        color: lineColor,
      );
      final label = formatCurrency(peakValue);
      final textPainter = TextPainter(
        text: TextSpan(text: label, style: peakStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final labelX = (peakPoint.dx - textPainter.width - 6)
          .clamp(chartRect.left, chartRect.right - textPainter.width)
          .toDouble();
      _paintText(canvas, label, Offset(labelX, peakPoint.dy - 14), peakStyle);
    }
  }

  void _paintText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.dotMode != dotMode;
}
