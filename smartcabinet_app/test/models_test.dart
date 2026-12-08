import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcabinet_app/core/plan.dart';
import 'package:smartcabinet_app/models/history_data.dart';
import 'package:smartcabinet_app/models/sensor_data.dart';
import 'package:smartcabinet_app/models/user_model.dart';
import 'package:smartcabinet_app/models/controls_state.dart';
import 'package:smartcabinet_app/models/settings_model.dart';
import 'package:smartcabinet_app/services/csv_download_service.dart';

void main() {
  group('Models Unit Tests', () {
    test('SensorData.fromJson should parse correctly including raw ADC key', () {
      final json = {
        'temperature': 25.5,
        'humidity': 60.0,
        'adc': 845,
        'updated_at': '2026-11-18T10:00:00Z',
      };

      final data = SensorData.fromJson(json);

      expect(data.temperature, 25.5);
      expect(data.humidity, 60.0);
      expect(data.airQuality, 845.0);
      expect(data.updatedAt, isNotNull);
      expect(SettingsModel.defaults.airQuality, 1800);
    });

    test('UserModel.fromJson should parse standard and Pro users', () {
      final json = {
        'id': 1,
        'name': 'Budi Santoso',
        'username': 'budis',
        'email': 'budi@example.com',
        'is_pro': 1,
        'avatar_url': 'https://example.com/avatar.jpg',
      };

      final user = UserModel.fromJson(json);

      expect(user.id, 1);
      expect(user.name, 'Budi Santoso');
      expect(user.username, 'budis');
      expect(user.email, 'budi@example.com');
      expect(user.isPro, isTrue);
      expect(user.avatarUrl, 'https://example.com/avatar.jpg');
    });

    test('ControlsState should copy and toggle properly', () {
      var state = const ControlsState(led: false, peltier: false, buzzer: false, auto: false);
      expect(state.led, isFalse);

      state = state.copyWith('led', true);
      expect(state.led, isTrue);

      state = state.withMode(true);
      expect(state.auto, isTrue);
      expect(state.isLocked('peltier'), isTrue);
      expect(state.isLocked('lamp'), isTrue);
      expect(state.isLocked('led'), isTrue);

      // Pastikan format nilai 1/0 maupun ON/OFF dari ESP32 MQTT terbaca akurat tanpa terbalik
      final fromHardware = ControlsState.fromJson({
        'lamp': 1,
        'peltier': 'OFF',
        'fan': 'ON',
        'buzzer': 0,
        'mode': 'auto',
      });
      expect(fromHardware.lamp, isTrue);
      expect(fromHardware.peltier, isFalse);
      expect(fromHardware.fan, isTrue);
      expect(fromHardware.buzzer, isFalse);
      expect(fromHardware.auto, isTrue);

      // Saat berpindah ke manual tanpa mengubah field relai, status relai tetap terjaga persis
      final switchedToManual = fromHardware.mergeJson({'mode': 'manual'});
      expect(switchedToManual.auto, isFalse);
      expect(switchedToManual.lamp, isTrue);
      expect(switchedToManual.peltier, isFalse);
      expect(switchedToManual.fan, isTrue);
    });

    test('SettingsModel serialization should work', () {
      final settings = const SettingsModel(temperature: 28, humidity: 65, airQuality: 150);
      final json = settings.toJson();

      expect(json['temperature'], 28);
      expect(json['humidity'], 65);
      expect(json['air_quality'], 150);

      final restored = SettingsModel.fromJson(json);
      expect(restored.temperature, 28);
      expect(restored.humidity, 65);
      expect(restored.airQuality, 150);
    });

    test('CsvDownloadService formats UTF-8 BOM CSV and saves directly to Android Downloads', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel('com.smartcabinet.app/downloads');
      Map<dynamic, dynamic>? capturedArgs;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'saveToDownloads');
        capturedArgs = call.arguments as Map<dynamic, dynamic>;
        return 'Download/${capturedArgs!['fileName']}';
      });

      try {
        final history = HistoryData(
          sensor: 'temperature',
          unit: '°C',
          days: 7,
          threshold: 28,
          points: [
            HistoryPoint(DateTime(2026, 12, 6, 10, 30, 0), 26.4),
            HistoryPoint(DateTime(2026, 12, 6, 11, 30, 0), 27.1),
          ],
          avg: 26.75,
          max: 27.1,
          min: 26.4,
          maxAt: DateTime(2026, 12, 6, 11, 30, 0),
          alerts: 0,
          changePct: -0.5,
        );

        final res = await CsvDownloadService.saveSensorHistoryCsv(
          data: history,
          sensorKey: 'temperature',
        );

        expect(res.copiedToClipboard, isFalse);
        expect(res.rowCount, 2);
        expect(res.savedLocation, startsWith('Download/smart_wardrobe_temperature_7d_'));
        expect(capturedArgs, isNotNull);
        final sentBytes = capturedArgs!['bytes'] as Uint8List;
        // Pastikan diawali UTF-8 BOM (EF BB BF) agar Excel mobile/PC membaca °C dengan benar
        expect(sentBytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      } finally {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      }
    });

    test('PlanCatalog synchronizes all 24 combinations (Individu/Keluarga x Basic/Pro/Max x 1..12 months)', () {
      int checked = 0;
      for (final audience in ['individual', 'family']) {
        for (final tier in PlanCatalog.tiers) {
          int? previousMonthly;
          int? previousDiscount;
          for (final months in PlanCatalog.durations) {
            final q = PlanCatalog.quote(
              tier: tier,
              audience: audience,
              months: months,
            );
            checked++;

            expect(q.totalBill, q.monthlyPrice * months);
            expect(q.monthlyPrice, lessThan(q.originalMonthlyPrice));
            expect(q.monthlyPrice % 500, 0);
            expect(
              q.discountPercent,
              (((q.originalMonthlyPrice - q.monthlyPrice) /
                          q.originalMonthlyPrice) *
                      100)
                  .round(),
            );

            // Durasi lebih panjang harus lebih hemat per bulan
            if (previousMonthly != null) {
              expect(q.monthlyPrice, lessThan(previousMonthly));
              expect(q.discountPercent, greaterThanOrEqualTo(previousDiscount!));
            }
            previousMonthly = q.monthlyPrice;
            previousDiscount = q.discountPercent;
          }
        }
      }
      expect(checked, 24);

      // Crosscheck sampel spesifik sesuai screenshot & matriks harga
      final maxInd12 =
          PlanCatalog.quote(tier: 'max', audience: 'individual', months: 12);
      expect(maxInd12.monthlyPrice, 26500);
      expect(maxInd12.originalMonthlyPrice, 85000);
      expect(maxInd12.totalBill, 318000);
      expect(maxInd12.discountPercent, 69);

      final maxFam12 =
          PlanCatalog.quote(tier: 'max', audience: 'family', months: 12);
      expect(maxFam12.monthlyPrice, 42000);
      expect(maxFam12.originalMonthlyPrice, 136000);
      expect(maxFam12.totalBill, 504000);
      expect(maxFam12.discountPercent, 69);

      final basicUser = UserModel.fromJson({
        'id': 2,
        'name': 'Ani',
        'username': 'ani',
        'email': 'ani@example.com',
        'is_pro': true,
        'plan_tier': 'basic',
        'plan_audience': 'family',
        'plan_months': 6,
        'plan_price_paid': 102000,
      });
      expect(basicUser.hasWeeklyHistory, isTrue);
      expect(basicUser.hasFullProFeatures, isFalse);
      expect(basicUser.planTierName, 'Basic');
      expect(basicUser.planPricePaid, 102000);
    });
  });
}

