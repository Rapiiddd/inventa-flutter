# INVENTA Mobile

Aplikasi Flutter untuk sistem inventaris dan peminjaman alat UKM mahasiswa **Politeknik Negeri Semarang (Polines)**.

---

## Daftar Isi

- [Prasyarat](#prasyarat)
- [Struktur Proyek](#struktur-proyek)
- [Konfigurasi Base URL API](#konfigurasi-base-url-api)
- [Konfigurasi Backend Laravel (.env)](#konfigurasi-backend-laravel-env)
- [Menjalankan Aplikasi](#menjalankan-aplikasi)
- [Izin Android](#izin-android)
- [Endpoint API](#endpoint-api)

---

## Prasyarat

| Alat | Versi Minimum |
|------|---------------|
| Flutter SDK | ≥ 3.4.0 |
| Dart SDK | ≥ 3.4.0 |
| Android Studio / VS Code | Terbaru |
| Laravel Backend | ≥ 10.x |
| PHP | ≥ 8.1 |

---

## Struktur Proyek

```
lib/
├── main.dart                        # Entry point & konfigurasi AuthService
├── screens/
│   ├── login_page.dart
│   ├── register_page.dart
│   ├── otp_page.dart
│   ├── katalog_page.dart
│   ├── detail_alat_page.dart
│   ├── form_pengajuan_pinjam_page.dart
│   ├── profil_page.dart
│   ├── edit_profil_page.dart
│   ├── ganti_kata_sandi_page.dart
│   ├── kata_sandi_berhasil_page.dart
│   └── forgot_password.dart
└── services/
    ├── auth_service.dart            # HTTP client ke Laravel API
    ├── session_service.dart         # Manajemen sesi (SharedPreferences)
    └── foto_profil_service.dart
```

---

## Konfigurasi Base URL API

Konfigurasi `baseUrl` dilakukan di file [`lib/main.dart`](lib/main.dart) pada baris berikut:

```dart
// final _authService = AuthService(baseUrl: 'http://127.0.0.1:8000/api');
final _authService = AuthService(baseUrl: 'http://192.168.1.15:8000/api');
```

### Pilih URL sesuai skenario pengujian:

| Skenario | URL yang Digunakan | Keterangan |
|----------|-------------------|------------|
| **Android Emulator** | `http://10.0.2.2:8000/api` | Emulator Android memetakan `10.0.2.2` ke `localhost` komputer host |
| **Device Fisik (HP)** | `http://192.168.1.15:8000/api` | Ganti dengan IP komputer di jaringan WiFi yang sama |
| **Localhost (web/desktop)** | `http://127.0.0.1:8000/api` | Hanya untuk Flutter web atau desktop di komputer yang sama |
| **Server Produksi** | `https://api.domain-anda.com/api` | Gunakan HTTPS untuk produksi |

> [!IMPORTANT]
> **Device fisik** dan **backend Laravel** harus berada dalam **jaringan WiFi yang sama**.
> Jalankan `ipconfig` (Windows) atau `ip addr` / `ifconfig` (Linux/macOS) di komputer untuk mendapatkan IP yang benar.

> [!NOTE]
> Untuk Android Emulator, gunakan `10.0.2.2` — bukan `localhost` atau `127.0.0.1`,
> karena emulator memiliki network stack sendiri yang terpisah dari komputer host.

### Cara mengganti URL:

1. Buka [`lib/main.dart`](lib/main.dart)
2. Komentari baris yang tidak digunakan dan aktifkan baris yang sesuai:

```dart
// ✅ Untuk Android Emulator
// final _authService = AuthService(baseUrl: 'http://10.0.2.2:8000/api');

// ✅ Untuk device fisik — sesuaikan IP dengan komputer Anda
final _authService = AuthService(baseUrl: 'http://192.168.1.15:8000/api');

// ✅ Untuk Flutter web / desktop di komputer yang sama
// final _authService = AuthService(baseUrl: 'http://127.0.0.1:8000/api');
```

---

## Konfigurasi Backend Laravel (`.env`)

File `.env` berada di root direktori proyek Laravel. Berikut contoh konfigurasi lengkap termasuk pengaturan email untuk pengiriman OTP:

# ─── Konfigurasi Email untuk OTP ──────────────────────────────────────────────

# SMTP Gmail
MAIL_MAILER=smtp
MAIL_HOST=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=emailkamu@gmail.com
MAIL_PASSWORD=xxxx_xxxx_xxxx_xxxx
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS=emailkamu@gmail.com
MAIL_FROM_NAME="${APP_NAME}"

# ─── Sanctum (token API) ──────────────────────────────────────────────────────
SANCTUM_STATEFUL_DOMAINS=localhost,127.0.0.1,ip server kamu

SESSION_DRIVER=database
SESSION_LIFETIME=120

CACHE_STORE=database
QUEUE_CONNECTION=sync
```

> [!NOTE]
> **Gmail — App Password**: Jika akun Gmail menggunakan 2FA, buat *App Password* khusus di
> [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords) lalu isikan ke `MAIL_PASSWORD`.
> Jangan gunakan password Gmail utama.

### Format Email Mahasiswa (Polines)

Aplikasi ini hanya menerima email domain resmi Polines:

```
# Format email mahasiswa Polines
nama.<nim>@mhs.polines.ac.id

# Contoh:
raffael.4.33.22.0.001@mhs.polines.ac.id

```

> [!IMPORTANT]
> Validasi domain email (`@polines.ac.id` atau `@mhs.polines.ac.id`) diterapkan di sisi backend Laravel.

---

## Menjalankan Aplikasi

### 1. Install dependensi Flutter

```bash
flutter pub get
```

### 2. Jalankan server Laravel

```bash
# Di direktori proyek Laravel
php artisan serve --host=0.0.0.0 --port=8000
```

> Gunakan `--host=0.0.0.0` agar server dapat diakses dari device fisik di jaringan yang sama.

### 3. Sesuaikan `baseUrl` di `main.dart`

Lihat bagian [Konfigurasi Base URL API](#konfigurasi-base-url-api) di atas.

### 4. Jalankan aplikasi Flutter

```bash
# Emulator
flutter run

# Device fisik tertentu
flutter run -d <device-id>

# Lihat daftar device
flutter devices
```

---

## Izin Android

Izin berikut sudah dikonfigurasi di [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml):

```xml
<!-- Akses internet untuk koneksi ke API -->
<uses-permission android:name="android.permission.INTERNET" />

<!-- Izinkan HTTP (non-HTTPS) untuk development lokal -->
<application
    android:usesCleartextTraffic="true"
    ...>
```

> [!WARNING]
> `android:usesCleartextTraffic="true"` diperlukan selama development karena server lokal menggunakan HTTP (bukan HTTPS).
> **Nonaktifkan** atribut ini atau batasi hanya ke domain tertentu sebelum rilis ke produksi.

---

## Endpoint API

Semua endpoint berada di bawah `baseUrl` yang dikonfigurasi (contoh: `http://192.168.1.15:8000/api`).

| Method | Endpoint | Deskripsi |
|--------|----------|-----------|
| `POST` | `/login` | Login, mengembalikan `access_token` dan `user` |
| `POST` | `/register` | Daftar akun baru, mengembalikan email untuk verifikasi OTP |
| `POST` | `/register/verify` | Verifikasi kode OTP pendaftaran |
| `POST` | `/register/resend` | Kirim ulang kode OTP |
| `GET`  | `/prodi` | Daftar program studi |

### Contoh Request & Response

#### `POST /login`

```json
// Request body
{
  "email": "raffael.4.33.22.0.001@mhs.polines.ac.id",
  "password": "password123",
  "device_name": "inventa-mobile"
}

// Response sukses (200)
{
  "access_token": "1|abcdefghijklmnop...",
  "token_type": "Bearer",
  "user": {
    "id": 1,
    "nama": "Raffael Deannova",
    "nim": "4.33.22.0.001",
    "email": "raffael.4.33.22.0.001@mhs.polines.ac.id",
    "no_hp": "08123456789",
    "prodi_id": 3
  }
}
```

#### `POST /register`

```json
// Request body
{
  "nama": "Raffael Deannova",
  "nim": "4.33.22.0.001",
  "email": "raffael.4.33.22.0.001@mhs.polines.ac.id",
  "no_hp": "08123456789",
  "password": "password123",
  "prodi_id": 3
}

// Response sukses (201)
{
  "message": "OTP telah dikirim ke email Anda."
}
```

#### `POST /register/verify`

```json
// Request body
{
  "email": "raffael.4.33.22.0.001@mhs.polines.ac.id",
  "otp": "123456"
}

// Response sukses (200 / 201)
{
  "message": "Akun berhasil diverifikasi."
}
```

---

## Dependensi Utama

| Package | Versi | Kegunaan |
|---------|-------|----------|
| `http` | ^1.2.2 | HTTP client ke Laravel API |
| `shared_preferences` | ^2.5.6 | Penyimpanan sesi lokal |
| `google_fonts` | ^6.2.1 | Tipografi Plus Jakarta Sans |
| `image_picker` | ^1.2.4 | Unggah foto profil |

---
