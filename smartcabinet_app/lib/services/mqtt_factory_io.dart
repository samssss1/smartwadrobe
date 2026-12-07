import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// Android, iOS, desktop: MQTT lewat TCP biasa (port 1883) atau TLS (8883).
MqttClient createMqttClient({
  required String host,
  required int port,
  required String clientId,
  required bool tls,
}) {
  final c = MqttServerClient.withPort(host, clientId, port);
  c.secure = tls;
  return c;
}
