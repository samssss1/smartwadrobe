import 'package:flutter_test/flutter_test.dart';
import 'package:smartcabinet_app/providers/auth_provider.dart';
import 'package:smartcabinet_app/providers/dashboard_provider.dart';
import 'package:smartcabinet_app/models/sensor_data.dart';
import 'package:smartcabinet_app/models/settings_model.dart';

void main() {
  group('DashboardProvider Unit Tests', () {
    test('alerts should flag high sensor values exceeding thresholds', () {
      final auth = AuthProvider();
      final dash = DashboardProvider(auth);

      dash.thresholds = const SettingsModel(temperature: 30, humidity: 70, airQuality: 200);
      dash.connected = true;

      // Nilai sensor aman
      dash.sensor = SensorData(
        temperature: 25.0,
        humidity: 60.0,
        airQuality: 100.0,
        updatedAt: DateTime.now(),
      );
      expect(dash.alerts.isEmpty, isTrue);

      // Nilai sensor melewati ambang
      dash.sensor = SensorData(
        temperature: 35.0,
        humidity: 85.0,
        airQuality: 250.0,
        updatedAt: DateTime.now(),
      );
      expect(dash.alerts.length, 3);
      expect(dash.alerts[0].title, 'Suhu tinggi');
      expect(dash.alerts[1].title, 'Kelembapan tinggi');
      expect(dash.alerts[2].title, 'Kualitas udara buruk');
    });

    test('alerts should notify when disconnected from server', () {
      final auth = AuthProvider();
      final dash = DashboardProvider(auth);
      dash.connected = false;

      expect(dash.alerts.any((a) => a.title.contains('Terputus')), isTrue);
    });
  });
}
