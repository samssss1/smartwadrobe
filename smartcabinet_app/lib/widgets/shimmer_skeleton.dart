import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Komponen Skeleton Loading dengan kilau Shimmer kiri-ke-kanan
/// sesuai referensi video ("tampilkan kerangka dulu + shimmer kiri->kanan, nggak loncat").
class ShimmerScope extends StatefulWidget {
  final Widget child;
  const ShimmerScope({super.key, required this.child});

  @override
  State<ShimmerScope> createState() => _ShimmerScopeState();
}

class _ShimmerScopeState extends State<ShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return _ShimmerInherited(progress: 0.5, child: widget.child);
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => _ShimmerInherited(
        progress: _ctrl.value,
        child: child!,
      ),
      child: widget.child,
    );
  }
}

class _ShimmerInherited extends InheritedWidget {
  final double progress;

  const _ShimmerInherited({
    required this.progress,
    required super.child,
  });

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ShimmerInherited>()?.progress ??
      0.5;

  @override
  bool updateShouldNotify(covariant _ShimmerInherited oldWidget) =>
      oldWidget.progress != progress;
}

class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = _ShimmerInherited.of(context);

    final base = p.isDark ? const Color(0xFF162036) : const Color(0xFFE2E8F0);
    final highlight =
        p.isDark ? const Color(0xFF243454) : const Color(0xFFF8FAFC);

    final beginX = -1.5 + (t * 3.0);

    return RepaintBoundary(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: p.border),
          gradient: LinearGradient(
            begin: Alignment(beginX - 0.8, 0),
            end: Alignment(beginX + 0.8, 0),
            colors: [base, highlight, base],
            stops: const [0.1, 0.5, 0.9],
          ),
        ),
      ),
    );
  }
}

/// Kerangka Dashboard berdimensi identik dengan SensorMonitoringPanel + QuickControls
/// agar konten masuk di tempat tanpa pergeseran layout (anti-loncat).
class DashboardSkeletonView extends StatelessWidget {
  const DashboardSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header seksi Pembacaan Sensor + Badge Kondisi
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: 142, height: 18, radius: 6),
              ShimmerBox(width: 112, height: 24, radius: 100),
            ],
          ),
          const SizedBox(height: 12),

          // 2 Kartu Presisi Suhu & Kelembapan (DHT22)
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 214, radius: 24)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 214, radius: 24)),
            ],
          ),
          const SizedBox(height: 12),

          // Kartu Unggulan Penuh Gas MQ-135
          const ShimmerBox(height: 180, radius: 24),
          const SizedBox(height: 24),

          // Header Kontrol Cepat + Pill Mode
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: 118, height: 18, radius: 6),
              ShimmerBox(width: 132, height: 30, radius: 17),
            ],
          ),
          const SizedBox(height: 12),

          // Kartu Hero Lampu Pijar + 2 Kartu Bento Peltier & Kipas
          const ShimmerBox(height: 80, radius: 24),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 132, radius: 24)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 132, radius: 24)),
            ],
          ),
        ],
      ),
    );
  }
}
