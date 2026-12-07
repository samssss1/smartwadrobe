import 'package:mqtt_client/mqtt_client.dart';

/// Dipakai hanya kalau platform tidak dikenali (tidak seharusnya terjadi).
MqttClient createMqttClient({
  required String host,
  required int port,
  required String clientId,
  required bool tls,
}) {
  throw UnsupportedError('MQTT tidak didukung di platform ini');
}
