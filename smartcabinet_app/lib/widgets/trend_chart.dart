import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/history_data.dart';

const double _kLeft = 36;
const double _kRight = 8;
const double _kTop = 14;
const double _kBottom = 26;

String _p2(int n) => n.toString().padLeft(2, '0');

class TrendChart extends StatefulWidget {
  final List<HistoryPoint> points;
  final Color color;
  final String unit;
  final int decimals;
  final double? threshold;
  final bool showHoursOnAxis;

  const TrendChart({
    super.key,
    required this.points,
    required this.color,
    required this.unit,
    this.decimals = 1,
    this.threshold,
    this.showHoursOnAxis = false,
  });

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _sel;

  @override
  void didUpdateWidget(covariant TrendChart old) {
    super.didUpdateWidget(old);
    if (!identical(old.points, widget.points)) _sel = null;
  }

  @override
  Widget build(BuildContext context) {
    final pts = widget.points;
    final pal = context.palette;
    if (pts.length < 2) return const SizedBox(height: 220);

    final sel = (_sel ?? (pts.length * 0.58).round()).clamp(0, pts.length - 1);
    final p = pts[sel];
    final frac = sel / (pts.length - 1);

    var lo = pts.map((e) => e.v).reduce(math.min);
    var hi = pts.map((e) => e.v).reduce(math.max);
    final pad = math.max((hi - lo) * 0.18, 1.0);
    lo = (lo - pad).floorToDouble();
    hi = (hi + pad).ceilToDouble();

    final timeStr = widget.showHoursOnAxis
        ? '${_p2(p.t.hour)}:${_p2(p.t.minute)}'
        : '${_p2(p.t.day)}/${_p2(p.t.month)} ${_p2(p.t.hour)}:00';

    return Column(
      children: [
        Align(
          alignment: Alignment((frac * 2 - 1).clamp(-0.85, 0.85), 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: pal.border),
            ),
            child: Text(
              '$timeStr • ${p.v.toStringAsFixed(widget.decimals)}${widget.unit}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: widget.color,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 190,
          child: LayoutBuilder(builder: (context, c) {
            void pick(double dx) {
              final w = c.maxWidth - _kLeft - _kRight;
              final f = ((dx - _kLeft) / w).clamp(0.0, 1.0);
              setState(() => _sel = (f * (pts.length - 1)).round());
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => pick(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => pick(d.localPosition.dx),
              child: CustomPaint(
                size: Size(c.maxWidth, 190),
                painter: _ChartPainter(
                  points: pts,
                  color: widget.color,
                  gridColor: pal.border,
                  labelColor: pal.muted,
                  dotFill: pal.card,
                  selected: sel,
                  yMin: lo,
                  yMax: hi,
                  threshold: widget.threshold,
                  showHoursOnAxis: widget.showHoursOnAxis,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<HistoryPoint> points;
  final Color color;
  final Color gridColor;
  final Color labelColor;
  final Color dotFill;
  final int selected;
  final double yMin;
  final double yMax;
  final double? threshold;
  final bool showHoursOnAxis;

  _ChartPainter({
    required this.points,
    required this.color,
    required this.gridColor,
    required this.labelColor,
    required this.dotFill,
    required this.selected,
    required this.yMin,
    required this.yMax,
    required this.threshold,
    required this.showHoursOnAxis,
  });

  TextPainter _tp(String s) => TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(fontSize: 11, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - _kLeft - _kRight;
    final h = size.height - _kTop - _kBottom;
    final n = points.length;

    double xAt(int i) => _kLeft + (n <= 1 ? 0 : i / (n - 1) * w);
    double yAt(double v) => _kTop + (1 - (v - yMin) / (yMax - yMin)) * h;

    // Garis putus-putus horizontal + label Y
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final range = yMax - yMin;
    for (var k = 0; k <= 4; k++) {
      final y = _kTop + h * k / 4;
      for (double x = _kLeft; x < size.width - _kRight; x += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 2.5, size.width - _kRight), y),
          grid,
        );
      }
      final val = yMax - range * k / 4;
      final suffix = range < 40 ? '°' : '';
      final tp = _tp('${val.toStringAsFixed(0)}$suffix');
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    // Label sumbu X
    const xCount = 6;
    for (var i = 0; i < xCount; i++) {
      final idx = (i / (xCount - 1) * (n - 1)).round();
      final t = points[idx].t;
      final label = showHoursOnAxis
          ? '${_p2(t.hour)}:00'
          : '${_p2(t.day)}/${_p2(t.month)}';
      final tp = _tp(label);
      final x =
          (xAt(idx) - tp.width / 2).clamp(_kLeft - 4, size.width - tp.width);
      tp.paint(canvas, Offset(x, size.height - _kBottom + 8));
    }

    // Kurva halus Catmull-Rom / Bezier
    final coords = [
      for (var i = 0; i < n; i++) Offset(xAt(i), yAt(points[i].v)),
    ];
    final line = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < n - 1; i++) {
      final p0 = coords[math.max(0, i - 1)];
      final p1 = coords[i];
      final p2 = coords[i + 1];
      final p3 = coords[math.min(n - 1, i + 2)];
      final c1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6,
        (p1.dy + (p2.dy - p0.dy) / 6).clamp(_kTop, _kTop + h),
      );
      final c2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6,
        (p2.dy - (p3.dy - p1.dy) / 6).clamp(_kTop, _kTop + h),
      );
      line.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    final fill = Path.from(line)
      ..lineTo(coords.last.dx, _kTop + h)
      ..lineTo(coords.first.dx, _kTop + h)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(_kLeft, _kTop, w, h)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Garis vertikal putus-putus + halo titik terpilih
    final sx = coords[selected].dx;
    final sy = coords[selected].dy;
    final guidePaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (double y = _kTop; y < _kTop + h; y += 6) {
      canvas.drawLine(Offset(sx, y), Offset(sx, math.min(y + 3, _kTop + h)),
          guidePaint);
    }

    canvas.drawCircle(
      Offset(sx, sy),
      9,
      Paint()..color = color.withValues(alpha: 0.22),
    );
    canvas.drawCircle(Offset(sx, sy), 4.5, Paint()..color = color);
    canvas.drawCircle(
      Offset(sx, sy),
      4.5,
      Paint()
        ..color = dotFill
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => true;
}
