import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

class LiquidNavItem {
  final String label;
  final IconData icon;
  final IconData? activeIcon;

  const LiquidNavItem({
    required this.label,
    required this.icon,
    this.activeIcon,
  });
}

/// Navbar iOS 26 True Transparent Liquid Glass + Landai Downward Neon Wave (~~~╰───╯~~~):
/// - Gelombang ke bawah dibuat LEBAR & DANGKAL (landai mulus, tidak curam seperti lubang U).
/// - Kaca bening tembus pandang tanpa RepaintBoundary dan tanpa bayangan gelap di balik kaca.
/// - Menggunakan proporsi & tipografi antarmuka iPhone terbaru.
class LiquidGlassFloatingNavBar extends StatefulWidget {
  final List<LiquidNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const LiquidGlassFloatingNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  State<LiquidGlassFloatingNavBar> createState() =>
      _LiquidGlassFloatingNavBarState();
}

class _LiquidGlassFloatingNavBarState extends State<LiquidGlassFloatingNavBar>
    with SingleTickerProviderStateMixin {
  static const double _barHeight = 56.0;
  static const double _topFloatSpace = 28.0;
  static const double _totalHeight = _barHeight + _topFloatSpace; // 84px

  // Pengaturan kelandaian gelombang:
  // _waveDepth dibuat dangkal (12.5px) dan _waveHalfWidth dibuat lebar (44px -> total 88px!)
  // sehingga kemiringan gelombangnya sangat landai, halus, dan mengalir seperti air.
  static const double _cornerRadius = 17.0;
  static const double _orbSize = 38.0;
  static const double _waveDepth = 12.5;
  static const double _waveHalfWidth = 44.0;

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  late double _fromPos = widget.currentIndex.toDouble();
  late double _toPos = widget.currentIndex.toDouble();
  double? _dragPos;

  @override
  void didUpdateWidget(covariant LiquidGlassFloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && _dragPos == null) {
      _animateTo(widget.currentIndex.toDouble());
    }
  }

  void _animateTo(double target) {
    _fromPos = _currentPos;
    _toPos = target;
    if (MediaQuery.disableAnimationsOf(context)) {
      _anim.value = 1.0;
    } else {
      _anim.forward(from: 0.0);
    }
  }

  double get _currentPos {
    if (_dragPos != null) return _dragPos!;
    final curved = Curves.easeOutCubic.transform(_anim.value);
    return lerpDouble(_fromPos, _toPos, curved) ?? _toPos;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _handleDragUpdate(DragUpdateDetails d, double usableW, double innerPad) {
    final slotW = usableW / widget.items.length;
    final localX = d.localPosition.dx - innerPad;
    final rawIndex = (localX / slotW) - 0.5;
    setState(() {
      _dragPos = rawIndex.clamp(0.0, (widget.items.length - 1).toDouble());
    });
  }

  void _handleDragEnd() {
    final p = _dragPos;
    if (p == null) return;
    final snapped = p.round().clamp(0, widget.items.length - 1);
    setState(() {
      _fromPos = p;
      _dragPos = null;
    });
    _animateTo(snapped.toDouble());
    if (snapped != widget.currentIndex) {
      HapticFeedback.selectionClick();
      widget.onTap(snapped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        bottomInset > 0 ? (bottomInset * 0.55).clamp(8.0, 18.0) : 14.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottomPad),
      child: SizedBox(
        height: _totalHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalW = constraints.maxWidth;
            const innerPad = 18.0;
            final usableW = totalW - (innerPad * 2);
            final slotW = usableW / widget.items.length;

            return AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                final pos = _currentPos;
                final centerX = innerPad + (pos + 0.5) * slotW;
                final orbLeft = centerX - (_orbSize / 2);
                final activeIdx =
                    pos.round().clamp(0, widget.items.length - 1);

                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (d) =>
                      _handleDragUpdate(d, usableW, innerPad),
                  onHorizontalDragEnd: (_) => _handleDragEnd(),
                  onHorizontalDragCancel: _handleDragEnd,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // =====================================================
                      // LAYER 1: Kapsul True Crystal-Clear Liquid Glass
                      // dengan Gelombang Cekung Landai (~~~╰───╯~~~)
                      // =====================================================
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: _barHeight,
                        child: CustomPaint(
                          painter: _ExteriorOnlyGlowPainter(
                            centerX: centerX,
                            cornerRadius: _cornerRadius,
                            waveDepth: _waveDepth,
                            waveHalfWidth: _waveHalfWidth,
                            isDark: p.isDark,
                            neonColor: p.cyan,
                          ),
                          foregroundPainter: _DownwardNeonWaveBorderPainter(
                            centerX: centerX,
                            cornerRadius: _cornerRadius,
                            waveDepth: _waveDepth,
                            waveHalfWidth: _waveHalfWidth,
                            isDark: p.isDark,
                            neonColor: p.cyan,
                          ),
                          child: ClipPath(
                            clipper: _DownwardWaveClipper(
                              centerX: centerX,
                              cornerRadius: _cornerRadius,
                              waveDepth: _waveDepth,
                              waveHalfWidth: _waveHalfWidth,
                            ),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: p.isDark
                                        ? [
                                            Colors.white
                                                .withValues(alpha: 0.055),
                                            Colors.white
                                                .withValues(alpha: 0.020),
                                          ]
                                        : [
                                            Colors.white
                                                .withValues(alpha: 0.32),
                                            Colors.white
                                                .withValues(alpha: 0.16),
                                          ],
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: innerPad,
                                  ),
                                  child: Row(
                                    children: List.generate(
                                      widget.items.length,
                                      (i) {
                                        final dist =
                                            (i - pos).abs().clamp(0.0, 1.0);
                                        final iconOpacity =
                                            Curves.easeIn.transform(dist);
                                        final isClosest = i == activeIdx;

                                        final activeLabelColor = p.isDark
                                            ? const Color(0xFF67E8F9)
                                            : const Color(0xFF0E7490);
                                        final inactiveColor = p.isDark
                                            ? Colors.white
                                                .withValues(alpha: 0.86)
                                            : const Color(0xFF111827)
                                                .withValues(alpha: 0.82);

                                        return Expanded(
                                          child: Semantics(
                                            button: true,
                                            selected: isClosest,
                                            label: widget.items[i].label,
                                            child: GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: () {
                                                if (i != widget.currentIndex) {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  widget.onTap(i);
                                                }
                                              },
                                              child: SizedBox(
                                                height: _barHeight,
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    Positioned(
                                                      top: 9,
                                                      child: Opacity(
                                                        opacity: iconOpacity,
                                                        child: Icon(
                                                          widget.items[i].icon,
                                                          size: 20,
                                                          color: inactiveColor,
                                                        ),
                                                      ),
                                                    ),
                                                    Positioned(
                                                      left: 0,
                                                      right: 0,
                                                      bottom: 8,
                                                      child: Text(
                                                        widget.items[i].label,
                                                        textAlign:
                                                            TextAlign.center,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontWeight: isClosest
                                                              ? FontWeight.w600
                                                              : FontWeight.w500,
                                                          letterSpacing: -0.24,
                                                          color: Color.lerp(
                                                            activeLabelColor,
                                                            inactiveColor,
                                                            dist,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // =====================================================
                      // LAYER 2: Lensa Bulat Kaca Transparan Melayang Halus
                      // Tepat di Atas Ayunan Gelombang Landai (tanpa garis bertumpuk!)
                      // =====================================================
                      Positioned(
                        left: orbLeft,
                        // barTop = 28, valleyBottom = 28 + 12.5 = 40.5;
                        // orbTop = 0..38 -> jarak bersih 2.5px di atas lembah landai (tidak dempet/numpuk!)
                        top: 0.0,
                        width: _orbSize,
                        height: _orbSize,
                        child: GestureDetector(
                          onTap: () => HapticFeedback.selectionClick(),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: p.cyan.withValues(
                                    alpha: p.isDark ? 0.34 : 0.24,
                                  ),
                                  blurRadius: 16,
                                  spreadRadius: 0,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: BackdropFilter(
                                filter: ImageFilter.blur(
                                  sigmaX: 8.0,
                                  sigmaY: 8.0,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: const Alignment(-0.25, -0.35),
                                      radius: 0.95,
                                      colors: p.isDark
                                          ? [
                                              Colors.white
                                                  .withValues(alpha: 0.16),
                                              const Color(0xFF22D3EE)
                                                  .withValues(alpha: 0.24),
                                            ]
                                          : [
                                              Colors.white
                                                  .withValues(alpha: 0.55),
                                              const Color(0xFF22D3EE)
                                                  .withValues(alpha: 0.30),
                                            ],
                                    ),
                                    border: Border.all(
                                      color: p.isDark
                                          ? const Color(0xFFA5F3FC)
                                              .withValues(alpha: 0.82)
                                          : Colors.white
                                              .withValues(alpha: 0.92),
                                      width: 1.25,
                                    ),
                                  ),
                                  child: Center(
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                        opacity: anim,
                                        child: ScaleTransition(
                                          scale: Tween<double>(
                                            begin: 0.80,
                                            end: 1.0,
                                          ).animate(anim),
                                          child: child,
                                        ),
                                      ),
                                      child: Icon(
                                        widget.items[activeIdx].activeIcon ??
                                            widget.items[activeIdx].icon,
                                        key: ValueKey<int>(activeIdx),
                                        size: 19,
                                        color: p.isDark
                                            ? Colors.white
                                            : const Color(0xFF0E7490),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Membangun Path kapsul dengan gelombang ke bawah yang SANGAT LANDAI & MENGALIR (~~~╰───╯~~~).
Path _buildDownwardNeonWavePath(
  Size size, {
  required double centerX,
  required double cornerRadius,
  required double waveDepth,
  required double waveHalfWidth,
  double inset = 0.0,
}) {
  final w = size.width;
  final h = size.height;
  final cr = (cornerRadius - inset).clamp(8.0, (h / 2) - inset);

  final top = inset;
  final bottom = h - inset;
  final left = inset;
  final right = w - inset;

  // Rentang kiri & kanan independen agar bahu bagian dalam tetap lebar maksimal (44px)
  // meskipun berada di tab paling kiri (Dasbor) atau paling kanan (Profil).
  final leftSpan = (centerX - (left + cr + 1.0)).clamp(22.0, waveHalfWidth);
  final rightSpan = ((right - cr - 1.0) - centerX).clamp(22.0, waveHalfWidth);

  final startX = centerX - leftSpan;
  final endX = centerX + rightSpan;
  final valleyY = top + waveDepth;

  // Faktor kontrol tinggi (0.54 & 0.58) menghasilkan kemiringan cosinus yang sangat landai & tumpul
  final path = Path()
    ..moveTo(left + cr, top)
    ..lineTo(startX, top)
    ..cubicTo(
      startX + leftSpan * 0.52,
      top,
      centerX - leftSpan * 0.56,
      valleyY,
      centerX,
      valleyY,
    )
    ..cubicTo(
      centerX + rightSpan * 0.56,
      valleyY,
      endX - rightSpan * 0.52,
      top,
      endX,
      top,
    )
    ..lineTo(right - cr, top)
    ..arcToPoint(
      Offset(right, top + cr),
      radius: Radius.circular(cr),
      clockwise: true,
    )
    ..lineTo(right, bottom - cr)
    ..arcToPoint(
      Offset(right - cr, bottom),
      radius: Radius.circular(cr),
      clockwise: true,
    )
    ..lineTo(left + cr, bottom)
    ..arcToPoint(
      Offset(left, bottom - cr),
      radius: Radius.circular(cr),
      clockwise: true,
    )
    ..lineTo(left, top + cr)
    ..arcToPoint(
      Offset(left + cr, top),
      radius: Radius.circular(cr),
      clockwise: true,
    )
    ..close();

  return path;
}

class _DownwardWaveClipper extends CustomClipper<Path> {
  final double centerX;
  final double cornerRadius;
  final double waveDepth;
  final double waveHalfWidth;

  _DownwardWaveClipper({
    required this.centerX,
    required this.cornerRadius,
    required this.waveDepth,
    required this.waveHalfWidth,
  });

  @override
  Path getClip(Size size) => _buildDownwardNeonWavePath(
        size,
        centerX: centerX,
        cornerRadius: cornerRadius,
        waveDepth: waveDepth,
        waveHalfWidth: waveHalfWidth,
      );

  @override
  bool shouldReclip(covariant _DownwardWaveClipper old) =>
      old.centerX != centerX || old.waveDepth != waveDepth;
}

class _ExteriorOnlyGlowPainter extends CustomPainter {
  final double centerX;
  final double cornerRadius;
  final double waveDepth;
  final double waveHalfWidth;
  final bool isDark;
  final Color neonColor;

  _ExteriorOnlyGlowPainter({
    required this.centerX,
    required this.cornerRadius,
    required this.waveDepth,
    required this.waveHalfWidth,
    required this.isDark,
    required this.neonColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barPath = _buildDownwardNeonWavePath(
      size,
      centerX: centerX,
      cornerRadius: cornerRadius,
      waveDepth: waveDepth,
      waveHalfWidth: waveHalfWidth,
    );

    final exteriorMask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTRB(-60, -60, size.width + 60, size.height + 60))
      ..addPath(barPath, Offset.zero);

    canvas.save();
    canvas.clipPath(exteriorMask);

    canvas.save();
    canvas.translate(0, 6);
    canvas.drawPath(
      barPath,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.22 : 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();

    final glowRect = Rect.fromLTWH(centerX - 76, -8, 152, size.height + 16);
    final neonGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
      ..shader = LinearGradient(
        colors: [
          neonColor.withValues(alpha: 0.0),
          neonColor.withValues(alpha: isDark ? 0.72 : 0.48),
          neonColor.withValues(alpha: 0.0),
        ],
      ).createShader(glowRect);
    canvas.drawPath(barPath, neonGlowPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExteriorOnlyGlowPainter old) =>
      old.centerX != centerX || old.isDark != isDark;
}

class _DownwardNeonWaveBorderPainter extends CustomPainter {
  final double centerX;
  final double cornerRadius;
  final double waveDepth;
  final double waveHalfWidth;
  final bool isDark;
  final Color neonColor;

  _DownwardNeonWaveBorderPainter({
    required this.centerX,
    required this.cornerRadius,
    required this.waveDepth,
    required this.waveHalfWidth,
    required this.isDark,
    required this.neonColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildDownwardNeonWavePath(
      size,
      centerX: centerX,
      cornerRadius: cornerRadius,
      waveDepth: waveDepth,
      waveHalfWidth: waveHalfWidth,
      inset: 0.65,
    );

    final baseRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.24)
          : Colors.white.withValues(alpha: 0.82);
    canvas.drawPath(path, baseRim);

    final waveSpanRect = Rect.fromLTWH(centerX - 68, 0, 136, size.height);
    final neonCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..shader = LinearGradient(
        colors: [
          neonColor.withValues(alpha: 0.0),
          isDark ? const Color(0xFFA5F3FC) : const Color(0xFF06B6D4),
          neonColor.withValues(alpha: 0.0),
        ],
      ).createShader(waveSpanRect);
    canvas.drawPath(path, neonCore);
  }

  @override
  bool shouldRepaint(covariant _DownwardNeonWaveBorderPainter old) =>
      old.centerX != centerX || old.isDark != isDark;
}
