<?php

namespace App\Console\Commands;

use App\Models\ActuatorLog;
use App\Models\CabinetControl;
use App\Models\SensorReading;
use Illuminate\Console\Command;
use PhpMqtt\Client\ConnectionSettings;
use PhpMqtt\Client\MqttClient;
use Throwable;

class MqttSubscribe extends Command
{
    protected $signature = 'mqtt:subscribe';

    protected $description = 'Menerima data sensor & status aktuator dari MQTT (Node 3) lalu menyimpan ke MySQL (Node 2)';

    private static function parseBool(mixed $value, bool $fallback = false): bool
    {
        if (is_bool($value)) {
            return $value;
        }
        if (is_int($value) || is_float($value)) {
            return ((int) $value) !== 0;
        }
        if (is_string($value)) {
            $norm = strtolower(trim($value));
            if (in_array($norm, ['1', 'true', 'on', 'high', 'open', 'nyala', 'aktif'], true)) {
                return true;
            }
            if (in_array($norm, ['0', 'false', 'off', 'low', 'close', 'mati'], true)) {
                return false;
            }
        }
        return $fallback;
    }

    private function syncActuatorPayload(string $deviceId, array $data): void
    {
        $hasActuatorKey = array_key_exists('lamp', $data)
            || array_key_exists('led', $data)
            || array_key_exists('peltier', $data)
            || array_key_exists('fan', $data)
            || array_key_exists('exhaust', $data)
            || array_key_exists('buzzer', $data)
            || array_key_exists('mode', $data);

        if (! $hasActuatorKey) {
            return;
        }

        $existing = CabinetControl::query()->where('device_id', $deviceId)->first();

        $lamp = array_key_exists('lamp', $data)
            ? self::parseBool($data['lamp'])
            : (array_key_exists('led', $data)
                ? self::parseBool($data['led'])
                : (bool) ($existing?->lamp ?? false));

        $peltier = array_key_exists('peltier', $data)
            ? self::parseBool($data['peltier'])
            : (bool) ($existing?->peltier ?? false);

        $buzzer = array_key_exists('buzzer', $data)
            ? self::parseBool($data['buzzer'])
            : (bool) ($existing?->buzzer ?? false);

        $fan = array_key_exists('fan', $data)
            ? self::parseBool($data['fan'])
            : (array_key_exists('exhaust', $data)
                ? self::parseBool($data['exhaust'])
                : (bool) ($existing?->fan ?? false));

        $rawMode = isset($data['mode']) ? strtolower(trim((string) $data['mode'])) : null;
        $mode = in_array($rawMode, ['auto', 'manual'], true)
            ? $rawMode
            : ($existing?->mode ?? 'manual');

        CabinetControl::query()
            ->where('device_id', $deviceId)
            ->update([
                'lamp'    => $lamp,
                'peltier' => $peltier,
                'buzzer'  => $buzzer,
                'fan'     => $fan,
                'mode'    => $mode,
            ]);

        ActuatorLog::create([
            'device_id' => $deviceId,
            'source'    => 'mqtt',
            'lamp'      => $lamp,
            'peltier'   => $peltier,
            'buzzer'    => $buzzer,
            'fan'       => $fan,
            'mode'      => $mode,
            'payload'   => $data,
        ]);
    }

    public function handle()
    {
        $host     = (string) config('iot.mqtt_host', 'localhost');
        $port     = (int) config('iot.mqtt_port', 1883);
        $username = trim((string) config('iot.mqtt_username', ''));
        $password = (string) config('iot.mqtt_password', '');
        $deviceId = (string) config('iot.device_id', 'device1');

        // === [TANDA ESP32] Topic dibaca otomatis dari config/iot.php (.env) ===
        $telemetryTopic = (string) config('iot.topics.telemetry');
        $statusTopic    = (string) config('iot.topics.status');

        $settings = (new ConnectionSettings())
            ->setUsername($username !== '' ? $username : null)
            ->setPassword($username !== '' ? $password : null)
            ->setKeepAliveInterval(30)
            ->setConnectTimeout(10)
            ->setSocketTimeout(5);

        while (true) {
            $client = null;

            try {
                $client = new MqttClient(
                    $host,
                    $port,
                    'laravel-subscriber-' . uniqid()
                );

                $client->connect($settings, true);

                $this->info("Terhubung ke MQTT Broker: {$host}:{$port}");
                $this->info("Subscribe telemetry : {$telemetryTopic}");
                $this->info("Subscribe status    : {$statusTopic}");

                // 1. Terima data sensor dari ESP32 -> Simpan ke tabel sensor_readings
                $client->subscribe($telemetryTopic, function (string $topic, string $message) use ($deviceId) {
                    try {
                        $data = json_decode($message, true);
                        if (! is_array($data)) {
                            $this->error('Pesan telemetry MQTT bukan JSON valid.');
                            return;
                        }

                        // === [TANDA ESP32] Mendukung key 'temperature'/'temp', 'humidity'/'hum', dan nilai ADC langsung ('adc'/'gas_adc'/'gas'/'air_quality') ===
                        $temp = $data['temperature'] ?? $data['temp'] ?? null;
                        $hum  = $data['humidity'] ?? $data['hum'] ?? null;
                        $air  = $data['adc'] ?? $data['gas_adc'] ?? $data['gas'] ?? $data['air_quality'] ?? null;

                        if ($temp !== null && $hum !== null && $air !== null) {
                            SensorReading::create([
                                'device_id'   => $deviceId,
                                'temperature' => (float) $temp,
                                'humidity'    => (float) $hum,
                                'air_quality' => (float) $air,
                            ]);
                            $this->info("Sensor tersimpan: T={$temp}, H={$hum}, ADC={$air}");
                        }

                        // Jika ESP32 menyertakan status relai dalam paket telemetry yang sama, sinkronkan juga!
                        $this->syncActuatorPayload($deviceId, $data);
                    } catch (Throwable $e) {
                        $this->error('Gagal menyimpan sensor: ' . $e->getMessage());
                    }
                }, 0);

                // 2. Terima laporan status aktuator dari ESP32 -> Simpan ke cabinet_controls & actuator_logs
                $client->subscribe($statusTopic, function (string $topic, string $message) use ($deviceId) {
                    try {
                        $data = json_decode($message, true);
                        if (! is_array($data)) {
                            return;
                        }

                        $this->syncActuatorPayload($deviceId, $data);
                        $this->info("Status aktuator tercatat: {$message}");
                    } catch (Throwable $e) {
                        $this->error('Gagal mencatat status aktuator: ' . $e->getMessage());
                    }
                }, 1);

                $client->loop(true);
            } catch (Throwable $e) {
                $this->error('Koneksi MQTT terputus: ' . $e->getMessage());
                $this->warn('Mencoba menghubungkan ulang dalam 5 detik...');
            }

            if ($client !== null) {
                try {
                    $client->disconnect();
                } catch (Throwable) {
                }
            }

            sleep(5);
        }
    }
}
