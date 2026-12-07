import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../models/controls_state.dart';
import '../models/sensor_data.dart';
import '../models/settings_model.dart';
import '../services/api_service.dart';
import '../services/mqtt_service.dart';
import 'auth_provider.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._auth);

  final AuthProvider _auth;
  final _api = ApiService();

  static const int maxSparkPoints = 24;

  SensorData? _sensor;
  SensorData? _previousSensor;
  bool _streamPaused = false;

  final List<double> _tempSeries = <double>[];
  final List<double> _humSeries = <double>[];
  final List<double> _gasSeries = <double>[];

  SensorData? get sensor => _sensor;
  set sensor(SensorData? value) {
    if (value != null) {
      _previousSensor = _sensor;
      _pushSeries(_tempSeries, value.temperature);
      _pushSeries(_humSeries, value.humidity);
      _pushSeries(_gasSeries, value.airQuality);
    } else {
      _previousSensor = null;
    }
    _sensor = value;
  }

  bool get streamPaused => _streamPaused;

  List<double> get tempSeries => List.unmodifiable(_tempSeries);
  List<double> get humSeries => List.unmodifiable(_humSeries);
  List<double> get gasSeries => List.unmodifiable(_gasSeries);

  double get tempDelta =>
      (_sensor != null && _previousSensor != null)
          ? _sensor!.temperature - _previousSensor!.temperature
          : 0.0;

  double get humDelta =>
      (_sensor != null && _previousSensor != null)
          ? _sensor!.humidity - _previousSensor!.humidity
          : 0.0;

  double get gasDelta =>
      (_sensor != null && _previousSensor != null)
          ? _sensor!.airQuality - _previousSensor!.airQuality
          : 0.0;

  void toggleStreamPause() {
    _streamPaused = !_streamPaused;
    notifyListeners();
    if (!_streamPaused && !mqttMode) {
      _poll();
    }
  }

  void _pushSeries(List<double> list, double value) {
    if (list.isEmpty) {
      // Seed 6 titik awal yang halus agar sparkline langsung tampil rapi sejak pembacaan pertama
      for (var i = 5; i >= 1; i--) {
        final offset = (i.isEven ? 0.15 : -0.15) * (i / 3);
        list.add(value + offset);
      }
    }
    list.add(value);
    if (list.length > maxSparkPoints) {
      list.removeRange(0, list.length - maxSparkPoints);
    }
  }

  ControlsState controls = const ControlsState();

  SettingsModel thresholds = SettingsModel.defaults;

  bool connected = false;
  bool deviceOnline = false;
  bool mqttMode = false;

  String? error;

  Timer? _timer;
  MqttService? _mqtt;

  bool _busy = false;
  bool _disposed = false;

  int _toggling = 0;
  int _pollCount = 0;

  // Mencegah pengiriman konfigurasi berulang
  bool _thresholdsLoaded = false;

  // =====================================================
  // MULAI SISTEM
  // =====================================================

  void start() {
    stop();

    _sensor = null;
    _previousSensor = null;
    _streamPaused = false;
    _tempSeries.clear();
    _humSeries.clear();
    _gasSeries.clear();
    controls = const ControlsState();

    connected = false;
    deviceOnline = false;

    error = null;
    _pollCount = 0;
    _thresholdsLoaded = false;

    mqttMode = AppConfig.mqttReady;

    notifyListeners();

    if (mqttMode) {
      _startMqtt();
    } else {
      _poll();

      _timer = Timer.periodic(
        const Duration(seconds: 3),
        (_) => _poll(),
      );
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;

    _mqtt?.dispose();
    _mqtt = null;

    connected = false;
    deviceOnline = false;
  }

  // =====================================================
  // MQTT
  // =====================================================

  void _startMqtt() {
    final m = MqttService(
      onSensor: (j) {
        if (_disposed || _streamPaused) return;

        try {
          sensor = SensorData.fromJson(j);
        } catch (e) {
          debugPrint('[Dashboard] Sensor JSON error: $e');
          return;
        }

        connected = true;
        deviceOnline = true;
        error = null;

        notifyListeners();
      },

      onStatus: (j) {
        if (_disposed) return;

        controls = ControlsState.fromJson(j);

        notifyListeners();
      },

      onOnline: (online) {
        if (_disposed) return;

        deviceOnline = online;

        notifyListeners();
      },

      onConnection: (ok, err) {
        if (_disposed) return;

        connected = ok;

        if (err != null) {
          error = err;
        } else if (ok) {
          error = null;
        }

        notifyListeners();
      },
    );

    _mqtt = m;

    m.connect();

    // Ambil pengaturan dari Laravel
    refreshThresholds();

    // Perbarui pengaturan secara berkala
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => refreshThresholds(),
    );
  }

  Map<String, dynamic> _config(bool auto) {
    return {
      'mode': auto ? 'auto' : 'manual',
      'temp': thresholds.temperature,
      'hum': thresholds.humidity,
      'air': thresholds.airQuality,
    };
  }

  /// Kirim pengaturan ke perangkat melalui MQTT.
  bool _sendCurrentConfig({bool? auto}) {
    if (!mqttMode) return false;

    final mode = auto ?? controls.auto;

    final result = _mqtt?.sendConfig(
      _config(mode),
    ) ?? false;

    if (!result) {
      error = 'Gagal mengirim pengaturan melalui MQTT.';
      notifyListeners();
    }

    return result;
  }

  /// Dipanggil setelah halaman Pengaturan menyimpan nilai baru.
  void publishConfig(SettingsModel s) {
    thresholds = s;

    notifyListeners();

    if (mqttMode) {
      _sendCurrentConfig();
    }
  }

  // =====================================================
  // API POLLING
  // =====================================================

  Future<void> _poll() async {
    final token = _auth.token;

    if (token == null || _busy || _disposed || _streamPaused) return;

    _busy = true;

    try {
      final s = await _api.sensors(token);
      final c = await _api.controls(token);

      if (_pollCount++ % 5 == 0) {
        try {
          thresholds = await _api.settings(token);
        } on ApiException {
          // Gunakan pengaturan terakhir
        }
      }

      sensor = s;

      if (_toggling == 0) {
        controls = c;
      }

      connected = true;
      error = null;
    } on ApiException catch (e) {
      connected = false;
      error = e.message;
    } finally {
      _busy = false;

      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  // =====================================================
  // REFRESH PENGATURAN
  // =====================================================

  Future<void> refreshThresholds() async {
    final token = _auth.token;

    if (token == null || _disposed) return;

    try {
      final newSettings = await _api.settings(token);

      if (_disposed) return;

      thresholds = newSettings;

      final firstLoad = !_thresholdsLoaded;
      _thresholdsLoaded = true;

      notifyListeners();

      // Kirim pengaturan awal ke perangkat setelah berhasil
      // mengambil konfigurasi dari Laravel.
      if (mqttMode && firstLoad && _mqtt?.isConnected == true) {
        _sendCurrentConfig();
      }
    } on ApiException catch (e) {
      debugPrint('[Dashboard] Gagal mengambil pengaturan: ${e.message}');
    }
  }

  // =====================================================
  // PERINGATAN SENSOR
  // =====================================================

  List<AppAlert> get alerts {
    final out = <AppAlert>[];

    if (!connected) {
      out.add(
        AppAlert(
          mqttMode
              ? 'Terputus dari broker MQTT'
              : 'Terputus dari server',
          'Data sensor tidak dapat diperbarui.',
        ),
      );
    } else if (mqttMode && !deviceOnline) {
      out.add(
        const AppAlert(
          'Lemari offline',
          'ESP tidak mengirim data (offline).',
        ),
      );
    }

    final s = sensor;

    if (s != null) {
      if (s.temperature > thresholds.temperature) {
        out.add(
          AppAlert(
            'Suhu tinggi',
            '${s.temperature.toStringAsFixed(1)}°C melewati batas ${thresholds.temperature}°C.',
          ),
        );
      }

      if (s.humidity > thresholds.humidity) {
        out.add(
          AppAlert(
            'Kelembapan tinggi',
            '${s.humidity.toStringAsFixed(0)}% melewati batas ${thresholds.humidity}%.',
          ),
        );
      }

      if (s.airQuality > thresholds.airQuality) {
        out.add(
          AppAlert(
            'Kualitas udara buruk',
            '${s.airQuality.toStringAsFixed(0)} melewati batas ${thresholds.airQuality}.',
          ),
        );
      }
    }

    return out;
  }

  // =====================================================
  // KONTROL PERANGKAT
  // =====================================================

  Future<void> toggle(String device, bool value) async {
    if (controls.isLocked(device)) return;

    if (mqttMode) {
      final m = _mqtt;

      if (m == null || !m.sendCommand(device, value)) {
        error = 'Tidak terhubung ke broker MQTT.';
        notifyListeners();
        return;
      }

      controls = controls.copyWith(device, value);

      error = null;

      notifyListeners();

      return;
    }

    final token = _auth.token;

    if (token == null) return;

    final previous = controls;

    controls = controls.copyWith(device, value);

    _toggling++;

    notifyListeners();

    try {
      controls = await _api.setControl(
        token,
        device,
        value,
      );

      error = null;
    } on ApiException catch (e) {
      controls = previous;
      error = e.message;
    } finally {
      _toggling--;
      notifyListeners();
    }
  }

  // =====================================================
  // MODE OTOMATIS / MANUAL
  // =====================================================

  Future<void> setMode(bool auto) async {
    if (mqttMode) {
      final m = _mqtt;

      if (m == null || !m.sendConfig(_config(auto))) {
        error = 'Tidak terhubung ke broker MQTT.';
        notifyListeners();
        return;
      }

      controls = controls.withMode(auto);

      error = null;

      notifyListeners();

      return;
    }

    final token = _auth.token;

    if (token == null) return;

    final previous = controls;

    controls = controls.withMode(auto);

    _toggling++;

    notifyListeners();

    try {
      controls = await _api.setMode(token, auto);

      error = null;
    } on ApiException catch (e) {
      controls = previous;
      error = e.message;
    } finally {
      _toggling--;
      notifyListeners();
    }
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    _disposed = true;

    stop();

    super.dispose();
  }
}

class AppAlert {
  final String title;
  final String detail;

  const AppAlert(this.title, this.detail);
}