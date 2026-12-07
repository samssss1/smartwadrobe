<?php

/**
 * =========================================================================
 * [TANDA ESP32] PUSAT KONFIGURASI IOT & TOPIK MQTT
 * =========================================================================
 * Saat kode ESP32 (.ino) sudah siap disambungkan:
 * 1. Cukup sesuaikan nilai di file .env (tanpa perlu build ulang Flutter!):
 *    - MQTT_ENABLED=true
 *    - MQTT_HOST=<IP_Broker_atau_VPS>
 *    - IOT_TOPIC_PREFIX=smartwardrobe   (atau smartcabinet)
 *    - IOT_DEVICE_ID=device1            (atau wardrobe_01 / cabinet01)
 * 2. Atau isi langsung IOT_TOPIC_TELEMETRY, IOT_TOPIC_STATUS, dst. di .env
 *    jika format topic di kode ESP32 berbeda.
 * 3. Konfigurasi ini otomatis dikirim ke aplikasi Flutter saat user Login
 *    (Opsi A), dan dipakai juga oleh `php artisan mqtt:subscribe`.
 * =========================================================================
 */

$prefix   = env('IOT_TOPIC_PREFIX', 'smartwardrobe');
$deviceId = env('IOT_DEVICE_ID', 'device1');

return [
    'mqtt_enabled'  => (bool) env('MQTT_ENABLED', false),
    'mqtt_host'     => env('MQTT_HOST', 'localhost'),
    // Host publik yang dikirim ke aplikasi HP/Browser (jika kosong, pakai mqtt_host)
    'mqtt_public_host' => env('MQTT_PUBLIC_HOST', env('MQTT_HOST', 'localhost')),
    'mqtt_port'     => (int) env('MQTT_PORT', 1883),
    'mqtt_ws_port'  => (int) env('MQTT_WS_PORT', 9001),
    'mqtt_tls'      => (bool) env('MQTT_TLS', false),
    'mqtt_username' => env('MQTT_USERNAME', ''),
    'mqtt_password' => env('MQTT_PASSWORD', ''),

    'device_id'     => $deviceId,
    'topic_prefix'  => $prefix,

    // === [TANDA ESP32] DAFTAR TOPIC MQTT ===
    // Pastikan nama topic di bawah sama dengan yang ada di kode ESP32 (.ino)
    'topics' => [
        // Topic ESP32 mengirim data suhu, kelembapan, kualitas udara/gas
        'telemetry' => env('IOT_TOPIC_TELEMETRY', "{$prefix}/{$deviceId}/telemetry"),

        // Topic ESP32 melaporkan status nyala/mati aktuator & mode
        'status'    => env('IOT_TOPIC_STATUS', "{$prefix}/{$deviceId}/status"),

        // Topic Last-Will / status online ESP32 ("online" / "offline")
        'online'    => env('IOT_TOPIC_ONLINE', "{$prefix}/{$deviceId}/online"),

        // Topic Aplikasi/Backend mengirim perintah kontrol & batas otomatis ke ESP32
        'control'   => env('IOT_TOPIC_CONTROL', "{$prefix}/{$deviceId}/control"),
    ],
];
