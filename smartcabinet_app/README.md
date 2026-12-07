# SmartCabinet App

Aplikasi Flutter untuk memantau data kabinet pintar, mengatur perangkat, dan mengelola akun SmartCabinet. Aplikasi menggunakan API Laravel di folder `smartcabinet-api`.

Untuk arsitektur, daftar endpoint, setup backend, dan status integrasi perangkat, lihat [README utama](../README.md) dan [README API](../smartcabinet-api/README.md).

## Fitur aplikasi

- Autentikasi dan penyimpanan token lokal menggunakan `shared_preferences`.
- Dashboard sensor suhu, kelembapan, dan kualitas udara, dengan polling setiap 3 detik.
- Kontrol LED, Peltier, dan buzzer dalam mode manual atau otomatis.
- Grafik histori sensor untuk 3, 7, atau 30 hari.
- Pengaturan ambang sensor, profil, tampilan 3D, dan halaman langganan Pro.

Data sensor, histori, serta alur pembayaran saat ini masih berupa simulasi backend. Koneksi ke endpoint terlindungi juga memerlukan perbaikan header token Sanctum di klien; detailnya ada di [README API](../smartcabinet-api/README.md#autentikasi).

## Persiapan

Pasang Flutter dan Dart yang memenuhi constraint SDK di `pubspec.yaml`, lalu siapkan serta jalankan backend mengikuti [panduan setup monorepo](../README.md#persiapan-lokal).

Atur `AppConfig.overrideBaseUrl` di `lib/core/config.dart` jika alamat backend tidak sesuai default. Alamat bawaan:

- Flutter Web: `http://localhost:8000/api`
- Emulator Android: `http://10.0.2.2:8000/api`
- Target lainnya: `http://127.0.0.1:8000/api`

Untuk perangkat fisik, gunakan alamat IP komputer yang menjalankan backend.

## Menjalankan aplikasi

Dari folder `smartcabinet_app`:

```powershell
flutter pub get
flutter run
```

Pilih target yang tersedia, misalnya emulator Android atau browser web.

## Pemeriksaan

```powershell
flutter analyze
```

Belum ada tes Flutter di folder `test`.
