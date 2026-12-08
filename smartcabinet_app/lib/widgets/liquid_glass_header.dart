import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Pembungkus halaman standar yang meletakkan konten scroll di lapisan penuh (Positioned.fill)
/// dan meletakkan `LiquidGlassHeader` melayang di atasnya, sehingga saat halaman digulir ke atas,
/// seluruh kartu/grafik benar-benar tembus & berembun di balik kaca header!
class LiquidGlassPageLayout extends StatelessWidget {
  final Widget header;
  final Widget Function(BuildContext context, double topPadding) builder;
  final double headerBaseHeight;

  const LiquidGlassPageLayout({
    super.key,
    required this.header,
    required this.builder,
    this.headerBaseHeight = 82.0,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final contentTopPad = topInset + headerBaseHeight + 14.0;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Stack(
          children: [
            Positioned.fill(
              child: builder(context, contentTopPad),
            ),
            if (topInset > 0)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: topInset + 8,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          p.bg.withValues(alpha: 0.86),
                          p.bg.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: topInset + 8.0,
              left: 14,
              right: 14,
              child: header,
            ),
          ],
        ),
      ),
    );
  }
}

/// Header berbentuk Kapsul Kaca iOS 26 Liquid Glass yang Benar-Benar Bening Tembus Pandang:
/// - Tanpa RepaintBoundary agar BackdropFilter memburamkan konten nyata yang lewat di belakangnya.
/// - Bayangan luar menggunakan masking PathFillType.evenOdd agar 0% warna hitam masuk ke balik kaca.
class LiquidGlassHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget> actions;

  const LiquidGlassHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.actions = const [],
  });

  static const double _radius = 22.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return CustomPaint(
      painter: _HeaderExteriorShadowPainter(
        radius: _radius,
        isDark: p.isDark,
        accentColor: p.cyan,
      ),
      foregroundPainter: _HeaderSpecularRimPainter(
        radius: _radius,
        isDark: p.isDark,
        accentColor: p.cyan,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8.5, sigmaY: 8.5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.isDark
                    ? [
                        Colors.white.withValues(alpha: 0.060),
                        Colors.white.withValues(alpha: 0.022),
                      ]
                    : [
                        Colors.white.withValues(alpha: 0.34),
                        Colors.white.withValues(alpha: 0.18),
                      ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (eyebrow != null) ...[
                          Text(
                            eyebrow!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.2,
                              color: p.muted,
                            ),
                          ),
                          const SizedBox(height: 1),
                        ],
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.45,
                            height: 1.15,
                            color: p.text,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -0.2,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: actions,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol ikon kaca bening pendamping di dalam `LiquidGlassHeader`.
class LiquidGlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool showDot;

  const LiquidGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: p.isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.85),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 19, color: p.text),
                  if (showDot)
                    Positioned(
                      right: -1,
                      top: -1,
                      child: Container(
                        width: 7.5,
                        height: 7.5,
                        decoration: BoxDecoration(
                          color: p.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderExteriorShadowPainter extends CustomPainter {
  final double radius;
  final bool isDark;
  final Color accentColor;

  _HeaderExteriorShadowPainter({
    required this.radius,
    required this.isDark,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final barPath = Path()..addRRect(rrect);

    // Lubangi bagian dalam kaca agar bayangan HANYA berada di luar kapsul
    final exteriorMask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTRB(-40, -40, size.width + 40, size.height + 40))
      ..addPath(barPath, Offset.zero);

    canvas.save();
    canvas.clipPath(exteriorMask);

    canvas.save();
    canvas.translate(0, 6);
    canvas.drawPath(
      barPath,
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.20 : 0.07)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeaderExteriorShadowPainter old) =>
      old.isDark != isDark || old.radius != radius;
}

class _HeaderSpecularRimPainter extends CustomPainter {
  final double radius;
  final bool isDark;
  final Color accentColor;

  _HeaderSpecularRimPainter({
    required this.radius,
    required this.isDark,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(radius - 0.6),
    );

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.42),
                Colors.white.withValues(alpha: 0.12),
                accentColor.withValues(alpha: 0.34),
              ]
            : [
                Colors.white.withValues(alpha: 0.95),
                const Color(0xFF0F172A).withValues(alpha: 0.08),
                Colors.white.withValues(alpha: 0.85),
              ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _HeaderSpecularRimPainter old) =>
      old.isDark != isDark || old.radius != radius;
}
