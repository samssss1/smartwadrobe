# SmartCabinet

SmartCabinet adalah proyek aplikasi pemantauan dan kontrol kabinet pintar. Workspace ini berisi aplikasi mobile Flutter dan API Laravel yang berkomunikasi melalui HTTP/JSON.

> **Status:** prototipe untuk pengembangan/demo. Pembacaan sensor, histori, kontrol otomatis, dan pembayaran masih disimulasikan; belum ada integrasi ESP/MQTT atau payment gateway.

## Isi repositori

```text
smartcabinet/
├── smartcabinet-api/   # REST API Laravel, autentikasi Sanctum
└── smartcabinet_app/   # Aplikasi Flutter
```

Dokumentasi masing-masing komponen:

- [API Laravel](smartcabinet-api/README.md)
- [Aplikasi Flutter](smartcabinet_app/README.md)

### Gambaran arsitektur

```text
Aplikasi Flutter
  ├── Provider: autentikasi dan state dashboard
  ├── ApiService: HTTP/JSON
  └── Laravel API (/api)
        ├── Sanctum: token untuk rute terlindungi
        ├── SQLite: akun pengguna dan status langganan
        └── Cache: pengaturan, kontrol, dan tagihan demo
```

## Fitur saat ini

- Daftar akun dan masuk menggunakan email atau username.
- Dashboard berisi suhu, kelembapan, kualitas udara, serta kontrol LED, Peltier, dan buzzer.
- Mode manual dan otomatis. Mode otomatis saat ini dihitung oleh API berdasarkan pembacaan sensor simulasi dan batas pengaturan.
- Histori sensor dengan pilihan 3, 7, atau 30 hari; akses periode di atas 3 hari dikunci untuk akun non-Pro di aplikasi.
- Pengaturan ambang sensor, profil pengguna, tampilan 3D, dan alur langganan Pro.
- Flutter menyimpan token autentikasi lokal menggunakan `shared_preferences`.

## Teknologi

| Bagian | Teknologi |
|---|---|
| API | PHP ^8.3, Laravel ^13.17, Laravel Sanctum |
| Penyimpanan API bawaan | SQLite; cache Laravel memakai store database |
| Aplikasi | Flutter dan Dart SDK ^3.13.4 |
| State management | Provider |
| HTTP dan penyimpanan lokal | `http`, `shared_preferences` |

## Persiapan lokal

Pastikan PHP 8.3+, Composer, Flutter/Dart sesuai versi di `smartcabinet_app/pubspec.yaml`, serta Node.js/npm tersedia (npm diperlukan untuk build asset Vite API).

### 1. Jalankan API

Buka PowerShell di folder `smartcabinet-api`:

```powershell
cd smartcabinet-api
composer install
Copy-Item .env.example .env
php artisan key:generate
php artisan migrate
php artisan serve
```

Jika file `.env` sudah tersedia, jangan menimpanya dengan `.env.example`; cukup periksa konfigurasi lokalnya. `.env.example` menggunakan SQLite. Jalankan API di `http://localhost:8000`; endpoint API menggunakan awalan `/api`.

Script `composer setup` juga tersedia untuk menyiapkan dependency PHP, `.env`, key, migrasi, dan asset Vite. Script tersebut memerlukan npm.

### 2. Atur alamat API Flutter

Alamat default ada di `smartcabinet_app/lib/core/config.dart`:

- Flutter Web: `http://localhost:8000/api`
- Emulator Android: `http://10.0.2.2:8000/api`
- Target lainnya: `http://127.0.0.1:8000/api`

Untuk perangkat fisik, ubah `overrideBaseUrl` ke alamat IP komputer yang menjalankan API, misalnya `http://192.168.1.10:8000/api`, lalu jalankan server agar menerima koneksi jaringan lokal:

```powershell
cd smartcabinet-api
php artisan serve --host=0.0.0.0
```

Gunakan alamat ini hanya pada jaringan pengembangan yang dipercaya dan pastikan firewall mengizinkan koneksi lokal.

### 3. Jalankan aplikasi Flutter

Buka terminal kedua:

```powershell
cd smartcabinet_app
flutter pub get
flutter run
```

## API yang tersedia

Semua endpoint berada di bawah `/api`. Endpoint selain `register` dan `login` memerlukan autentikasi Sanctum.

| Metode | Endpoint | Keterangan |
|---|---|---|
| `POST` | `/register` | Membuat akun |
| `POST` | `/login` | Masuk dengan email/username dan password |
| `GET` | `/me` | Mendapatkan profil akun saat ini |
| `POST` | `/logout` | Menghapus token aktif |
| `GET` | `/sensors` | Membaca nilai sensor simulasi |
| `GET` | `/controls` | Mendapatkan status kontrol dan mode |
| `PUT` | `/controls/{device}` | Mengubah `led`, `peltier`, atau `buzzer` |
| `PUT` | `/mode` | Mengubah mode `auto` atau `manual` |
| `GET` | `/history?days={3\|7\|30}&sensor={temperature\|humidity\|air_quality}` | Mendapatkan seri dan statistik histori simulasi |
| `GET`, `PUT` | `/settings` | Membaca atau menyimpan ambang sensor |
| `POST` | `/subscription` | Mengaktifkan langganan Pro simulasi |
| `DELETE` | `/subscription` | Membatalkan status Pro |
| `POST` | `/subscription/reset` | Mereset langganan dan tagihan demo |
| `GET` | `/billing` | Mendapatkan tagihan simulasi |

Contoh URL lokal untuk endpoint login: `http://localhost:8000/api/login`.

## Catatan implementasi dan batasan

- `SensorController` menghasilkan nilai sensor sintetis. Belum ada tabel pembacaan sensor atau input dari perangkat.
- `HistoryController` membuat data tren sintetis, bukan membaca histori sensor tersimpan.
- Status kontrol dan pengaturan disimpan melalui cache; cache database menjadi store bawaan. Tagihan juga berada di cache, bukan tabel transaksi.
- Mode otomatis hanya simulasi di sisi API. Kode kontrol menandai integrasi MQTT/ESP sebagai pekerjaan lanjutan.
- Langganan Pro tidak memproses pembayaran sungguhan. Endpoint `/subscription/reset` khusus demo dan sebaiknya tidak tersedia di deployment produksi.
- **Kendala integrasi yang perlu dibereskan:** `ApiService` Flutter saat ini mengirim nilai literal `******` sebagai header `Authorization`, bukan token Sanctum. Akibatnya, permintaan ke endpoint terlindungi kemungkinan gagal autentikasi sampai header mengirim skema `Bearer` dengan token pengguna.
- Tes yang ada masih berupa tes contoh Laravel. Belum ditemukan tes Flutter pada folder `smartcabinet_app/test`.

## Pemeriksaan

Jalankan dari folder API:

```powershell
php artisan test
```

Jalankan dari folder Flutter:

```powershell
flutter analyze
flutter test
```

## Area pengembangan berikutnya

1. Memperbaiki pengiriman token Sanctum dari aplikasi Flutter dan menambahkan tes alur autentikasi.
2. Menentukan perangkat/firmware, protokol, dan skema penyimpanan pembacaan sensor.
3. Mengganti sensor serta histori simulasi dengan data nyata; mengintegrasikan status/perintah perangkat melalui MQTT.
4. Menambahkan pemrosesan pembayaran dan penyimpanan transaksi untuk langganan.
5. Menambah tes API dan Flutter untuk autentikasi, kontrol, pengaturan, histori, dan langganan.
