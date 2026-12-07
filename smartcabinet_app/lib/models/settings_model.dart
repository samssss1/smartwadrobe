class SettingsModel {
  final int temperature;
  final int humidity;
  final int airQuality;

  const SettingsModel({
    required this.temperature,
    required this.humidity,
    required this.airQuality,
  });

  static const defaults =
      SettingsModel(temperature: 30, humidity: 70, airQuality: 1800);

  factory SettingsModel.fromJson(Map<String, dynamic> j) => SettingsModel(
        temperature: (j['temperature'] as num).toInt(),
        humidity: (j['humidity'] as num).toInt(),
        airQuality: (j['air_quality'] as num).toInt(),
      );

  Map<String, dynamic> toJson() => {
        'temperature': temperature,
        'humidity': humidity,
        'air_quality': airQuality,
      };

  SettingsModel copyWith({int? temperature, int? humidity, int? airQuality}) =>
      SettingsModel(
        temperature: temperature ?? this.temperature,
        humidity: humidity ?? this.humidity,
        airQuality: airQuality ?? this.airQuality,
      );
}
