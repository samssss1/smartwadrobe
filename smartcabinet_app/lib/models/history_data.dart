import 'dart:math' as math;

class HistoryPoint {
  final DateTime t;
  final double v;
  const HistoryPoint(this.t, this.v);
}

class HistoryData {
  final String sensor;
  final String unit;
  final int days;
  final double threshold;
  final List<HistoryPoint> points;
  final double avg;
  final double max;
  final double min;
  final DateTime maxAt;
  final int alerts;
  final double changePct;

  HistoryData({
    required this.sensor,
    required this.unit,
    required this.days,
    required this.threshold,
    required this.points,
    required this.avg,
    required this.max,
    required this.min,
    required this.maxAt,
    required this.alerts,
    required this.changePct,
  });

  factory HistoryData.fromJson(Map<String, dynamic> j) {
    final stats = j['stats'] as Map<String, dynamic>;
    return HistoryData(
      sensor: j['sensor'] as String,
      unit: j['unit'] as String,
      days: j['days'] as int,
      threshold: (j['threshold'] as num).toDouble(),
      points: (j['points'] as List)
          .map((e) => HistoryPoint(
                DateTime.parse(e['t'] as String).toLocal(),
                (e['v'] as num).toDouble(),
              ))
          .toList(),
      avg: (stats['avg'] as num).toDouble(),
      max: (stats['max'] as num).toDouble(),
      min: (stats['min'] as num).toDouble(),
      maxAt: DateTime.parse(stats['max_at'] as String).toLocal(),
      alerts: stats['alerts'] as int,
      changePct: (stats['change_pct'] as num).toDouble(),
    );
  }

  /// Data contoh (lokal) — dipakai sebagai latar blur saat fitur terkunci.
  factory HistoryData.sample(String sensor, int days) {
    final now = DateTime.now();
    final pts = List.generate(48, (i) {
      final t = now.subtract(Duration(hours: (47 - i) * days));
      return HistoryPoint(t, 28 + 3 * math.sin(i / 5) + math.sin(i / 2));
    });
    final vals = pts.map((e) => e.v);
    return HistoryData(
      sensor: sensor,
      unit: '',
      days: days,
      threshold: 30,
      points: pts,
      avg: vals.reduce((a, b) => a + b) / pts.length,
      max: vals.reduce(math.max),
      min: vals.reduce(math.min),
      maxAt: now,
      alerts: 2,
      changePct: 1.2,
    );
  }
}
