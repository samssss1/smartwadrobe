import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:mqtt_client/mqtt_client.dart';

import '../core/config.dart';
import 'mqtt_factory_stub.dart'
    if (dart.library.io) 'mqtt_factory_io.dart'
    if (dart.library.js_interop) 'mqtt_factory_web.dart';

typedef JsonHandler = void Function(Map<String, dynamic> json);

class MqttService {
  MqttService({
    required this.onSensor,
    required this.onStatus,
    required this.onOnline,
    required this.onConnection,
  });

  final JsonHandler onSensor;
  final JsonHandler onStatus;
  final void Function(bool online) onOnline;
  final void Function(bool connected, String? error) onConnection;

  MqttClient? _client;
  StreamSubscription<dynamic>? _sub;
  bool _disposed = false;

  // === [TANDA ESP32] Topic otomatis mengikuti kiriman dari Backend (config/iot.php) ===
  String get telemetryTopic => AppConfig.telemetryTopic;
  String get controlTopic => AppConfig.controlTopic;
  String get statusTopic => AppConfig.statusTopic;
  String get onlineTopic => AppConfig.onlineTopic;

  bool get isConnected =>
      _client?.connectionStatus?.state ==
      MqttConnectionState.connected;

  // =====================================================
  // KONEKSI MQTT
  // =====================================================

  Future<void> connect() async {
    final clientId =
        'sc_app_${math.Random().nextInt(1 << 30)}';

    final client = createMqttClient(
      host: AppConfig.mqttHost.trim(),
      port: AppConfig.effectiveMqttPort,
      clientId: clientId,
      tls: AppConfig.mqttTls,
    );

    client.keepAlivePeriod = 20;
    client.logging(on: true);
    client.autoReconnect = true;

    client.onConnected = () {
      if (!_disposed) onConnection(true, null);
    };

    client.onAutoReconnected = () {
      if (!_disposed) onConnection(true, null);
    };

    client.onDisconnected = () {
      if (!_disposed) {
        onConnection(false, 'Koneksi MQTT terputus.');
      }
    };

    client.connectionMessage =
        MqttConnectMessage()
            .withClientIdentifier(clientId)
            .startClean();

    _client = client;

    try {
      final username = AppConfig.mqttUser.trim();

      await client.connect(
        username.isEmpty ? null : username,
        username.isEmpty ? null : AppConfig.mqttPass,
      );
    } catch (e) {
      client.disconnect();

      if (!_disposed) {
        onConnection(
          false,
          'Gagal terhubung ke broker MQTT: $e',
        );
      }
      return;
    }

    if (client.connectionStatus?.state !=
        MqttConnectionState.connected) {
      client.disconnect();

      if (!_disposed) {
        onConnection(
          false,
          'Broker MQTT menolak koneksi. Periksa username dan password.',
        );
      }
      return;
    }

    _subscribeTopics();

    _sub = client.updates?.listen((events) {
      for (final event in events) {
        final message = event.payload;

        if (message is! MqttPublishMessage) continue;

        final topic = event.topic;

        final payload =
            MqttPublishPayload.bytesToStringAsString(
          message.payload.message,
        );

        _dispatch(topic, payload);
      }
    });

    if (!_disposed) {
      onConnection(true, null);
    }

    print('[MQTT] Berhasil terhubung.');
  }

  void _subscribeTopics() {
    _client?.subscribe(
      telemetryTopic,
      MqttQos.atMostOnce,
    );

    _client?.subscribe(
      statusTopic,
      MqttQos.atLeastOnce,
    );

    _client?.subscribe(
      onlineTopic,
      MqttQos.atLeastOnce,
    );
  }

  // =====================================================
  // MENERIMA PESAN MQTT
  // =====================================================

  void _dispatch(String topic, String payload) {
    if (_disposed) return;

    try {
      if (topic == telemetryTopic) {
        final json =
            jsonDecode(payload) as Map<String, dynamic>;

        onSensor(json);
      } else if (topic == statusTopic) {
        final json =
            jsonDecode(payload) as Map<String, dynamic>;

        onStatus(json);
      } else if (topic == onlineTopic) {
        onOnline(
          payload.trim().toLowerCase() == 'online',
        );
      }
    } catch (e) {
      print('[MQTT] Pesan tidak valid: $e');
    }
  }

  // =====================================================
  // FUNGSI UMUM MENGIRIM JSON
  // =====================================================

  bool _publishJson(Map<String, dynamic> data) {
    if (!isConnected || _client == null) {
      print('[MQTT] Gagal mengirim: broker belum terhubung.');
      return false;
    }

    try {
      final payload = jsonEncode(data);

      final builder = MqttClientPayloadBuilder();
      builder.addString(payload);

      final bytes = builder.payload;

      if (bytes == null) return false;

      _client!.publishMessage(
        controlTopic,
        MqttQos.atLeastOnce,
        bytes,
      );

      print('[MQTT OUT] $controlTopic -> $payload');

      return true;
    } catch (e) {
      print('[MQTT] Gagal mengirim perintah: $e');
      return false;
    }
  }

  // =====================================================
  // KONTROL PERANGKAT DARI FLUTTER
  // =====================================================

  bool sendCommand(String device, bool on) {
    final key = device.toLowerCase().trim();

    switch (key) {
      case 'door':
      case 'pintu':
        return _publishJson({
          'door': on ? 'OPEN' : 'CLOSE',
        });

      case 'lamp':
      case 'lampu':
        return _publishJson({
          'lamp': on,
        });

      case 'peltier':
        return _publishJson({
          'peltier': on,
        });

      case 'fan':
      case 'exhaust':
        return _publishJson({
          'fan': on,
        });

      case 'buzzer':
        return _publishJson({
          'buzzer': on,
        });

      default:
        print('[MQTT] Perangkat tidak dikenal: $device');
        return false;
    }
  }

  // =====================================================
  // KIRIM MODE DAN PENGATURAN OTOMATIS
  // =====================================================

  bool sendConfig(Map<String, dynamic> config) {
    final mode = config['mode'];

    if (mode != 'auto' && mode != 'manual') {
      print('[MQTT] Mode tidak valid.');
      return false;
    }

    final payload = <String, dynamic>{
      'mode': mode,
    };

    if (config.containsKey('temp')) {
      payload['temp'] = config['temp'];
    }

    if (config.containsKey('hum')) {
      payload['hum'] = config['hum'];
    }

    if (config.containsKey('air')) {
      payload['air'] = config['air'];
    }

    return _publishJson(payload);
  }

  // =====================================================
  // PUTUS KONEKSI
  // =====================================================

  void dispose() {
    _disposed = true;

    _sub?.cancel();
    _sub = null;

    try {
      _client?.disconnect();
    } catch (_) {}

    _client = null;
  }
}