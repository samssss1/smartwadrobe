import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/cabinet_view.dart';
import '../widgets/liquid_glass_header.dart';
import '../widgets/pro_lock.dart';

class ThreeDScreen extends StatefulWidget {
  const ThreeDScreen({super.key});

  @override
  State<ThreeDScreen> createState() => _ThreeDScreenState();
}

class _ThreeDScreenState extends State<ThreeDScreen> {
  int _resetSeed = 0;

  @override
  Widget build(BuildContext context) {
    final locked = isProLocked(context);
    final s = S.of(context);
    return LiquidGlassPageLayout(
      headerBaseHeight: 70.0,
      header: LiquidGlassHeader(
        title: s.nav3d,
        subtitle: s.view3dSubtitle,
        actions: [
          LiquidGlassIconButton(
            icon: Icons.threed_rotation_rounded,
            tooltip: s.view360,
            onTap: () => setState(() => _resetSeed++),
          ),
        ],
      ),
      builder: (context, topPad) => ProLock(
        locked: locked,
        message: s.t(
          'Akses Tampilan 3D Digital Twin tersedia untuk Anggota Pro.',
          '3D Digital Twin access is available for Pro members.',
        ),
        child: _Body(topPad: topPad, resetSeed: _resetSeed),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  final double topPad;
  final int resetSeed;

  const _Body({required this.topPad, required this.resetSeed});

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  bool _lockScroll = false;

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final p = context.palette;
    final s = S.of(context);
    final sensor = dash.sensor;
    final c = dash.controls;

    return ListView(
      physics: _lockScroll ? const NeverScrollableScrollPhysics() : null,
      padding: EdgeInsets.fromLTRB(20, widget.topPad, 20, 124),
      children: [
        // Kartu Digital Twin 360° sesuai layar Figma 06 · 3D View
        Listener(
          onPointerDown: (_) => setState(() => _lockScroll = true),
          onPointerUp: (_) => setState(() => _lockScroll = false),
          onPointerCancel: (_) => setState(() => _lockScroll = false),
          child: Container(
            height: 416,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.inputBg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: p.border),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CabinetView(
                    key: ValueKey(widget.resetSeed),
                    lamp: c.lamp,
                    peltier: c.peltier,
                    fan: c.fan,
                  ),
                ),
                // Metadata atas
                Row(
                  children: [
                    Text(
                      s.cabinet01,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                        color: p.muted,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.circle,
                      size: 6,
                      color: dash.connected ? p.green : p.danger,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dash.connected ? s.synced : s.disconnected,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: dash.connected ? p.green : p.danger,
                      ),
                    ),
                  ],
                ),
                // Anotasi sekeliling lemari sesuai Figma
                Align(
                  alignment: const Alignment(-0.95, -0.68),
                  child: _AnnotationLabel(
                    text: sensor == null
                        ? '${s.temperature} --'
                        : '${s.temperature} ${sensor.temperature.toStringAsFixed(1)}°C',
                    color: p.accentText,
                  ),
                ),
                Align(
                  alignment: const Alignment(0.95, -0.62),
                  child: _AnnotationLabel(
                    text:
                        '${s.t('Kipas', 'Fan')} ${c.fan ? s.onUpper : s.offUpper}',
                    color: c.fan ? p.accentText : p.text,
                  ),
                ),
                Align(
                  alignment: const Alignment(-0.95, -0.06),
                  child: _AnnotationLabel(
                    text: sensor == null
                        ? '${s.humidity} --'
                        : '${s.humidity} ${sensor.humidity.toStringAsFixed(0)}%',
                    color: p.text,
                  ),
                ),
                Align(
                  alignment: const Alignment(0.95, 0.08),
                  child: _AnnotationLabel(
                    text:
                        'Peltier ${c.peltier ? s.onUpper : s.offUpper}',
                    color: c.peltier ? p.accentText : p.muted,
                  ),
                ),
                Align(
                  alignment: const Alignment(-0.92, 0.58),
                  child: _AnnotationLabel(
                    text: sensor == null
                        ? 'Gas -- ADC'
                        : 'Gas ${sensor.airQuality.toStringAsFixed(0)} ADC',
                    color: p.text,
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.pan_tool_alt_outlined,
                          size: 15, color: p.muted),
                      const SizedBox(width: 6),
                      Text(
                        s.view360,
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _thermalAndActuatorsCard(p, s, dash),
      ],
    );
  }

  Widget _thermalAndActuatorsCard(
    AppPalette p,
    S s,
    DashboardProvider dash,
  ) {
    final temp = dash.sensor?.temperature;
    const lo = 18.0, hi = 40.0;
    final frac =
        temp == null ? 0.35 : ((temp - lo) / (hi - lo)).clamp(0.0, 1.0);
    final inRange = temp == null || temp <= dash.thresholds.temperature;
    final c = dash.controls;

    Widget actuatorItem({
      required IconData icon,
      required String label,
      required bool active,
      required bool locked,
      required VoidCallback onTap,
    }) {
      final color = active ? p.accentText : p.muted;
      return InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              Text(
                active ? s.onUpper : s.offUpper,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.inputBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.interiorHeatmap,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
              ),
              Icon(
                Icons.circle,
                size: 5,
                color: inRange ? p.green : p.danger,
              ),
              const SizedBox(width: 6),
              Text(
                temp == null
                    ? '--'
                    : '${temp.toStringAsFixed(1)}°C · ${inRange ? s.inRange : s.highAlert}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: inRange ? p.green : p.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, box) {
            return SizedBox(
              height: 16,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 4,
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF22D3EE),
                            Color(0xFF34D399),
                            Color(0xFFFBBF24),
                            Color(0xFFF43F5E),
                          ],
                          stops: [0.0, 0.35, 0.70, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: frac * (box.maxWidth - 4),
                    top: 1,
                    child: Container(
                      width: 3.5,
                      height: 14,
                      decoration: BoxDecoration(
                        color: p.text,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(s.cool18, style: TextStyle(fontSize: 12, color: p.muted)),
              const Spacer(),
              Text(s.hot40, style: TextStyle(fontSize: 12, color: p.muted)),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: p.track, height: 1),
          const SizedBox(height: 10),
          // Baris status & toggle aktuator sesuai Figma
          actuatorItem(
            icon: Icons.lightbulb_outline_rounded,
            label: s.lampName,
            active: c.lamp,
            locked: c.isLocked('lamp'),
            onTap: () => dash.toggle('lamp', !c.lamp),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: actuatorItem(
                  icon: Icons.ac_unit_rounded,
                  label: 'Peltier',
                  active: c.peltier,
                  locked: c.isLocked('peltier'),
                  onTap: () => dash.toggle('peltier', !c.peltier),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: actuatorItem(
                  icon: Icons.cyclone_rounded,
                  label: s.t('Kipas', 'Fan'),
                  active: c.fan,
                  locked: c.isLocked('fan'),
                  onTap: () => dash.toggle('fan', !c.fan),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          actuatorItem(
            icon: Icons.volume_up_outlined,
            label: s.buzzerName,
            active: c.buzzer,
            locked: c.isLocked('buzzer'),
            onTap: () => dash.toggle('buzzer', !c.buzzer),
          ),
        ],
      ),
    );
  }
}

class _AnnotationLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _AnnotationLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: p.card.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }
}
