# Kontrak MQTT SmartCabinet

Perangkat (4): `lamp` (lampu pijar), `peltier`, `buzzer`, `fan` (exhaust fan). Kunci `led` sudah tidak dipakai. (app mobile <-> broker <-> ESP <-> Laravel)

`{id}` = ID lemari (default `cabinet01`; 1 user = 1 lemari). Semua payload UTF-8.

| Topic | Arah | Payload | QoS | Retain |
|---|---|---|---|---|
| `smartcabinet/{id}/sensor` | ESP -> app, Laravel | `{"temperature":27.5,"humidity":61,"air_quality":118}` tiap ~3 dtk | 0 | tidak |
| `smartcabinet/{id}/status` | ESP -> app, Laravel | `{"lamp":true,"peltier":false,"buzzer":false,"fan":false,"mode":"manual"}` setiap ada perubahan | 1 | **ya** |
| `smartcabinet/{id}/online` | ESP -> app | `online` / `offline` (offline = Last Will saat ESP putus) | 1 | **ya** |
| `smartcabinet/{id}/cmd/lamp` `.../cmd/peltier` `.../cmd/buzzer` `.../cmd/fan` | app -> ESP | `ON` / `OFF` | 1 | tidak |
| `smartcabinet/{id}/config` | app -> ESP | `{"mode":"auto","temp":30,"hum":70,"air":200}` | 1 | **ya** |

## Aturan untuk ESP
1. Satuan: suhu °C, kelembapan %, kualitas udara ppm (angka, boleh desimal).
2. Saat nyala, subscribe `cmd/+` dan `config`, lalu publish `online` dan `status`.
3. Set Last Will: topic `online`, payload `offline`, retain true.
4. **Mode otomatis dijalankan di ESP**: kalau `mode=auto`, ESP mengatur sendiri lalu publish `status`:
   - Peltier nyala kalau suhu > `temp`
   - Buzzer nyala kalau kualitas udara > `air`
   - Exhaust fan nyala kalau kelembapan > `hum`

   Di mode auto, `cmd/peltier`, `cmd/buzzer`, dan `cmd/fan` diabaikan. `cmd/lamp` (lampu pijar) tetap dipakai.
5. Setiap status berubah (karena cmd, config, atau otomatis), ESP publish `status` (app mengoreksi tampilannya dari sini).
6. Simpan `config` terakhir (retained, akan dikirim ulang broker saat ESP reconnect).

## Aturan untuk Laravel (teman backend)
- Subscribe `smartcabinet/+/sensor` dan `smartcabinet/+/status` untuk disimpan ke MongoDB (riwayat 3/7/30 hari, log).
- Endpoint `/api/settings` tetap jadi sumber batas; app yang mem-publish `config` ke ESP setelah Simpan.
- Akun broker: pisahkan user untuk ESP, Laravel, dan app. ACL per `smartcabinet/{id}/#`.

## Broker (VM)
- Port 1883 (MQTT) dan 8883 (TLS) untuk Android/iOS/ESP.
- Port 9001 / wss (WebSocket) hanya perlu kalau app dipakai versi web.
