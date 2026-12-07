class SensorData {
  final double temperature;
  final double humidity;
  final double airQuality;
  final DateTime updatedAt;

  const SensorData({
    required this.temperature,
    required this.humidity,
    required this.airQuality,
    required this.updatedAt,
  });

  factory SensorData.fromJson(Map<String, dynamic> json) {
    return SensorData(
      temperature:
          ((json['temp'] ?? json['temperature'] ?? 0) as num).toDouble(),
      humidity:
          ((json['hum'] ?? json['humidity'] ?? 0) as num).toDouble(),
      airQuality: ((json['adc'] ??
                  json['gas_adc'] ??
                  json['gas'] ??
                  json['air_quality'] ??
                  0) as num)
              .toDouble(),
      updatedAt:
          DateTime.tryParse('${json['updated_at'] ?? ''}')?.toLocal() ??
              DateTime.now(),
    );
  }
}
