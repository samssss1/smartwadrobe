# SmartCabinet API

REST API untuk aplikasi SmartCabinet. API ini dibuat dengan Laravel dan digunakan oleh aplikasi Flutter di folder `smartcabinet_app`.

Untuk gambaran keseluruhan monorepo dan setup aplikasi Flutter, lihat [README utama](../README.md).

## Stack

- PHP `^8.3`
- Laravel `^13.17`
- Laravel Sanctum `^4.0` untuk autentikasi token
- SQLite sebagai database bawaan
- Laravel cache store `database` sebagai konfigurasi bawaan

## Menjalankan secara lokal

Pastikan PHP, Composer, dan Node.js/npm tersedia. Dari folder `smartcabinet-api`:

```powershell
composer install
Copy-Item .env.example .env
php artisan key:generate
php artisan migrate
php artisan serve
```

Jika `.env` sudah ada, jangan menimpanya; gunakan konfigurasi yang ada. `.env.example` menggunakan SQLite. API berjalan secara default di `http://localhost:8000`, dengan endpoint di bawah prefix `/api`.

Untuk langkah setup monorepo lengkap, konfigurasi alamat API pada Flutter, dan penggunaan perangkat fisik, lihat bagian [Persiapan lokal](../README.md#persiapan-lokal) di README utama.

## Autentikasi

`POST /api/register` dan `POST /api/login` adalah endpoint publik. Login menerima `login` berisi email atau username, dan `password`.

Endpoint lainnya memerlukan token Sanctum di header `Authorization`. Gunakan skema Bearer dan token yang dikembalikan oleh endpoint login.

```http
Accept: application/json
```

Registrasi memerlukan `name`, `username`, `email`, dan `password`. Password minimal 8 karakter dan harus memiliki huruf besar, huruf kecil, angka, serta simbol.

## Endpoint

Semua endpoint berikut memiliki prefix `/api`.

| Metode | Endpoint | Keterangan |
|---|---|---|
| `POST` | `/register` | Membuat akun dan mengembalikan token |
| `POST` | `/login` | Masuk menggunakan email atau username |
| `GET` | `/me` | Profil pengguna yang sedang masuk |
| `POST` | `/logout` | Menghapus token aktif |
| `GET` | `/sensors` | Pembacaan sensor saat ini (simulasi) |
| `GET` | `/controls` | Status perangkat dan mode saat ini |
| `PUT` | `/controls/{device}` | Mengubah status `led`, `peltier`, atau `buzzer`; body: `{"state": true}` |
| `PUT` | `/mode` | Mengubah mode; body: `{"mode": "auto"}` atau `{"mode": "manual"}` |
| `GET` | `/history?days={3\|7\|30}&sensor={temperature\|humidity\|air_quality}` | Seri dan statistik histori simulasi |
| `GET` | `/settings` | Membaca ambang sensor pengguna |
| `PUT` | `/settings` | Memperbarui ambang `temperature`, `humidity`, dan `air_quality` |
| `POST` | `/subscription` | Mengaktifkan status Pro simulasi |
| `DELETE` | `/subscription` | Membatalkan status Pro |
| `POST` | `/subscription/reset` | Mereset status Pro dan tagihan demo |
| `GET` | `/billing` | Membaca tagihan simulasi |

Nilai ambang yang diterima `PUT /settings`: suhu `15–45`, kelembapan `30–90`, dan kualitas udara `50–500` (semuanya integer).

## Penyimpanan dan status fitur

- Akun pengguna dan status Pro disimpan pada tabel `users`.
- Status kontrol, mode, pengaturan, dan data tagihan demo disimpan di cache, bukan di tabel aplikasi khusus.
- `GET /sensors` mengembalikan pembacaan sintetis; belum ada input perangkat.
- `GET /history` menghasilkan seri data sintetis; belum membaca rekaman sensor tersimpan.
- Mode otomatis menghitung status Peltier dan buzzer dari pembacaan simulasi dan ambang pengguna. Perintah MQTT ke ESP belum diimplementasikan.
- Langganan dan tagihan hanya simulasi, tanpa payment gateway. `/subscription/reset` ditujukan untuk demo dan tidak semestinya tersedia untuk penggunaan produksi.

> **Catatan integrasi Flutter:** klien Flutter mengirim header `Authorization` dengan skema `Bearer` dan token Sanctum yang sah pada setiap permintaan ke endpoint terlindungi.

## Tes

Jalankan tes API dari folder ini:

```powershell
php artisan test
```

Tes yang tersedia saat ini masih berupa tes contoh Laravel; endpoint SmartCabinet belum memiliki cakupan tes khusus.
