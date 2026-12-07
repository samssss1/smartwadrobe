import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/dashboard_provider.dart';

enum _SensorSeverity { normal, moderate, critical }

class _SeverityStyle {
  final Color ringColor;
  final Color textColor;
  final Color bgColor;
  final IconData icon;
  final String label;

  const _SeverityStyle({
    required this.ringColor,
    required this.textColor,
    required this.bgColor,
    required this.icon,
    required this.label,
  });
}

_SeverityStyle _resolveSeverity({
  required AppPalette p,
  required _SensorSeverity severity,
  required Color baseRing,
  required Color baseTextLight,
  required String normalLabel,
  required String moderateLabel,
  required String criticalLabel,
}) {
  switch (severity) {
    case _SensorSeverity.critical:
      final txt = p.isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);
      return _SeverityStyle(
        ringColor: p.danger,
        textColor: txt,
        bgColor: p.danger.withValues(alpha: p.isDark ? 0.15 : 0.10),
        icon: Icons.error_outline_rounded,
        label: criticalLabel,
      );
    case _SensorSeverity.moderate:
      final txt = p.isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
      return _SeverityStyle(
        ringColor: p.amber,
        textColor: txt,
        bgColor: p.amber.withValues(alpha: p.isDark ? 0.15 : 0.10),
        icon: Icons.warning_amber_rounded,
        label: moderateLabel,
      );
    case _SensorSeverity.normal:
      final txt = p.isDark ? baseRing : baseTextLight;
      return _SeverityStyle(
        ringColor: baseRing,
        textColor: txt,
        bgColor: baseRing.withValues(alpha: p.isDark ? 0.13 : 0.10),
        icon: Icons.check_circle_outline_rounded,
        label: normalLabel,
      );
  }
}

/// Panel Monitoring Sensor berstandar UI/UX Pro Max (Bento Grid + Ambient Glass):
/// - Tanpa indikator Live API yang memenuhi header
/// - 2 Kartu Presisi di atas: Suhu (DHT22) & Kelembapan (DHT22)
/// - 1 Kartu Unggulan penuh di bawah: Gas & Kualitas Udara (MQ-135) dalam nilai mentah ADC (0–4095)
class SensorMonitoringPanel extends StatelessWidget {
  final DashboardProvider dash;
  final ValueChanged<String> onOpenHistory;
  final VoidCallback onOpenSettings;

  const SensorMonitoringPanel({
    super.key,
    required this.dash,
    required this.onOpenHistory,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final data = dash.sensor;

    final temp = data?.temperature;
    final hum = data?.humidity;
    final gas = data?.airQuality;

    final tempLimit = dash.thresholds.temperature.toDouble();
    final humLimit = dash.thresholds.humidity.toDouble();
    final gasLimit = dash.thresholds.airQuality.toDouble();
    final gasCleanCeiling =
        (((gasLimit * 0.55) / 50).round() * 50).clamp(100, 4000).toDouble();

    final tempSev = temp == null
        ? _SensorSeverity.normal
        : (temp > tempLimit
            ? _SensorSeverity.critical
            : (temp >= tempLimit - 2
                ? _SensorSeverity.moderate
                : _SensorSeverity.normal));

    final humSev = hum == null
        ? _SensorSeverity.normal
        : (hum > humLimit
            ? _SensorSeverity.critical
            : (hum >= humLimit - 5
                ? _SensorSeverity.moderate
                : _SensorSeverity.normal));

    final gasSev = gas == null
        ? _SensorSeverity.normal
        : (gas > gasLimit
            ? _SensorSeverity.critical
            : (gas >= gasCleanCeiling
                ? _SensorSeverity.moderate
                : _SensorSeverity.normal));

    final breachCount = [tempSev, humSev, gasSev]
        .where((e) => e == _SensorSeverity.critical)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Header Seksi Bersih + Lencana Kesehatan Kabinet Ringkas (tanpa Live API)
        Row(
          children: [
            Expanded(
              child: Text(
                s.sensorReadings,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: p.text,
                ),
              ),
            ),
            _CompactHealthBadge(
              hasData: data != null,
              breachCount: breachCount,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 2. Bento Baris Atas (1x1 + 1x1): Suhu (DHT22) & Kelembapan (DHT22)
        Row(
          children: [
            Expanded(
              child: _PrecisionMetricCard(
                title: s.temperature,
                hardwareTag: 'DHT22',
                icon: Icons.thermostat_rounded,
                valueText: temp == null ? '--' : temp.toStringAsFixed(1),
                unit: '°C',
                delta: dash.tempDelta,
                deltaDecimals: 1,
                progress: temp == null ? 0 : ((temp - 10) / 35).clamp(0.0, 1.0),
                thresholdProgress: ((tempLimit - 10) / 35).clamp(0.05, 0.95),
                limitText: '≤ ${dash.thresholds.temperature}°C',
                series: dash.tempSeries,
                thresholdValue: tempLimit,
                style: _resolveSeverity(
                  p: p,
                  severity: tempSev,
                  baseRing: const Color(0xFF22D3EE),
                  baseTextLight: const Color(0xFF0E7490),
                  normalLabel: s.inRange,
                  moderateLabel: s.moderate,
                  criticalLabel: s.highAlert,
                ),
                onTap: () => _showSensorInspector(
                  context: context,
                  sensorKey: 'temperature',
                  title: s.temperature,
                  hardware: 'DHT22 Digital Temp',
                  icon: Icons.thermostat_rounded,
                  currentValue: temp,
                  unit: '°C',
                  decimals: 1,
                  limitText: '≤ ${dash.thresholds.temperature}°C',
                  threshold: tempLimit,
                  series: dash.tempSeries,
                  actuatorName: s.peltierName,
                  actuatorActive: dash.controls.peltier,
                  accentColor: const Color(0xFF22D3EE),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PrecisionMetricCard(
                title: s.humidity,
                hardwareTag: 'DHT22',
                icon: Icons.water_drop_outlined,
                valueText: hum == null ? '--' : hum.toStringAsFixed(0),
                unit: '%',
                delta: dash.humDelta,
                deltaDecimals: 0,
                progress: hum == null ? 0 : (hum / 100).clamp(0.0, 1.0),
                thresholdProgress: (humLimit / 100).clamp(0.05, 0.95),
                limitText: '≤ ${dash.thresholds.humidity}%',
                series: dash.humSeries,
                thresholdValue: humLimit,
                style: _resolveSeverity(
                  p: p,
                  severity: humSev,
                  baseRing: const Color(0xFF34D399),
                  baseTextLight: const Color(0xFF047857),
                  normalLabel: s.inRange,
                  moderateLabel: s.moderate,
                  criticalLabel: s.highAlert,
                ),
                onTap: () => _showSensorInspector(
                  context: context,
                  sensorKey: 'humidity',
                  title: s.humidity,
                  hardware: 'DHT22 Capacitive RH',
                  icon: Icons.water_drop_outlined,
                  currentValue: hum,
                  unit: '%',
                  decimals: 0,
                  limitText: '≤ ${dash.thresholds.humidity}%',
                  threshold: humLimit,
                  series: dash.humSeries,
                  actuatorName: s.fanName,
                  actuatorActive: dash.controls.fan,
                  accentColor: const Color(0xFF34D399),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 3. Bento Baris Bawah Penuh (2x1): Gas & Kualitas Udara MQ-135 (ADC 12-bit)
        _Mq135FeaturedCard(
          gasValue: gas,
          gasLimit: gasLimit,
          gasCleanCeiling: gasCleanCeiling,
          gasDelta: dash.gasDelta,
          series: dash.gasSeries,
          style: _resolveSeverity(
            p: p,
            severity: gasSev,
            baseRing: const Color(0xFF38BDF8),
            baseTextLight: const Color(0xFF0369A1),
            normalLabel: s.cleanAir,
            moderateLabel: s.moderate,
            criticalLabel: s.poorAir,
          ),
          onTap: () => _showSensorInspector(
            context: context,
            sensorKey: 'air_quality',
            title: s.mq135Title,
            hardware: 'MQ-135 Analog Output (12-bit ADC · 0–4095)',
            icon: Icons.air_rounded,
            currentValue: gas,
            unit: ' ADC',
            decimals: 0,
            limitText: '≤ ${dash.thresholds.airQuality} ADC',
            threshold: gasLimit,
            series: dash.gasSeries,
            actuatorName: s.fanName,
            actuatorActive: dash.controls.fan,
            accentColor: const Color(0xFF38BDF8),
          ),
        ),
      ],
    );
  }

  void _showSensorInspector({
    required BuildContext context,
    required String sensorKey,
    required String title,
    required String hardware,
    required IconData icon,
    required double? currentValue,
    required String unit,
    required int decimals,
    required String limitText,
    required double threshold,
    required List<double> series,
    required String actuatorName,
    required bool actuatorActive,
    required Color accentColor,
  }) {
    final p = context.palette;
    final s = S.read(context);

    double? avg;
    double? peak;
    if (series.isNotEmpty) {
      avg = series.reduce((a, b) => a + b) / series.length;
      peak = series.reduce(math.max);
    }

    String fmt(double? v) =>
        v == null ? '--' : '${v.toStringAsFixed(decimals)}$unit';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.52),
      isScrollControlled: true,
      builder: (sheetCtx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: p.border),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.muted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, color: accentColor, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: p.text,
                              ),
                            ),
                            Text(
                              hardware,
                              style: TextStyle(fontSize: 12, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        fmt(currentValue),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: p.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 92,
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    decoration: BoxDecoration(
                      color: p.inputBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border),
                    ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _MiniSparklinePainter(
                          values: series,
                          color: accentColor,
                          threshold: threshold,
                          showThresholdLine: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _InspectorStatTile(
                          label: s.sessionAvg,
                          value: fmt(avg),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InspectorStatTile(
                          label: s.sessionPeak,
                          value: fmt(peak),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _InspectorStatTile(
                          label: s.t('Ambang Aktif', 'Active Limit'),
                          value: limitText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: p.inputBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 18,
                          color: actuatorActive ? p.cyan : p.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${s.linkedActuator}: $actuatorName',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: p.text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (actuatorActive ? p.green : p.muted)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            actuatorActive ? s.activeState : s.standbyState,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: actuatorActive ? p.green : p.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              onOpenSettings();
                            },
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: Text(
                              s.editThresholdBtn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: p.text,
                              side: BorderSide(color: p.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              onOpenHistory(sensorKey);
                            },
                            icon:
                                const Icon(Icons.show_chart_rounded, size: 18),
                            label: Text(
                              s.openFullHistory,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.cyan,
                              foregroundColor: p.onCyan,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _CompactHealthBadge extends StatelessWidget {
  final bool hasData;
  final int breachCount;

  const _CompactHealthBadge({
    required this.hasData,
    required this.breachCount,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);

    final isAlert = breachCount > 0;
    final color = !hasData ? p.muted : (isAlert ? p.danger : p.green);
    final textColor = !hasData
        ? p.muted
        : (isAlert
            ? (p.isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C))
            : (p.isDark ? const Color(0xFF34D399) : const Color(0xFF047857)));

    final text = !hasData
        ? s.t('Menyinkronkan', 'Syncing')
        : (isAlert
            ? s.t('$breachCount melewati batas', '$breachCount above limit')
            : s.t('Kondisi Optimal', 'Optimal Condition'));

    return Semantics(
      liveRegion: true,
      label: text,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: p.isDark ? 0.13 : 0.10),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                !hasData
                    ? Icons.sync_rounded
                    : (isAlert
                        ? Icons.warning_amber_rounded
                        : Icons.verified_rounded),
                size: 13,
                color: textColor,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              text,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu presisi Bento 1x1 untuk Suhu (DHT22) dan Kelembapan (DHT22) dengan Ambient Glow.
class _PrecisionMetricCard extends StatelessWidget {
  final String title;
  final String hardwareTag;
  final IconData icon;
  final String valueText;
  final String unit;
  final double delta;
  final int deltaDecimals;
  final double progress;
  final double thresholdProgress;
  final String limitText;
  final List<double> series;
  final double thresholdValue;
  final _SeverityStyle style;
  final VoidCallback onTap;

  const _PrecisionMetricCard({
    required this.title,
    required this.hardwareTag,
    required this.icon,
    required this.valueText,
    required this.unit,
    required this.delta,
    required this.deltaDecimals,
    required this.progress,
    required this.thresholdProgress,
    required this.limitText,
    required this.series,
    required this.thresholdValue,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: '$title $hardwareTag: $valueText$unit, ${style.label}, $limitText',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.22 : 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: style.ringColor == p.danger
                  ? p.danger.withValues(alpha: 0.55)
                  : p.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Pendaran cahaya lembut (Ambient Glow) di sudut kanan atas
                Positioned(
                  right: -28,
                  top: -28,
                  width: 96,
                  height: 96,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            style.ringColor
                                .withValues(alpha: p.isDark ? 0.16 : 0.12),
                            style.ringColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Kartu: Lingkaran ikon kecil + Nama + Tag Hardware
                      Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: style.bgColor,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: ExcludeSemantics(
                              child: Icon(
                                icon,
                                size: 15,
                                color: style.ringColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  hardwareTag,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Tengah: Busur 270° Presisi
                      Center(
                        child: SizedBox(
                          width: 104,
                          height: 92,
                          child: RepaintBoundary(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: progress),
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 340),
                              curve: Curves.easeOutCubic,
                              builder: (context, animValue, child) =>
                                  CustomPaint(
                                painter: _PrecisionArcPainter(
                                  progress: animValue,
                                  thresholdProgress: thresholdProgress,
                                  activeColor: style.ringColor,
                                  trackColor: p.track,
                                  markerColor: p.text.withValues(alpha: 0.72),
                                ),
                                child: child,
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: valueText,
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                                color: p.text,
                                              ),
                                            ),
                                            TextSpan(
                                              text: unit,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: p.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      _DeltaText(
                                        delta: delta,
                                        decimals: deltaDecimals,
                                        unit: unit,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Grafik Sparkline Halus
                      SizedBox(
                        height: 24,
                        width: double.infinity,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _MiniSparklinePainter(
                              values: series,
                              color: style.ringColor,
                              threshold: thresholdValue,
                              showThresholdLine: false,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Footer: Status Berikon + Batas Ambang
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: _SemanticStatusPill(style: style),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            limitText,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu Bento 2x1 Penuh untuk Gas & Kualitas Udara MQ-135 (tanpa teks Buzzer).
class _Mq135FeaturedCard extends StatelessWidget {
  final double? gasValue;
  final double gasLimit;
  final double gasCleanCeiling;
  final double gasDelta;
  final List<double> series;
  final _SeverityStyle style;
  final VoidCallback onTap;

  const _Mq135FeaturedCard({
    required this.gasValue,
    required this.gasLimit,
    required this.gasCleanCeiling,
    required this.gasDelta,
    required this.series,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // Skala penuh ADC 12-bit ESP32 (0 - 4095)
    const maxScale = 4095.0;
    final progress =
        gasValue == null ? 0.0 : (gasValue! / maxScale).clamp(0.0, 1.0);
    final thresholdProgress = (gasLimit / maxScale).clamp(0.08, 0.96);
    final valueStr = gasValue == null ? '--' : gasValue!.toStringAsFixed(0);

    return Semantics(
      button: true,
      label:
          '${s.mq135Title} MQ-135: $valueStr ADC, ${style.label}, ${s.limitLabel("${gasLimit.toInt()} ADC")}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isDark ? 0.22 : 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: style.ringColor == p.danger
                  ? p.danger.withValues(alpha: 0.55)
                  : p.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Ambient Glow di sudut kiri atas kartu MQ-135
                Positioned(
                  left: -30,
                  top: -30,
                  width: 120,
                  height: 120,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            style.ringColor
                                .withValues(alpha: p.isDark ? 0.15 : 0.10),
                            style.ringColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header MQ-135
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: style.bgColor,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: ExcludeSemantics(
                              child: Icon(
                                Icons.air_rounded,
                                size: 19,
                                color: style.ringColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        s.mq135Title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.track.withValues(
                                          alpha: p.isDark ? 0.65 : 0.85,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'MQ-135',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                          color: p.accentText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  s.mq135Compounds,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      TextStyle(fontSize: 11, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          _SemanticStatusPill(style: style),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Isi Utama: Kiri Gauge 270° + Kanan Bar 3 Zona & Sparkline
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 98,
                            height: 90,
                            child: RepaintBoundary(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: progress),
                                duration: reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 340),
                                curve: Curves.easeOutCubic,
                                builder: (context, animValue, child) =>
                                    CustomPaint(
                                  painter: _PrecisionArcPainter(
                                    progress: animValue,
                                    thresholdProgress: thresholdProgress,
                                    activeColor: style.ringColor,
                                    trackColor: p.track,
                                    markerColor:
                                        p.text.withValues(alpha: 0.72),
                                  ),
                                  child: child,
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          valueStr,
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            height: 1.05,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            color: p.text,
                                          ),
                                        ),
                                        Text(
                                          'ADC',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: p.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        _DeltaText(
                                          delta: gasDelta,
                                          decimals: 0,
                                          unit: ' ADC',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      s.t('Nilai Analog (ADC)', 'Raw Analog (ADC)'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: p.muted,
                                      ),
                                    ),
                                    Text(
                                      s.limitLabel('${gasLimit.toInt()} ADC'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: p.text,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _Mq135ZoneBulletBar(
                                  value: gasValue ?? 0,
                                  cleanCeiling: gasCleanCeiling,
                                  limit: gasLimit,
                                  maxScale: maxScale,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${s.zoneClean} <${gasCleanCeiling.toInt()}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: p.muted,
                                      ),
                                    ),
                                    Text(
                                      s.zoneModerate,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: p.muted,
                                      ),
                                    ),
                                    Text(
                                      '${s.zoneHazard} >${gasLimit.toInt()}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: p.muted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 26,
                                  width: double.infinity,
                                  child: RepaintBoundary(
                                    child: CustomPaint(
                                      painter: _MiniSparklinePainter(
                                        values: series,
                                        color: style.ringColor,
                                        threshold: gasLimit,
                                        showThresholdLine: false,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mq135ZoneBulletBar extends StatelessWidget {
  final double value;
  final double cleanCeiling;
  final double limit;
  final double maxScale;

  const _Mq135ZoneBulletBar({
    required this.value,
    required this.cleanCeiling,
    required this.limit,
    required this.maxScale,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    final cleanFrac = (cleanCeiling / maxScale).clamp(0.12, 0.55);
    final modFrac =
        ((limit - cleanCeiling).clamp(50.0, maxScale) / maxScale).clamp(0.10, 0.60);
    final hazFrac = (1.0 - cleanFrac - modFrac).clamp(0.10, 0.65);

    final pinFrac = (value / maxScale).clamp(0.0, 1.0);
    final limitFrac = (limit / maxScale).clamp(0.08, 0.96);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.centerLeft,
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 7,
                  width: w,
                  child: Row(
                    children: [
                      Expanded(
                        flex: (cleanFrac * 100).round(),
                        child: Container(
                          color:
                              p.green.withValues(alpha: p.isDark ? 0.35 : 0.30),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: (modFrac * 100).round(),
                        child: Container(
                          color:
                              p.amber.withValues(alpha: p.isDark ? 0.38 : 0.32),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        flex: (hazFrac * 100).round(),
                        child: Container(
                          color: p.danger
                              .withValues(alpha: p.isDark ? 0.38 : 0.30),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: (w * limitFrac - 1).clamp(0.0, w - 2),
                top: 1,
                bottom: 1,
                child: Container(
                  width: 2,
                  decoration: BoxDecoration(
                    color: p.text.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
              Positioned(
                left: (w * pinFrac - 5).clamp(0.0, w - 10),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: value > limit
                        ? p.danger
                        : (value >= cleanCeiling ? p.amber : p.cyan),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.card, width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SemanticStatusPill extends StatelessWidget {
  final _SeverityStyle style;
  const _SemanticStatusPill({required this.style});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: style.bgColor,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(style.icon, size: 12, color: style.textColor),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              style.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: style.textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaText extends StatelessWidget {
  final double delta;
  final int decimals;
  final String unit;

  const _DeltaText({
    required this.delta,
    required this.decimals,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final threshold = decimals == 0 ? 0.5 : 0.05;
    if (delta.abs() < threshold) {
      return Text(
        '±0$unit',
        style: TextStyle(
          fontSize: 10,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: p.muted,
        ),
      );
    }
    final up = delta > 0;
    final arrow = up ? '▲ +' : '▼ ';
    return Text(
      '$arrow${delta.toStringAsFixed(decimals)}$unit',
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: p.muted,
      ),
    );
  }
}

class _InspectorStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _InspectorStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.inputBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: p.muted),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: p.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrecisionArcPainter extends CustomPainter {
  final double progress;
  final double thresholdProgress;
  final Color activeColor;
  final Color trackColor;
  final Color markerColor;

  _PrecisionArcPainter({
    required this.progress,
    required this.thresholdProgress,
    required this.activeColor,
    required this.trackColor,
    required this.markerColor,
  });

  static const double _startAngle = 3 * math.pi / 4;
  static const double _sweepTotal = 3 * math.pi / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _startAngle, _sweepTotal, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0.005) {
      final activeSweep = _sweepTotal * clamped;
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, _startAngle, activeSweep, false, activePaint);

      final endAngle = _startAngle + activeSweep;
      final tip = Offset(
        center.dx + radius * math.cos(endAngle),
        center.dy + radius * math.sin(endAngle),
      );
      canvas.drawCircle(
        tip,
        5.5,
        Paint()..color = activeColor.withValues(alpha: 0.30),
      );
      canvas.drawCircle(tip, 3.0, Paint()..color = Colors.white);
    }

    final tAngle =
        _startAngle + (_sweepTotal * thresholdProgress.clamp(0.0, 1.0));
    final inner = Offset(
      center.dx + (radius - 5.5) * math.cos(tAngle),
      center.dy + (radius - 5.5) * math.sin(tAngle),
    );
    final outer = Offset(
      center.dx + (radius + 5.5) * math.cos(tAngle),
      center.dy + (radius + 5.5) * math.sin(tAngle),
    );
    final tickPaint = Paint()
      ..color = markerColor
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(inner, outer, tickPaint);
  }

  @override
  bool shouldRepaint(covariant _PrecisionArcPainter old) =>
      old.progress != progress ||
      old.thresholdProgress != thresholdProgress ||
      old.activeColor != activeColor ||
      old.trackColor != trackColor;
}

class _MiniSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final double threshold;
  final bool showThresholdLine;

  _MiniSparklinePainter({
    required this.values,
    required this.color,
    required this.threshold,
    required this.showThresholdLine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if (showThresholdLine) {
      minV = math.min(minV, threshold * 0.9);
      maxV = math.max(maxV, threshold * 1.05);
    }
    if ((maxV - minV).abs() < 0.5) {
      minV -= 1.0;
      maxV += 1.0;
    }

    double yOf(double v) {
      final norm = ((v - minV) / (maxV - minV)).clamp(0.0, 1.0);
      return size.height - 3 - norm * (size.height - 6);
    }

    if (showThresholdLine) {
      final ty = yOf(threshold);
      final dashPaint = Paint()
        ..color = const Color(0xFFF43F5E).withValues(alpha: 0.55)
        ..strokeWidth = 1.1;
      for (double x = 0; x < size.width; x += 8) {
        canvas.drawLine(
          Offset(x, ty),
          Offset(math.min(x + 4, size.width), ty),
          dashPaint,
        );
      }
    }

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      pts.add(Offset(x, yOf(values[i])));
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.26),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    canvas.drawCircle(pts.last, 2.8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _MiniSparklinePainter old) =>
      old.values != values ||
      old.color != color ||
      old.threshold != threshold;
}
