import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';

MqttClient createMqttClient({
  required String host,
  required int port,
  required String clientId,
  required bool tls,
}) {
  final scheme = tls ? 'wss' : 'ws';

  final client = MqttBrowserClient(
    '$scheme://$host',
    clientId,
  );

  client.port = port;
  client.keepAlivePeriod = 20;
  client.connectTimeoutPeriod = 10000;
  client.logging(on: true);

  // Protokol yang sesuai dengan Mosquitto.
  client.setProtocolV311();

  // Header WebSocket untuk Mosquitto.
  client.websocketProtocols =
      MqttClientConstants.protocolsSingleDefault;

  return client;
}