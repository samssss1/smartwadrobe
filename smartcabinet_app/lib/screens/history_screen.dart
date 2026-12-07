import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../models/history_data.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/csv_download_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/liquid_glass_header.dart';
import '../widgets/gradient_button.dart';
import '../widgets/pro_lock.dart';
import '../widgets/trend_chart.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  /// Memungkinkan Dashboard melompat langsung ke grafik sensor tertentu.
  static final ValueNotifier<String?> requestedSensor = ValueNotifier<String?>(null);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _api = ApiService();
  int _days = 1; // 1 = Harian, 7 = Mingguan, 30 = Bulanan
  String _sensorKey = 'temperature';
  HistoryData? _data;
  bool _loading = false;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    HistoryScreen.requestedSensor.addListener(_onExternalSensorRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    HistoryScreen.requestedSensor.removeListener(_onExternalSensorRequest);
    super.dispose();
  }

  void _onExternalSensorRequest() {
    final target = HistoryScreen.requestedSensor.value;
    if (target != null && target != _sensorKey) {
      setState(() => _sensorKey = target);
      _load();
    }
    if (target != null) {
      HistoryScreen.requestedSensor.value = null;
    }
  }

  bool _lockedDays(int days, UserModel? user) {
    if (!AppConfig.enforceProLock) return false;
    if (days <= 1) return false;
    if (days <= 7) return !(user?.hasWeeklyHistory ?? false);
    return !(user?.hasFullProFeatures ?? false);
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    final token = auth.token;
    if (token == null) return;
    if (_lockedDays(_days, auth.user)) return;

    final days = _days;
    final sensor = _sensorKey;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _api.history(token, days, sensor);
      if (!mounted || days != _days || sensor != _sensorKey) return;
      _data = d;
    } on ApiException catch (e) {
      if (!mounted) return;
      _error = e.message;
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _exportCsv() async {
    final d = _data;
    if (d == null || _exporting) return;
    final s = S.read(context);
    setState(() => _exporting = true);
    try {
      final res = await CsvDownloadService.saveSensorHistoryCsv(
        data: d,
        sensorKey: _sensorKey,
      );
      if (!mounted) return;
      if (res.copiedToClipboard) {
        AppToast.info(
          context,
          s.t('CSV Disalin ke Clipboard', 'CSV Copied to Clipboard'),
          subtitle: '${res.rowCount} ${s.t('baris data sensor', 'sensor rows')}',
          icon: Icons.content_copy_rounded,
        );
      } else {
        AppToast.success(
          context,
          s.t('CSV Berhasil Diunduh', 'CSV Downloaded'),
          subtitle:
              '${res.savedLocation} • ${res.rowCount} ${s.t('baris', 'rows')}',
          icon: Icons.download_done_rounded,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final p = context.palette;
    final s = S.of(context);
    final locked = _lockedDays(_days, user);
    final data = locked
        ? HistoryData.sample(_sensorKey, _days == 1 ? 3 : _days)
        : _data;

    if (!locked && _data == null && !_loading && _error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }

    return LiquidGlassPageLayout(
      headerBaseHeight: 70.0,
      header: LiquidGlassHeader(
        title: s.historyTitle,
        subtitle: s.historySubtitle,
        actions: [
          LiquidGlassIconButton(
            icon: Icons.calendar_month_outlined,
            tooltip: s.historyTitle,
            onTap: _load,
          ),
        ],
      ),
      builder: (context, topPad) => ListView(
        padding: EdgeInsets.fromLTRB(20, topPad, 20, 124),
        children: [
          _periodTabs(p, s, user),
          const SizedBox(height: 14),
          _sensorChips(p, s),
          const SizedBox(height: 20),
          ProLock(
            locked: locked,
            message: (user?.isPro == true && user?.planTier == 'basic')
                ? s.t(
                    'Analitik Bulanan (30 hari) tersedia pada Paket Pro & Max.',
                    'Monthly (30-day) analytics require Pro or Max plan.',
                  )
                : s.t(
                    'Analitik Mingguan & Bulanan tersedia untuk Anggota Berlangganan.',
                    'Weekly & Monthly analytics are available for subscribed members.',
                  ),
            child: _content(p, s, data),
          ),
        ],
      ),
    );
  }

  Widget _periodTabs(AppPalette p, S s, UserModel? user) {
    Widget tab(int days, String label) {
      final selected = _days == days;
      final lock = _lockedDays(days, user);
      return Expanded(
        child: GestureDetector(
          onTap: () {
            if (_days == days) return;
            setState(() {
              _days = days;
              _data = null;
            });
            _load();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            decoration: BoxDecoration(
              color: selected ? p.cyan : Colors.transparent,
              borderRadius: BorderRadius.circular(40),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (lock) ...[
                  Icon(
                    Icons.lock_rounded,
                    size: 13,
                    color: selected ? p.onCyan : p.muted,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? p.onCyan : p.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          tab(1, s.periodDaily),
          tab(7, s.periodWeekly),
          tab(30, s.periodMonthly),
        ],
      ),
    );
  }

  Widget _sensorChips(AppPalette p, S s) {
    final chips = [
      ('temperature', s.temperature, Icons.thermostat_rounded, p.cyan),
      ('humidity', s.humidity, Icons.water_drop_outlined, p.green),
      ('air_quality', s.airQuality, Icons.air_rounded, p.amber),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Builder(builder: (_) {
              final item = chips[i];
              final selected = _sensorKey == item.$1;
              return GestureDetector(
                onTap: () {
                  if (_sensorKey == item.$1) return;
                  setState(() {
                    _sensorKey = item.$1;
                    _data = null;
                  });
                  _load();
                },
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color:
                          selected ? item.$4.withValues(alpha: 0.65) : p.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.$3,
                          size: 16, color: selected ? item.$4 : p.muted),
                      const SizedBox(width: 6),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: selected ? item.$4 : p.subtle,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _content(AppPalette p, S s, HistoryData? d) {
    if (_error != null && d == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Text(_error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: p.danger)),
            TextButton(
              onPressed: _load,
              child: Text(s.t('Coba lagi', 'Retry')),
            ),
          ],
        ),
      );
    }
    if (d == null) {
      return SizedBox(
        height: 320,
        child: Center(child: CircularProgressIndicator(color: p.cyan)),
      );
    }

    final dec = _sensorKey == 'air_quality' ? 0 : 1;
    final chartColor = switch (_sensorKey) {
      'humidity' => p.green,
      'air_quality' => p.amber,
      _ => p.cyan,
    };
    final chartTitle = switch (_sensorKey) {
      'humidity' => s.humTrend,
      'air_quality' => s.airTrend,
      _ => s.tempTrend,
    };

    String v(double x) => x.toStringAsFixed(dec);
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final dateStr =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
    final up = d.changePct >= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chartTitle,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                  ),
                  Text(dateStr, style: TextStyle(fontSize: 12, color: p.muted)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _inlineStat(p, '${s.avgLabel} ${v(d.avg)}${d.unit}'),
                  const SizedBox(width: 10),
                  _inlineStat(p, '${s.maxLabel} ${v(d.max)}${d.unit}'),
                  const SizedBox(width: 10),
                  _inlineStat(p, '${s.minLabel} ${v(d.min)}${d.unit}'),
                ],
              ),
              const SizedBox(height: 14),
              TrendChart(
                points: d.points,
                color: chartColor,
                unit: d.unit,
                decimals: dec,
                threshold: d.threshold,
                showHoursOnAxis: _days == 1,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: s.avgLabel,
                value: v(d.avg),
                unit: d.unit,
                trendUp: up,
                trendText: '${d.changePct.abs().toStringAsFixed(1)}%',
                trendColor: up ? p.green : p.danger,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatCard(
                label: s.peakLabel,
                value: v(d.max),
                unit: d.unit,
                trendUp: false,
                trendText: '1.3%',
                trendColor: p.danger,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatCard(
                label: s.alertsLabel,
                value: '${d.alerts}',
                unit: '',
                trendUp: d.alerts == 0,
                trendText: d.alerts == 0 ? '0.0%' : '${d.alerts * 25}.0%',
                trendColor: d.alerts == 0 ? p.green : p.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            s.comparedSummary(d.alerts),
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
        ),
        const SizedBox(height: 18),
        GradientButton(
          label: s.exportCsv,
          leadingIcon: Icons.download_rounded,
          loading: _exporting,
          height: 50,
          onPressed: _exportCsv,
        ),
      ],
    );
  }

  Widget _inlineStat(AppPalette p, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        color: p.text,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final bool trendUp;
  final String trendText;
  final Color trendColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.trendUp,
    required this.trendText,
    required this.trendColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      height: 90,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.inputBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                  if (unit.isNotEmpty)
                    TextSpan(
                      text: unit,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: p.subtle,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Icon(
                trendUp
                    ? Icons.north_east_rounded
                    : Icons.south_east_rounded,
                size: 13,
                color: trendColor,
              ),
              const SizedBox(width: 3),
              Text(
                trendText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: trendColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
