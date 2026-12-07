import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar.dart';
import '../widgets/liquid_glass_header.dart';
import '../widgets/sensor_monitoring_panel.dart';
import '../widgets/shimmer_skeleton.dart';
import 'home_shell.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardProvider _dash;

  @override
  void initState() {
    super.initState();
    _dash = context.read<DashboardProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _dash.start());
  }

  @override
  void dispose() {
    _dash.stop();
    super.dispose();
  }

  Future<void> _showAlerts(DashboardProvider dash) async {
    await dash.refreshThresholds();
    if (!mounted) return;
    final items = dash.alerts;
    final p = context.palette;
    final s = S.read(context);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      barrierColor: Colors.black.withValues(alpha: 0.50),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: p.border),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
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
              Text(
                s.notifications,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      s.t(
                        'Tidak ada peringatan. Semua sensor dalam batas aman.',
                        'No active alerts. All sensors are within safe range.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted),
                    ),
                  ),
                )
              else
                for (final a in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: p.danger,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: p.text,
                                ),
                              ),
                              Text(
                                a.detail,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final dash = context.watch<DashboardProvider>();
    final p = context.palette;
    final s = S.of(context);
    final firstName = (user?.name ?? 'User').trim().split(' ').first;
    final isInitialLoading = dash.sensor == null && dash.error == null;

    return LiquidGlassPageLayout(
      headerBaseHeight: 74.0,
      header: LiquidGlassHeader(
        eyebrow: '${s.greeting(DateTime.now().hour)}, $firstName',
        title: s.wardrobeTitle,
        actions: [
          LiquidGlassIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: s.notifications,
            showDot: dash.alerts.isNotEmpty,
            onTap: () => _showAlerts(dash),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: s.navProfile,
            child: InkWell(
              onTap: () => HomeShell.selectTab(context, 4),
              borderRadius: BorderRadius.circular(14),
              child: Avatar(
                name: user?.name ?? '',
                url: user?.avatarUrl,
                size: 38,
                radius: 13,
              ),
            ),
          ),
        ],
      ),
      builder: (context, topPad) => ListView(
        padding: EdgeInsets.fromLTRB(20, topPad, 20, 124),
        children: [
          if (dash.error != null && !dash.connected) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.danger.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 17,
                    color: p.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dash.error!,
                      style: TextStyle(color: p.danger, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: isInitialLoading
                ? const DashboardSkeletonView(key: ValueKey('skeleton'))
                : Column(
                    key: const ValueKey('live_content'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SensorMonitoringPanel(
                        dash: dash,
                        onOpenHistory: (sensorKey) =>
                            HomeShell.openHistoryForSensor(context, sensorKey),
                        onOpenSettings: () => HomeShell.selectTab(context, 2),
                      ),
                      const SizedBox(height: 24),

                      // Header Kontrol Cepat + Segmented Mode Pill (Manual | Otomatis)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.quickControls,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: p.text,
                              ),
                            ),
                          ),
                          _SegmentedModePill(
                            auto: dash.controls.auto,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              dash.setMode(v);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Bento Smart Home Controls (3 Perangkat Inti — Tanpa Buzzer)
                      _controlsBento(p, s, dash),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _controlsBento(AppPalette p, S s, DashboardProvider dash) {
    final c = dash.controls;
    return Column(
      children: [
        // 1. Kartu Hero Penuh (2x1): Lampu Pijar (Ikut Otomatis saat suhu dingin / pintu dibuka)
        _HeroDeviceTile(
          icon: Icons.wb_incandescent_outlined,
          activeIcon: Icons.wb_incandescent_rounded,
          name: s.lampName,
          subtitleOn: s.t(
            'Menghangatkan kabinet / Pintu terbuka',
            'Warming cabinet / Door opened',
          ),
          subtitleAutoStandby: s.t(
            'Aktif otomatis saat suhu dingin / pintu dibuka',
            'Auto-activates when cold or door opens',
          ),
          subtitleOff: s.t(
            'Mode manual • Ketuk untuk menyalakan',
            'Manual mode • Tap to turn on',
          ),
          accent: const Color(0xFFFBBF24),
          accentTextLight: const Color(0xFFB45309),
          active: c.lamp,
          lockedByAuto: c.isLocked('lamp'),
          onChanged: (v) {
            HapticFeedback.lightImpact();
            dash.toggle('lamp', v);
          },
        ),
        const SizedBox(height: 12),

        // 2. Bento 2 Kolom Simetris (1x1 + 1x1): Pendingin Peltier & Kipas Pembuangan
        Row(
          children: [
            Expanded(
              child: _SmartBentoTile(
                icon: Icons.ac_unit_rounded,
                name: s.peltierName,
                roleTag: s.temperature,
                activeLabel: s.coolingState,
                accent: const Color(0xFF22D3EE),
                accentTextLight: const Color(0xFF0E7490),
                active: c.peltier,
                lockedByAuto: c.isLocked('peltier'),
                onChanged: (v) {
                  HapticFeedback.lightImpact();
                  dash.toggle('peltier', v);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SmartBentoTile(
                icon: Icons.cyclone_rounded,
                name: s.fanName,
                roleTag: s.humidity,
                activeLabel: s.ventilatingState,
                accent: const Color(0xFF34D399),
                accentTextLight: const Color(0xFF047857),
                active: c.fan,
                lockedByAuto: c.isLocked('fan'),
                onChanged: (v) {
                  HapticFeedback.lightImpact();
                  dash.toggle('fan', v);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Pemilih kapsul 2 segmen: Manual | Otomatis.
class _SegmentedModePill extends StatelessWidget {
  final bool auto;
  final ValueChanged<bool> onChanged;

  const _SegmentedModePill({
    required this.auto,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);

    Widget seg(String label, bool selected, VoidCallback onTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? p.cyan : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? p.onCyan : p.muted,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: p.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          seg(s.t('Manual', 'Manual'), !auto, () => onChanged(false)),
          seg(s.t('Otomatis', 'Auto'), auto, () => onChanged(true)),
        ],
      ),
    );
  }
}

/// Kartu Hero Penuh 2x1 bergaya Apple HomeKit untuk Lampu Pijar.
class _HeroDeviceTile extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String name;
  final String subtitleOn;
  final String subtitleAutoStandby;
  final String subtitleOff;
  final Color accent;
  final Color accentTextLight;
  final bool active;
  final bool lockedByAuto;
  final ValueChanged<bool> onChanged;

  const _HeroDeviceTile({
    required this.icon,
    required this.activeIcon,
    required this.name,
    required this.subtitleOn,
    required this.subtitleAutoStandby,
    required this.subtitleOff,
    required this.accent,
    required this.accentTextLight,
    required this.active,
    required this.lockedByAuto,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final activeText = p.isDark ? accent : accentTextLight;

    return Semantics(
      button: true,
      toggled: active,
      enabled: !lockedByAuto,
      label: name,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: active
                  ? accent.withValues(alpha: p.isDark ? 0.16 : 0.12)
                  : Colors.black.withValues(alpha: p.isDark ? 0.22 : 0.04),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: active ? accent.withValues(alpha: 0.50) : p.border,
              width: active ? 1.2 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: lockedByAuto
                ? () => AppToast.info(
                      context,
                      s.t('Mode Otomatis Aktif', 'Auto Mode Active'),
                      subtitle: s.t(
                        'Pindah ke tab Manual untuk mengontrol sendiri',
                        'Switch to Manual tab to control directly',
                      ),
                      icon: Icons.hdr_auto_rounded,
                    )
                : () => onChanged(!active),
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                if (active)
                  Positioned(
                    left: -24,
                    top: -24,
                    width: 120,
                    height: 120,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accent.withValues(alpha: p.isDark ? 0.24 : 0.18),
                              accent.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: active
                              ? accent.withValues(alpha: p.isDark ? 0.20 : 0.16)
                              : p.track.withValues(alpha: p.isDark ? 0.55 : 0.75),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: active
                                ? accent.withValues(alpha: 0.45)
                                : p.border,
                          ),
                        ),
                        child: ExcludeSemantics(
                          child: Icon(
                            active ? activeIcon : icon,
                            size: 24,
                            color: active ? activeText : p.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: p.text,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? accent.withValues(alpha: 0.16)
                                        : p.track.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    active
                                        ? s.onUpper
                                        : (lockedByAuto
                                            ? s.standbyState
                                            : s.offUpper),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: active ? activeText : p.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                if (lockedByAuto) ...[
                                  Icon(
                                    Icons.hdr_auto_rounded,
                                    size: 13,
                                    color: p.accentText,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    active
                                        ? subtitleOn
                                        : (lockedByAuto
                                            ? subtitleAutoStandby
                                            : subtitleOff),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: active ? activeText : p.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Opacity(
                        opacity: lockedByAuto ? 0.55 : 1.0,
                        child: FigmaSwitch(
                          value: active,
                          enabled: !lockedByAuto,
                          activeColor: accent,
                          onChanged: onChanged,
                        ),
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

/// Kartu Bento 1x1 untuk Pendingin Peltier & Kipas Pembuangan.
class _SmartBentoTile extends StatelessWidget {
  final IconData icon;
  final String name;
  final String roleTag;
  final String activeLabel;
  final Color accent;
  final Color accentTextLight;
  final bool active;
  final bool lockedByAuto;
  final ValueChanged<bool> onChanged;

  const _SmartBentoTile({
    required this.icon,
    required this.name,
    required this.roleTag,
    required this.activeLabel,
    required this.accent,
    required this.accentTextLight,
    required this.active,
    required this.lockedByAuto,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final activeText = p.isDark ? accent : accentTextLight;

    return Semantics(
      button: true,
      toggled: active,
      enabled: !lockedByAuto,
      label: name,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: active
                  ? accent.withValues(alpha: p.isDark ? 0.14 : 0.10)
                  : Colors.black.withValues(alpha: p.isDark ? 0.22 : 0.04),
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
              color: active ? accent.withValues(alpha: 0.48) : p.border,
              width: active ? 1.2 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: lockedByAuto
                ? () => AppToast.info(
                      context,
                      s.t('Mode Otomatis Aktif', 'Auto Mode Active'),
                      subtitle: s.t(
                        'Pindah ke tab Manual untuk mengontrol sendiri',
                        'Switch to Manual tab to control directly',
                      ),
                      icon: Icons.hdr_auto_rounded,
                    )
                : () => onChanged(!active),
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                if (active)
                  Positioned(
                    right: -24,
                    top: -24,
                    width: 92,
                    height: 92,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accent.withValues(alpha: p.isDark ? 0.20 : 0.15),
                              accent.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Baris atas: Lingkaran Ikon + Saklar / Lencana Otomatis
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: active
                                  ? accent.withValues(
                                      alpha: p.isDark ? 0.20 : 0.15,
                                    )
                                  : p.track.withValues(
                                      alpha: p.isDark ? 0.55 : 0.75,
                                    ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active
                                    ? accent.withValues(alpha: 0.42)
                                    : p.border,
                              ),
                            ),
                            child: ExcludeSemantics(
                              child: Icon(
                                icon,
                                size: 21,
                                color: active ? activeText : p.muted,
                              ),
                            ),
                          ),
                          Opacity(
                            opacity: lockedByAuto ? 0.55 : 1.0,
                            child: FigmaSwitch(
                              value: active,
                              enabled: !lockedByAuto,
                              activeColor: accent,
                              onChanged: onChanged,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Nama perangkat
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Status bawah + indikator Otomatis jika terkunci
                      Row(
                        children: [
                          if (lockedByAuto) ...[
                            Icon(
                              Icons.hdr_auto_rounded,
                              size: 13,
                              color: p.accentText,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              active
                                  ? activeLabel
                                  : (lockedByAuto ? s.standbyState : s.offState),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: active ? activeText : p.muted,
                              ),
                            ),
                          ),
                          Text(
                            roleTag,
                            style: TextStyle(
                              fontSize: 10,
                              color: p.muted.withValues(alpha: 0.8),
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

/// Saklar kapsul 44x26 sesuai desain Figma (mendukung warna aksen kustom).
class FigmaSwitch extends StatelessWidget {
  final bool value;
  final bool enabled;
  final Color? activeColor;
  final ValueChanged<bool> onChanged;

  const FigmaSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final onBg = activeColor ?? p.cyan;

    return GestureDetector(
      onTap: enabled ? () => onChanged(!value) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: value
              ? onBg
              : (p.isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
