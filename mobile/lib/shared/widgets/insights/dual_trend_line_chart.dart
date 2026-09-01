import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/sprout_colors.dart';
import '../../../core/theme/sprout_fonts.dart';
import 'insights_chart_data.dart';

/// Two-series spend vs saved trend chart.
class DualTrendLineChart extends StatelessWidget {
  const DualTrendLineChart({
    super.key,
    required this.spentValues,
    required this.savedValues,
    required this.xLabels,
    this.height = 84,
  });

  final List<double> spentValues;
  final List<double> savedValues;
  final List<String> xLabels;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final labelIndices = spreadXLabelIndices(spentValues.length);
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
            painter: _DualTrendPainter(
              spentValues: spentValues,
              savedValues: savedValues,
              expenseColor: colors.expense,
              incomeColor: colors.income,
              hairColor: colors.hair,
              cardColor: colors.card,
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

class _DualTrendPainter extends CustomPainter {
  _DualTrendPainter({
    required this.spentValues,
    required this.savedValues,
    required this.expenseColor,
    required this.incomeColor,
    required this.hairColor,
    required this.cardColor,
  });

  final List<double> spentValues;
  final List<double> savedValues;
  final Color expenseColor;
  final Color incomeColor;
  final Color hairColor;
  final Color cardColor;

  static const double _pad = 4;
  static const double _topPad = 4;
  static const double _bottomPad = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max<int>(spentValues.length, savedValues.length);
    if (count == 0) return;

    final chartRect = Rect.fromLTWH(
      _pad,
      _topPad,
      size.width - _pad * 2,
      size.height - _topPad - _bottomPad,
    );

    final maxVal = [
      ...spentValues,
      ...savedValues,
    ].fold<double>(0, math.max);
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

    final spentPoints = _pointsFor(spentValues, chartRect, yMax, count);
    final savedPoints = _pointsFor(savedValues, chartRect, yMax, count);

    _paintSeries(canvas, spentPoints, chartRect, expenseColor, 0.08);
    _paintSeries(canvas, savedPoints, chartRect, incomeColor, 0.1);

    _paintLine(canvas, spentPoints, expenseColor);
    _paintLine(canvas, savedPoints, incomeColor);

    if (spentPoints.isNotEmpty) {
      _paintEndDot(canvas, spentPoints.last, expenseColor);
    }
    if (savedPoints.isNotEmpty) {
      _paintEndDot(canvas, savedPoints.last, incomeColor);
    }
  }

  List<Offset> _pointsFor(
    List<double> values,
    Rect chartRect,
    double yMax,
    int count,
  ) {
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = count <= 1
          ? chartRect.center.dx
          : chartRect.left + chartRect.width * i / (count - 1);
      final normalized = values[i] <= 0 ? 1.0 : 1 - (values[i] / yMax);
      final y = chartRect.top + normalized * chartRect.height;
      points.add(Offset(x, y));
    }
    return points;
  }

  void _paintSeries(
    Canvas canvas,
    List<Offset> points,
    Rect chartRect,
    Color color,
    double alpha,
  ) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, chartRect.bottom);
    for (final p in points) {
      path.lineTo(p.dx, p.dy);
    }
    path.lineTo(points.last.dx, chartRect.bottom);
    path.close();
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: alpha),
    );
  }

  void _paintLine(Canvas canvas, List<Offset> points, Color color) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _paintEndDot(Canvas canvas, Offset point, Color color) {
    canvas.drawCircle(point, 3.5, Paint()..color = cardColor);
    canvas.drawCircle(
      point,
      3.5,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _DualTrendPainter oldDelegate) =>
      oldDelegate.spentValues != spentValues ||
      oldDelegate.savedValues != savedValues;
}
