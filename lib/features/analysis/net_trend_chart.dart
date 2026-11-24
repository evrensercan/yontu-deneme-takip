import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../design/tokens.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';

class ChartPoint {
  const ChartPoint(this.date, this.value);

  final String date;
  final double value;
}

class ChartRange {
  const ChartRange(this.low, this.high, this.step);

  final double low;
  final double high;
  final double step;

  bool contains(double value) => value >= low && value <= high;
}

const List<double> _niceSteps = [1, 2, 5, 10, 20, 50, 100, 200, 500];

/// Eksen verinin aralığına yakınlaşır: en fazla 4 aralıklı en küçük güzel adım.
ChartRange computeChartRange(List<double> values) {
  final minValue = values.reduce(math.min);
  final maxValue = values.reduce(math.max);
  for (final step in _niceSteps) {
    var low = (minValue / step).floorToDouble() * step;
    var high = (maxValue / step).ceilToDouble() * step;
    if (high == low) {
      low -= step;
      high += step;
    }
    if ((high - low) / step <= 4) return ChartRange(low, high, step);
  }
  final step = _niceSteps.last;
  return ChartRange(
    (minValue / step).floorToDouble() * step,
    (maxValue / step).ceilToDouble() * step + step,
    step,
  );
}

/// Tek seri gelişim grafiği. Noktaya dokununca değeri üstte gösterir.
class NetTrendChart extends StatefulWidget {
  const NetTrendChart({
    super.key,
    required this.points,
    this.target,
    this.unit = 'net',
    this.prefix = '',
  });

  /// Eskiden yeniye sıralı.
  final List<ChartPoint> points;
  final double? target;
  final String unit;
  final String prefix;

  @override
  State<NetTrendChart> createState() => _NetTrendChartState();
}

class _NetTrendChartState extends State<NetTrendChart> {
  late int _selected = widget.points.length - 1;

  @override
  void didUpdateWidget(NetTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length) {
      _selected = widget.points.length - 1;
    }
  }

  String _value(double value) =>
      '${widget.prefix}${formatNet((value * 100).round() / 100)}';

  void _select(Offset position, double width) {
    final count = widget.points.length;
    if (count < 2) return;
    final plot = width - _TrendPainter.left - _TrendPainter.right;
    final raw = (position.dx - _TrendPainter.left) / plot * (count - 1);
    setState(() => _selected = raw.round().clamp(0, count - 1));
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final current = points[_selected.clamp(0, points.length - 1)];
    final target = widget.target;
    final summary = points
        .map(
          (p) => '${formatDayMonth(p.date)} ${_value(p.value)} ${widget.unit}',
        )
        .join(', ');
    final targetText = target == null
        ? ''
        : 'Hedef ${formatNet(target)} ${widget.unit}. ';
    final average = points.length >= 3
        ? points.map((p) => p.value).reduce((a, b) => a + b) / points.length
        : null;
    final averageText = average == null
        ? ''
        : 'Ortalama ${_value(average)} ${widget.unit}. ';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${formatDayMonth(current.date)} · ${_value(current.value)} ${widget.unit}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          image: true,
          label: 'Gelişim grafiği. $targetText$averageText$summary',
          excludeSemantics: true,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _select(d.localPosition, constraints.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _select(d.localPosition, constraints.maxWidth),
              child: CustomPaint(
                size: Size(constraints.maxWidth, 190),
                painter: _TrendPainter(
                  values: [for (final p in points) p.value],
                  firstLabel: formatDayMonth(points.first.date),
                  lastLabel: formatDayMonth(points.last.date),
                  target: target,
                  average: average,
                  selected: _selected.clamp(0, points.length - 1),
                  prefix: widget.prefix,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.firstLabel,
    required this.lastLabel,
    required this.target,
    required this.average,
    required this.selected,
    required this.prefix,
  });

  static const double left = 38;
  static const double right = 10;
  static const double top = 10;
  static const double bottom = 26;

  final List<double> values;
  final String firstLabel;
  final String lastLabel;
  final double? target;
  final double? average;
  final int selected;
  final String prefix;

  @override
  void paint(Canvas canvas, Size size) {
    final axis = computeChartRange(values);
    final low = axis.low;
    final high = axis.high;
    final step = axis.step;
    final range = high - low;
    final plot = Rect.fromLTRB(
      left,
      top,
      size.width - right,
      size.height - bottom,
    );

    double xAt(int i) => values.length == 1
        ? plot.center.dx
        : plot.left + plot.width * i / (values.length - 1);
    double yAt(double v) => plot.bottom - plot.height * (v - low) / range;

    final grid = Paint()
      ..color = AppColors.line
      ..strokeWidth = 1;
    for (var v = low; v <= high + 0.01; v += step) {
      final y = yAt(v);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(canvas, '$prefix${formatNet(v)}', Offset(0, y - 7));
    }

    final goal = target;
    if (goal != null) {
      if (axis.contains(goal)) {
        final y = yAt(goal);
        _dashed(canvas, plot, y, AppColors.inkMuted, 5, 4);
        _text(canvas, 'Hedef ${formatNet(goal)}', Offset(plot.left + 4, y + 3));
      } else {
        // Hedef eksenin dışında: çizgiyi uzatmak yerine kenarda yazılır.
        final above = goal > high;
        _text(
          canvas,
          'Hedef ${formatNet(goal)} ${above ? '↑' : '↓'}',
          Offset(plot.left + 4, above ? plot.top : plot.bottom - 14),
        );
      }
    }

    final mean = average;
    if (mean != null) {
      final y = yAt(mean);
      _dashed(canvas, plot, y, AppColors.ink.withValues(alpha: 0.55), 2, 4);
      _text(
        canvas,
        'Ort. $prefix${formatNet((mean * 100).round() / 100)}',
        Offset(plot.right, y - 15),
        alignRight: true,
      );
    }

    if (values.length > 1) {
      final path = Path()..moveTo(xAt(0), yAt(values[0]));
      for (var i = 1; i < values.length; i++) {
        path.lineTo(xAt(i), yAt(values[i]));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < values.length; i++) {
      final center = Offset(xAt(i), yAt(values[i]));
      final active = i == selected;
      canvas.drawCircle(
        center,
        active ? 8 : 6,
        Paint()..color = AppColors.surface,
      );
      canvas.drawCircle(
        center,
        active ? 6 : 4,
        Paint()..color = active ? AppColors.accent : AppColors.ink,
      );
      if (active) {
        canvas.drawCircle(
          center,
          6,
          Paint()
            ..color = AppColors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }

    _text(canvas, firstLabel, Offset(plot.left - 8, plot.bottom + 8));
    if (values.length > 1) {
      _text(
        canvas,
        lastLabel,
        Offset(plot.right, plot.bottom + 8),
        alignRight: true,
      );
    }
  }

  void _dashed(
    Canvas canvas,
    Rect plot,
    double y,
    Color color,
    double dash,
    double gap,
  ) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = plot.left; x < plot.right; x += dash + gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, plot.right), y),
        paint,
      );
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset, {
    bool alignRight = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: AppColors.inkMuted, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      alignRight ? offset.translate(-painter.width, 0) : offset,
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.selected != selected ||
      old.target != target ||
      old.average != average ||
      old.prefix != prefix ||
      old.firstLabel != firstLabel ||
      old.lastLabel != lastLabel ||
      old.values.length != values.length ||
      !_sameValues(old.values);

  bool _sameValues(List<double> other) {
    for (var i = 0; i < values.length; i++) {
      if (values[i] != other[i]) return false;
    }
    return true;
  }
}
