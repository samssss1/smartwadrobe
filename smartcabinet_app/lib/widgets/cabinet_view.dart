import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Digital Twin Lemari 3D interaktif sesuai desain Figma `06 · 3D View`.
class CabinetView extends StatefulWidget {
  final bool lamp;
  final bool peltier;
  final bool fan;

  const CabinetView({
    super.key,
    required this.lamp,
    required this.peltier,
    required this.fan,
  });

  @override
  State<CabinetView> createState() => _CabinetViewState();
}

class _CabinetViewState extends State<CabinetView> {
  double _angle = 0.62;
  double _pitch = 0.30;
  double _zoom = 1.0;
  double _baseZoom = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => setState(() {
        _angle = 0.62;
        _pitch = 0.30;
        _zoom = 1.0;
      }),
      onScaleStart: (_) => _baseZoom = _zoom,
      onScaleUpdate: (d) {
        setState(() {
          _angle += d.focalPointDelta.dx * 0.012;
          _pitch = (_pitch + d.focalPointDelta.dy * 0.010).clamp(-1.4, 1.4);
          if (d.scale != 1.0) {
            _zoom = (_baseZoom * d.scale).clamp(0.75, 1.55);
          }
        });
      },
      child: CustomPaint(
        size: Size.infinite,
        painter: _CabinetPainter(
          angle: _angle,
          pitch: _pitch,
          zoom: _zoom,
          lamp: widget.lamp,
          peltier: widget.peltier,
          fan: widget.fan,
        ),
      ),
    );
  }
}

class _V {
  final double x, y, z;
  const _V(this.x, this.y, this.z);
}

class _Face {
  final _V n;
  final List<_V> c;
  final bool front;
  final bool top;
  const _Face(this.n, this.c, {this.front = false, this.top = false});
}

class _CabinetPainter extends CustomPainter {
  final double angle;
  final double pitch;
  final double zoom;
  final bool lamp;
  final bool peltier;
  final bool fan;

  _CabinetPainter({
    required this.angle,
    required this.pitch,
    required this.zoom,
    required this.lamp,
    required this.peltier,
    required this.fan,
  });

  static const double _hw = 0.54, _hh = 0.96, _hd = 0.42;
  static const double _cam = 5.0, _f = 4.0;

  static const List<_Face> _faces = [
    _Face(_V(0, 0, 1), [
      _V(-_hw, _hh, _hd),
      _V(_hw, _hh, _hd),
      _V(_hw, -_hh, _hd),
      _V(-_hw, -_hh, _hd),
    ], front: true),
    _Face(_V(0, 0, -1), [
      _V(_hw, _hh, -_hd),
      _V(-_hw, _hh, -_hd),
      _V(-_hw, -_hh, -_hd),
      _V(_hw, -_hh, -_hd),
    ]),
    _Face(_V(1, 0, 0), [
      _V(_hw, _hh, _hd),
      _V(_hw, _hh, -_hd),
      _V(_hw, -_hh, -_hd),
      _V(_hw, -_hh, _hd),
    ]),
    _Face(_V(-1, 0, 0), [
      _V(-_hw, _hh, -_hd),
      _V(-_hw, _hh, _hd),
      _V(-_hw, -_hh, _hd),
      _V(-_hw, -_hh, -_hd),
    ]),
    _Face(_V(0, 1, 0), [
      _V(-_hw, _hh, -_hd),
      _V(_hw, _hh, -_hd),
      _V(_hw, _hh, _hd),
      _V(-_hw, _hh, _hd),
    ], top: true),
    _Face(_V(0, -1, 0), [
      _V(-_hw, -_hh, _hd),
      _V(_hw, -_hh, _hd),
      _V(_hw, -_hh, -_hd),
      _V(-_hw, -_hh, -_hd),
    ]),
  ];

  _V _rot(_V p) {
    final ca = math.cos(angle), sa = math.sin(angle);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    final x1 = p.x * ca + p.z * sa;
    final z1 = -p.x * sa + p.z * ca;
    final y2 = p.y * cp - z1 * sp;
    final z2 = p.y * sp + z1 * cp;
    return _V(x1, y2, z2);
  }

  Offset _bilinear(List<Offset> p, double u, double v) {
    final top = Offset.lerp(p[0], p[1], u)!;
    final bottom = Offset.lerp(p[3], p[2], u)!;
    return Offset.lerp(top, bottom, v)!;
  }

  Path _poly(List<Offset> pts) {
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 8;
    final s = size.height * 0.30 * zoom;

    Offset proj(_V p) {
      final k = _f / (_cam - p.z);
      return Offset(cx + p.x * k * s, cy - p.y * k * s);
    }

    // Contact shadow + 360 rotation arc sesuai Figma 3D View
    final base = proj(_rot(const _V(0, -_hh, 0)));
    canvas.drawOval(
      Rect.fromCenter(center: base + const Offset(0, 6), width: s * 2.1, height: s * 0.45),
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.black.withValues(alpha: 0.45), Colors.transparent],
        ).createShader(
          Rect.fromCenter(center: base, width: s * 2.1, height: s * 0.45),
        ),
    );

    final arcRect = Rect.fromCenter(
      center: Offset(cx, size.height * 0.80),
      width: size.width * 0.62,
      height: 32,
    );
    canvas.drawArc(
      arcRect,
      0.15,
      math.pi - 0.30,
      false,
      Paint()
        ..color = const Color(0xFF64748B).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    const light = _V(-0.4, 0.65, 0.70);

    for (final f in _faces) {
      final nr = _rot(f.n);
      final rc = f.c.map(_rot).toList();
      final center = _V(
        rc.map((e) => e.x).reduce((a, b) => a + b) / 4,
        rc.map((e) => e.y).reduce((a, b) => a + b) / 4,
        rc.map((e) => e.z).reduce((a, b) => a + b) / 4,
      );
      final visible =
          nr.x * -center.x + nr.y * -center.y + nr.z * (_cam - center.z);
      if (visible <= 0) continue;

      final pts = rc.map(proj).toList();
      final intensity =
          (nr.x * light.x + nr.y * light.y + nr.z * light.z).clamp(0.0, 1.0);
      final bodyColor = Color.lerp(
        const Color(0xFF1E293B),
        const Color(0xFF475569),
        intensity,
      )!;

      canvas.drawPath(_poly(pts), Paint()..color = bodyColor);

      if (f.front) {
        _drawGlass(canvas, pts);
      } else if (f.top) {
        // Grille kipas melingkar di bagian atas lemari sesuai Figma
        final topCenter = _bilinear(pts, 0.5, 0.5);
        canvas.drawOval(
          Rect.fromCenter(center: topCenter, width: s * 0.56, height: s * 0.28),
          Paint()..color = const Color(0xFF0F172A),
        );
        canvas.drawOval(
          Rect.fromCenter(center: topCenter, width: s * 0.56, height: s * 0.28),
          Paint()
            ..color = fan ? AppColors.cyan : const Color(0xFF64748B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      canvas.drawPath(
        _poly(pts),
        Paint()
          ..color = const Color(0xFF64748B).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
  }

  void _drawGlass(Canvas canvas, List<Offset> pts) {
    final glass = [
      _bilinear(pts, 0.09, 0.05),
      _bilinear(pts, 0.91, 0.05),
      _bilinear(pts, 0.91, 0.95),
      _bilinear(pts, 0.09, 0.95),
    ];
    final bounds = _poly(glass).getBounds();

    final topColor =
        lamp ? const Color(0xFFFCD34D) : const Color(0xFF22D3EE);
    final bottomColor =
        peltier ? const Color(0xFF34D399) : const Color(0xFF155E75);

    canvas.drawPath(
      _poly(glass),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            topColor.withValues(alpha: lamp ? 0.65 : 0.42),
            bottomColor.withValues(alpha: peltier ? 0.60 : 0.36),
          ],
        ).createShader(bounds),
    );

    // Heatsink Peltier di dinding belakang atas rak
    final peltierBox = [
      _bilinear(pts, 0.52, 0.28),
      _bilinear(pts, 0.84, 0.28),
      _bilinear(pts, 0.84, 0.47),
      _bilinear(pts, 0.52, 0.47),
    ];
    canvas.drawPath(
      _poly(peltierBox),
      Paint()
        ..color = peltier
            ? const Color(0xFFBAE6FD)
            : const Color(0xFF94A3B8).withValues(alpha: 0.75),
    );

    // Dua rak interior
    final shelf = Paint()
      ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.75)
      ..strokeWidth = 3.0;
    for (final v in [0.49, 0.72]) {
      canvas.drawLine(_bilinear(pts, 0.10, v), _bilinear(pts, 0.90, v), shelf);
    }

    // Modul sensor hijau di bagian bawah
    final sensorBox = [
      _bilinear(pts, 0.24, 0.78),
      _bilinear(pts, 0.44, 0.78),
      _bilinear(pts, 0.44, 0.88),
      _bilinear(pts, 0.24, 0.88),
    ];
    canvas.drawPath(_poly(sensorBox), Paint()..color = AppColors.green);

    // Garis LED vertikal di sisi kiri kaca
    canvas.drawLine(
      _bilinear(pts, 0.12, 0.08),
      _bilinear(pts, 0.12, 0.90),
      Paint()
        ..color = lamp ? const Color(0xFFFDE68A) : AppColors.cyan
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    if (fan) {
      final air = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (final v in [0.14, 0.20]) {
        canvas.drawLine(_bilinear(pts, 0.28, v), _bilinear(pts, 0.68, v), air);
      }
    }

    canvas.drawPath(
      _poly(glass),
      Paint()
        ..color = AppColors.cyan.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _CabinetPainter old) =>
      old.angle != angle ||
      old.pitch != pitch ||
      old.zoom != zoom ||
      old.lamp != lamp ||
      old.peltier != peltier ||
      old.fan != fan;
}
