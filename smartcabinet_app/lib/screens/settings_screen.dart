import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/settings_model.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/preferences_provider.dart';
import '../services/api_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/gradient_button.dart';
import '../widgets/liquid_glass_header.dart';
import 'dashboard_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _api = ApiService();
  SettingsModel _v = SettingsModel.defaults;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _v = await _api.settings(token);
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;
    final s = S.read(context);
    setState(() => _saving = true);
    String? errMsg;
    try {
      _v = await _api.saveSettings(token, _v);
      if (mounted) context.read<DashboardProvider>().publishConfig(_v);
    } on ApiException catch (e) {
      errMsg = e.message;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (errMsg != null) {
      AppToast.error(context, errMsg);
    } else {
      AppToast.success(
        context,
        s.t('Konfigurasi Tersimpan', 'Configuration Saved'),
        subtitle: s.t(
          'Ambang batas otomatis telah diperbarui',
          'Automated thresholds updated',
        ),
      );
    }
  }

  void _reset() {
    final s = S.read(context);
    setState(() => _v = SettingsModel.defaults);
    AppToast.info(
      context,
      s.t('Dikembalikan ke Default', 'Restored to Default'),
      subtitle: s.t(
        'Tekan Simpan Konfigurasi untuk menerapkan',
        'Tap Save Configuration to apply',
      ),
      icon: Icons.restart_alt_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final dash = context.watch<DashboardProvider>();
    final prefs = context.watch<PreferencesProvider>();

    return LiquidGlassPageLayout(
      headerBaseHeight: 70.0,
      header: LiquidGlassHeader(
        title: s.navSettings,
        subtitle: s.settingsSubtitle,
        actions: [
          LiquidGlassIconButton(
            icon: Icons.tune_rounded,
            tooltip: s.navSettings,
            onTap: _load,
          ),
        ],
      ),
      builder: (context, topPad) => _loading
          ? Center(child: CircularProgressIndicator(color: p.cyan))
          : ListView(
              padding: EdgeInsets.fromLTRB(20, topPad, 20, 124),
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.danger.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: p.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(color: p.danger, fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(s.t('Coba lagi', 'Retry')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _RuleCard(
                  icon: Icons.thermostat_rounded,
                  iconColor: p.cyan,
                  title: s.tempRule,
                  desc: s.tempRuleDesc(_v.temperature),
                  value: _v.temperature,
                  min: 15,
                  max: 45,
                  step: 1,
                  unit: '°C',
                  onChanged: (n) =>
                      setState(() => _v = _v.copyWith(temperature: n)),
                ),
                const SizedBox(height: 16),
                _RuleCard(
                  icon: Icons.water_drop_outlined,
                  iconColor: p.green,
                  title: s.humRule,
                  desc: s.humRuleDesc(_v.humidity),
                  value: _v.humidity,
                  min: 30,
                  max: 90,
                  step: 1,
                  unit: '%',
                  onChanged: (n) =>
                      setState(() => _v = _v.copyWith(humidity: n)),
                ),
                const SizedBox(height: 16),
                _RuleCard(
                  icon: Icons.air_rounded,
                  iconColor: p.amber,
                  title: s.airRule,
                  desc: s.airRuleDesc(_v.airQuality),
                  value: _v.airQuality,
                  min: 150,
                  max: 4095,
                  step: 15,
                  unit: ' ADC',
                  onChanged: (n) =>
                      setState(() => _v = _v.copyWith(airQuality: n)),
                ),
                const SizedBox(height: 16),
                _notificationsCard(p, s, dash, prefs),
                const SizedBox(height: 22),

                // Tombol Simpan & Reset biasa di bagian bawah saat digulir (bukan sticky footer)
                GradientButton(
                  label: s.saveConfig,
                  leadingIcon: Icons.check_rounded,
                  loading: _saving,
                  onPressed: _loading ? null : _save,
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: _loading ? null : _reset,
                    icon: Icon(Icons.replay_rounded, size: 15, color: p.muted),
                    label: Text(
                      s.resetDefault,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: p.muted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _notificationsCard(
    AppPalette p,
    S s,
    DashboardProvider dash,
    PreferencesProvider prefs,
  ) {
    Widget row({
      required IconData icon,
      required String label,
      required bool active,
      required ValueChanged<bool> onChanged,
    }) {
      return SizedBox(
        height: 44,
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 15.5, color: p.text),
              ),
            ),
            Text(
              active ? s.onUpper : s.offUpper,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? p.accentText : p.muted,
              ),
            ),
            const SizedBox(width: 10),
            FigmaSwitch(value: active, onChanged: onChanged),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.notifications,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: 8),
          row(
            icon: Icons.bolt_rounded,
            label: s.autoMode,
            active: dash.controls.auto,
            onChanged: dash.setMode,
          ),
          Divider(color: p.border, height: 12),
          row(
            icon: Icons.notifications_none_rounded,
            label: s.pushNotif,
            active: prefs.pushNotifications,
            onChanged: prefs.setPushNotifications,
          ),
          Divider(color: p.border, height: 12),
          row(
            icon: Icons.volume_up_outlined,
            label: s.soundAlert,
            active: prefs.soundAlerts,
            onChanged: prefs.setSoundAlerts,
          ),
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String desc;
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final ValueChanged<int> onChanged;

  const _RuleCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.desc,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.unit,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    void change(int n) => onChanged(n.clamp(min, max));
    final frac = ((value - min) / (max - min)).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(desc, style: TextStyle(fontSize: 12.5, color: p.muted)),
          const SizedBox(height: 12),
          Row(
            children: [
              // Slider + floating value label di atas thumb + min/max di bawah
              Expanded(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment(frac * 2 - 1, 0),
                      child: Text(
                        '$value$unit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.accentText,
                        ),
                      ),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        activeTrackColor: p.cyan,
                        inactiveTrackColor: p.track,
                        thumbColor: p.cyan,
                        overlayColor: p.cyan.withValues(alpha: 0.16),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 8,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 16,
                        ),
                      ),
                      child: Slider(
                        value: value
                            .toDouble()
                            .clamp(min.toDouble(), max.toDouble()),
                        min: min.toDouble(),
                        max: max.toDouble(),
                        divisions: (max - min) ~/ step,
                        onChanged: (d) => change(d.round()),
                      ),
                    ),
                    Row(
                      children: [
                        Text('$min$unit',
                            style: TextStyle(fontSize: 11.5, color: p.muted)),
                        const Spacer(),
                        Text('$max$unit',
                            style: TextStyle(fontSize: 11.5, color: p.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // Numeric Stepper [-  30  +] di sebelah kanan sesuai Figma
              Container(
                width: 112,
                height: 40,
                decoration: BoxDecoration(
                  color: p.inputBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    InkWell(
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(12),
                      ),
                      onTap: () => change(value - step),
                      child: SizedBox(
                        width: 32,
                        height: 40,
                        child: Icon(Icons.remove_rounded,
                            size: 16, color: p.muted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '$value',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(12),
                      ),
                      onTap: () => change(value + step),
                      child: SizedBox(
                        width: 32,
                        height: 40,
                        child: Icon(Icons.add_rounded,
                            size: 16, color: p.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
