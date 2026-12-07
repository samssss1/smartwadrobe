# Panduan Penyesuaian Kode ESP32 & Topologi 3 Node Docker

Dokumen ini menandai **bagian mana saja yang perlu disesuaikan** ketika kode program **ESP32 (`.ino`)** sudah siap disambungkan, serta cara menjalankan sistem baik di **lokal** maupun di **VPS (3 Node Docker)**.

---

## 1. Titik Penyesuaian dengan Kode ESP32 (`[TANDA ESP32]`)

Seluruh pengaturan koneksi & topic MQTT sekarang **terpusat di Backend** dan **otomatis dikirim ke aplikasi Flutter saat user Login (Opsi A)**.

### A. Nama Topic & Kredensial Broker (Cukup Ubah di `.env` — Tanpa Build Ulang Flutter!)
Buka file `smartcabinet-api/.env` (atau `config/iot.php`):

```env
MQTT_ENABLED=true
MQTT_HOST=<IP_Broker_MQTT_atau_VPS>
MQTT_PORT=1883
MQTT_WS_PORT=9001
MQTT_USERNAME=smartwardrobe
MQTT_PASSWORD=123

IOT_TOPIC_PREFIX=smartwardrobe
IOT_DEVICE_ID=device1
```

Secara bawaan menghasilkan 4 topic berikut:
- **Telemetry (ESP32 ➔ Broker):** `smartwardrobe/device1/telemetry`
- **Status Aktuator (ESP32 ➔ Broker):** `smartwardrobe/device1/status`
- **Status Online (ESP32 ➔ Broker):** `smartwardrobe/device1/online`
- **Perintah Kontrol & Mode (App/Backend ➔ ESP32):** `smartwardrobe/device1/control`

> Jika nama topic di kode `.ino` berbeda (misal `smartcabinet/cabinet01/sensor`), cukup isi variabel `IOT_TOPIC_TELEMETRY`, `IOT_TOPIC_STATUS`, `IOT_TOPIC_ONLINE`, dan `IOT_TOPIC_CONTROL` di `smartcabinet-api/.env`.

### B. Format JSON Data Sensor & Kontrol (Jika Key di `.ino` Berbeda)
Backend & aplikasi Flutter **sudah mendukung otomatis kedua variasi nama key**:
- **Suhu:** `"temperature"` maupun `"temp"`
- **Kelembapan:** `"humidity"` maupun `"hum"`
- **Kualitas Udara / Gas:** `"air_quality"` maupun `"gas"`
- **Status Perangkat:** `"lamp"` (atau `"led"`), `"peltier"`, `"buzzer"`, `"fan"`, dan `"mode"` (`"auto"` / `"manual"`).

Jika format perintah kontrol di `.ino` memakai skema lain (misal string `"ON"`/`"OFF"` per sub-topic, bukan JSON `{"lamp": true}`), cukup cek tanda komentar `// === [TANDA ESP32] ===` di **3 file** berikut:
1. `smartcabinet-api/config/iot.php`
2. `smartcabinet-api/app/Console/Commands/MqttSubscribe.php`
3. `smartcabinet_app/lib/services/mqtt_service.dart` (fungsi `sendCommand` & `sendConfig`)

---

## 2. Cara Menjalankan di Lokal (Tanpa Klik Laragon)
Cukup klik 2x file **`start-smartcabinet.bat`** di folder utama:
- Otomatis menyalakan mesin **MySQL 8.0** di background (jika belum hidup),
- Menjalankan **Aplikasi Web + API Laravel** satu pintu di `http://localhost:8000`.

---

## 3. Cara Deploy ke 1 VPS (Topologi 3 Node Docker)
Saat VPS Linux sudah siap nanti:
1. Upload seluruh folder proyek ke VPS.
2. Jalankan:
   ```bash
   VPS_PUBLIC_HOST=<IP_PUBLIK_VPS> docker compose up -d --build
   ```
3. Otomatis berjalan 3 Node sesuai diagram topologi:
   - **`node1-backend`:** Web App + REST API Laravel (`:8000`) + worker `mqtt:subscribe`
   - **`node2-database`:** MySQL 8.4 (jaringan privat internal)
   - **`node3-mqtt` & `node3-backup`:** Broker Mosquitto (`:1883` & `:9001`) + Cron Backup `mysqldump` otomatis ke folder volume `/backups`.
