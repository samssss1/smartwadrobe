<?php

namespace App\Services;

use Illuminate\Http\Request;
use PhpMqtt\Client\ConnectionSettings;
use PhpMqtt\Client\MqttClient;
use Throwable;

class IotConfigService
{
    /**
     * Payload konfigurasi IoT/MQTT yang dikirim otomatis ke Flutter saat Login / /api/me (Opsi A).
     */
    public static function clientPayload(?Request $request = null): array
    {
        $publicHost = trim((string) config('iot.mqtt_public_host', ''));
        if ($publicHost === '' || in_array($publicHost, ['localhost', '127.0.0.1', 'node3-mqtt'], true)) {
            $reqHost = $request?->getHost();
            if ($reqHost && $reqHost !== '') {
                $publicHost = $reqHost;
            } elseif ($publicHost === '' || $publicHost === 'node3-mqtt') {
                $publicHost = 'localhost';
            }
        }

        return [
            'mqtt_enabled'  => (bool) config('iot.mqtt_enabled', false),
            'mqtt_host'     => $publicHost,
            'mqtt_port'     => (int) config('iot.mqtt_port', 1883),
            'mqtt_ws_port'  => (int) config('iot.mqtt_ws_port', 9001),
            'mqtt_tls'      => (bool) config('iot.mqtt_tls', false),
            'mqtt_username' => (string) config('iot.mqtt_username', ''),
            'mqtt_password' => (string) config('iot.mqtt_password', ''),
            'device_id'     => (string) config('iot.device_id', 'device1'),
            'topics'        => config('iot.topics'),
        ];
    }

    /**
     * Kirim pesan JSON ke Broker MQTT (Node 3) dari Backend Laravel (Node 1) bila MQTT aktif.
     */
    public static function publish(string $topic, array $payload, bool $retain = false): bool
    {
        if (! config('iot.mqtt_enabled', false)) {
            return false;
        }

        $host = (string) config('iot.mqtt_host', 'localhost');
        $port = (int) config('iot.mqtt_port', 1883);
        $user = trim((string) config('iot.mqtt_username', ''));
        $pass = (string) config('iot.mqtt_password', '');

        try {
            $settings = (new ConnectionSettings())
                ->setUsername($user !== '' ? $user : null)
                ->setPassword($user !== '' ? $pass : null)
                ->setConnectTimeout(3)
                ->setSocketTimeout(3);

            $client = new MqttClient($host, $port, 'laravel-pub-' . uniqid());
            $client->connect($settings, true);
            $client->publish($topic, json_encode($payload), MqttClient::QOS_AT_LEAST_ONCE, $retain);
            $client->disconnect();

            return true;
        } catch (Throwable) {
            return false;
        }
    }
}
