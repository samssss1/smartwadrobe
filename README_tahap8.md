# Tahap 8: Lampu Pijar + Exhaust Fan (4 tombol)

Paket ini SUDAH MENCAKUP Tahap 7 (MQTT), jadi cukup pasang paket ini saja.

## Perubahan
- Tombol "Lampu LED" diganti **Lampu Pijar** (kunci `lamp`).
- Tombol baru **Exhaust Fan** (kunci `fan`). Total 4 tombol: Peltier, Buzzer, Lampu Pijar, Exhaust Fan.
- Mode Otomatis: Peltier (suhu), Buzzer (kualitas udara), Exhaust Fan (kelembapan > batas di Pengaturan) diatur sistem dan terkunci. Lampu Pijar tetap manual.
- 3D View: 4 tombol (2x2), cahaya lemari jadi kuning hangat saat lampu pijar menyala, garis aliran udara saat fan menyala.
- Laravel: perangkat `lamp` dan `fan`; data lama `led` otomatis dipindah ke `lamp`.
- Kontrak MQTT dan simulator ESP ikut diperbarui.

## Cara pasang
1. Isi folder `lib/` -> `C:\Projek\smartcabinet\smartcabinet_app\lib\` (Replace).
2. Isi folder `laravel/` -> `C:\Projek\smartcabinet\smartcabinet-api\` (Replace). Hanya 1 file: `ControlController.php`.
3. Di folder app:
   ```powershell
   flutter pub add mqtt_client
   flutter run -d chrome
   ```
4. `tools/`, `dev/`, `docs/` bukan bagian app (simulator ESP, broker lokal, kontrak topic).

## Cek
- Dashboard menampilkan 4 kartu kontrol.
- Aktifkan Mode Otomatis: Peltier, Buzzer, Exhaust Fan terkunci; Lampu Pijar masih bisa ditekan.
- Di Pengaturan, turunkan batas kelembapan di bawah angka di Dashboard (mis. 50%), Simpan: Exhaust Fan menyala sendiri di mode otomatis.

## Catatan
- Perangkat lain kaitannya: ESP harus memakai kunci baru `lamp` dan `fan` (lihat docs/kontrak-mqtt.md).
- Kode Tahap 7/8 belum dikompilasi oleh aku. Kalau ada error merah, kirim pesannya.
