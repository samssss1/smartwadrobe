import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';

enum AppToastType { success, info, warning, error }

/// Navigator key global agar AppToast selalu tampil di dalam kanvas aplikasi HP
/// dan tetap bertahan mulus meskipun halaman pemanggil baru saja memanggil `Navigator.pop()`.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Notifikasi kapsul melayang di bagian atas bergaya iOS Dynamic Island / Liquid Glass:
/// - Ringkas, elegan, transparan berembun (mengikuti mode Terang & Gelap).
/// - Tidak menghalangi tombol aksi bawah maupun navbar Liquid Glass.
/// - Layar di bawahnya tetap 100% bisa disentuh/digulir tanpa terhalang.
/// - Otomatis menghilang halus, atau bisa diusap ke atas / diketuk untuk menutup instan.
class AppToast {
  static OverlayEntry? _activeEntry;
  static VoidCallback? _dismissCurrent;

  static void show(
    BuildContext context, {
    required String title,
    String? subtitle,
    AppToastType type = AppToastType.info,
    IconData? icon,
    Duration? duration,
  }) {
    // Tutup instan notifikasi sebelumnya agar tidak pernah menumpuk
    _dismissCurrent?.call();
    _removeActiveEntry();

    final overlay = appNavigatorKey.currentState?.overlay ??
        Overlay.maybeOf(context, rootOverlay: true) ??
        Overlay.maybeOf(context);
    if (overlay == null) return;

    final effectiveDuration = duration ??
        (type == AppToastType.error
            ? const Duration(milliseconds: 3500)
            : const Duration(milliseconds: 2700));

    HapticFeedback.selectionClick();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _LiquidGlassToastHost(
        title: title,
        subtitle: subtitle,
        type: type,
        customIcon: icon,
        duration: effectiveDuration,
        registerDismiss: (fn) => _dismissCurrent = fn,
        onRemoved: () {
          if (_activeEntry == entry) {
            _removeActiveEntry();
          }
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void success(
    BuildContext context,
    String title, {
    String? subtitle,
    IconData? icon,
  }) =>
      show(
        context,
        title: title,
        subtitle: subtitle,
        type: AppToastType.success,
        icon: icon,
      );

  static void info(
    BuildContext context,
    String title, {
    String? subtitle,
    IconData? icon,
  }) =>
      show(
        context,
        title: title,
        subtitle: subtitle,
        type: AppToastType.info,
        icon: icon,
      );

  static void warning(
    BuildContext context,
    String title, {
    String? subtitle,
    IconData? icon,
  }) =>
      show(
        context,
        title: title,
        subtitle: subtitle,
        type: AppToastType.warning,
        icon: icon,
      );

  static void error(
    BuildContext context,
    String title, {
    String? subtitle,
    IconData? icon,
  }) =>
      show(
        context,
        title: title,
        subtitle: subtitle,
        type: AppToastType.error,
        icon: icon,
      );

  static void dismiss() {
    _dismissCurrent?.call();
    _removeActiveEntry();
  }

  static void _removeActiveEntry() {
    _dismissCurrent = null;
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _LiquidGlassToastHost extends StatefulWidget {
  final String title;
  final String? subtitle;
  final AppToastType type;
  final IconData? customIcon;
  final Duration duration;
  final ValueChanged<VoidCallback> registerDismiss;
  final VoidCallback onRemoved;

  const _LiquidGlassToastHost({
    required this.title,
    required this.subtitle,
    required this.type,
    required this.customIcon,
    required this.duration,
    required this.registerDismiss,
    required this.onRemoved,
  });

  @override
  State<_LiquidGlassToastHost> createState() => _LiquidGlassToastHostState();
}

class _LiquidGlassToastHostState extends State<_LiquidGlassToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  late final Animation<double> _scale;
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _fade = CurvedAnimation(
      parent: _ctrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.45),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    widget.registerDismiss(_closeNow);
    _ctrl.forward();
    _timer = Timer(widget.duration, _animateOut);
  }

  void _closeNow() {
    _timer?.cancel();
    _closing = true;
  }

  Future<void> _animateOut() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    try {
      await _ctrl.reverse();
    } catch (_) {}
    if (mounted) {
      widget.onRemoved();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final p = context.palette;
    final isDark = p.isDark;

    final (Color accent, IconData defaultIcon) = switch (widget.type) {
      AppToastType.success => (
          isDark ? const Color(0xFF10B981) : const Color(0xFF059669),
          Icons.check_rounded,
        ),
      AppToastType.warning => (
          isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
          Icons.info_outline_rounded,
        ),
      AppToastType.error => (
          isDark ? const Color(0xFFEF4444) : const Color(0xFFDC2626),
          Icons.error_outline_rounded,
        ),
      AppToastType.info => (
          isDark ? const Color(0xFF22D3EE) : const Color(0xFF0891B2),
          Icons.auto_awesome_rounded,
        ),
    };

    final hasSubtitle =
        widget.subtitle != null && widget.subtitle!.trim().isNotEmpty;
    final radius = hasSubtitle ? 22.0 : 999.0;

    return Positioned(
      top: topInset + 10.0,
      left: 16,
      right: 16,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 372),
          child: SlideTransition(
            position: _slide,
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _animateOut,
                  onVerticalDragUpdate: (details) {
                    if (details.delta.dy < -2.5) {
                      _animateOut();
                    }
                  },
                  child: Material(
                    type: MaterialType.transparency,
                    child: CustomPaint(
                      painter: _ToastExteriorShadowPainter(
                        radius: radius,
                        isDark: isDark,
                        accent: accent,
                      ),
                      foregroundPainter: _ToastRimPainter(
                        radius: radius,
                        isDark: isDark,
                        accent: accent,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(radius),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(radius),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? [
                                        const Color(0xFF131D31)
                                            .withValues(alpha: 0.80),
                                        const Color(0xFF0B1220)
                                            .withValues(alpha: 0.68),
                                      ]
                                    : [
                                        Colors.white.withValues(alpha: 0.84),
                                        const Color(0xFFF8FAFC)
                                            .withValues(alpha: 0.72),
                                      ],
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: hasSubtitle ? 10 : 9,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: accent.withValues(
                                        alpha: isDark ? 0.18 : 0.13,
                                      ),
                                      border: Border.all(
                                        color: accent.withValues(
                                          alpha: isDark ? 0.42 : 0.30,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: Icon(
                                      widget.customIcon ?? defaultIcon,
                                      size: 15.5,
                                      color: accent,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily:
                                                AppTypography.fontFamily,
                                            fontFamilyFallback:
                                                AppTypography.fallback,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -0.22,
                                            height: 1.22,
                                            color: p.text,
                                          ),
                                        ),
                                        if (hasSubtitle) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            widget.subtitle!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                                  AppTypography.fontFamily,
                                              fontFamilyFallback:
                                                  AppTypography.fallback,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              letterSpacing: -0.12,
                                              height: 1.24,
                                              color: p.muted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastExteriorShadowPainter extends CustomPainter {
  final double radius;
  final bool isDark;
  final Color accent;

  const _ToastExteriorShadowPainter({
    required this.radius,
    required this.isDark,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final bodyPath = Path()..addRRect(rrect);

    final exteriorMask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(48))
      ..addPath(bodyPath, Offset.zero);

    canvas.save();
    canvas.clipPath(exteriorMask);

    canvas.drawPath(
      bodyPath.shift(const Offset(0, 6)),
      Paint()
        ..color = Colors.black.withValues(alpha: isDark ? 0.34 : 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    canvas.drawPath(
      bodyPath.shift(const Offset(0, 2)),
      Paint()
        ..color = accent.withValues(alpha: isDark ? 0.14 : 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ToastExteriorShadowPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent;
}

class _ToastRimPainter extends CustomPainter {
  final double radius;
  final bool isDark;
  final Color accent;

  const _ToastRimPainter({
    required this.radius,
    required this.isDark,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                Colors.white.withValues(alpha: 0.28),
                accent.withValues(alpha: 0.26),
                Colors.white.withValues(alpha: 0.08),
              ]
            : [
                Colors.white.withValues(alpha: 0.95),
                accent.withValues(alpha: 0.22),
                Colors.black.withValues(alpha: 0.07),
              ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _ToastRimPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent;
}
