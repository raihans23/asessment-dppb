# TransiStock API (Backend PHP + MySQL)

REST API untuk aplikasi Flutter TransiStock. Berisi endpoint login bertoken,
refresh token, dan CRUD lengkap untuk `products`, `distributions`, dan `transactions`.

## 1. Struktur

```
backend/
├── api/
│   ├── bootstrap.php          # CORS, koneksi DB, helper response, auth token
│   ├── login.php              # POST  -> token + refresh_token + user
│   ├── refresh.php            # POST  -> rotasi token
│   ├── logout.php             # POST  -> cabut token
│   ├── me.php                 # GET   -> profil user
│   ├── products.php           # GET list/detail, POST, PUT/PATCH, DELETE
│   ├── distributions.php      # GET list/detail, POST, PUT/PATCH, DELETE
│   ├── transactions.php       # GET list/detail, POST, PUT/PATCH, DELETE
│   ├── options.php            # GET   -> data dropdown form
│   ├── stats.php              # GET   -> ringkasan dashboard
│   └── cashier_products.php   # GET   -> daftar kasir + stok kasir (POS)
├── config/
│   ├── config.example.php     # contoh kredensial database (di-commit)
│   └── config.php             # kredensial asli (di-ignore Git)
├── schema.sql                 # skema + data awal
└── README.md
```

## 2. Menjalankan di komputer (XAMPP/Laragon)

```bash
# 1. Import database (butuh MySQL/MariaDB aktif)
mysql -u root -p < schema.sql

# 2. Salin konfigurasi lalu sesuaikan bila perlu
cp config/config.example.php config/config.php

# 3A. Pakai Apache XAMPP: letakkan folder ini di htdocs, mis. C:\xampp\htdocs\transistock_api
#     URL API menjadi: http://localhost/transistock_api/api
# 3B. Tanpa Apache: jalankan PHP built-in server dari folder ini
#     Windows : run_local.bat
#     Linux/mac: bash run_local.sh
#     URL API menjadi: http://localhost:8000/api
```

Uji cepat:

```bash
curl -X POST http://localhost/transistock_api/api/login.php \
  -H "Content-Type: application/json" \
  -d '{"username":"kasir","password":"kasir123"}'
```

## 3. Menghosting ke hosting publik (gratis/murah)

Contoh: **InfinityFree / cPanel** (PHP + MySQL) atau **Railway / Render** (butuh container PHP+MySQL).

1. **Buat database MySQL** di panel hosting, catat host, nama database, username, password.
2. **Import `schema.sql`** lewat phpMyAdmin.
   - Jika hosting sudah menyediakan database, lewati baris `CREATE DATABASE ...` dan `USE ...`
     di bagian atas file, lalu pilih database kamu sebelum menekan Import.
3. **Unggah** seluruh isi folder `backend/` ke `public_html/` (atau subfolder, mis. `public_html/api/`).
4. **Buat `config/config.php`** (salin dari `config.example.php`) dan isi kredensial database hosting.
   - Jika hosting mendukung Environment Variables (Railway/Render), kamu boleh tidak membuat
     `config.php` dan cukup mengisi `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD`, `DB_DATABASE`.
5. **Uji endpoint login** di browser/Postman:
   `https://domain-kamu.com/api/login.php` (POST, body JSON `{"username":"kasir","password":"kasir123"}`).
   Harus muncul `{"success":true,...,"data":{"token":"..."}}`.
6. **Isi `API_BASE_URL`** di `env.json` aplikasi Flutter dengan `https://domain-kamu.com/api`.

Catatan hosting:
- Pastikan PHP versi 8.0+ (proyek ini memakai `mixed`, `never`, `str_contains`-style modern syntax).
- Jika API diletakkan di subfolder, `API_BASE_URL` harus ikut menyertakan subfolder tersebut.
- CORS sudah diaktifkan (`Access-Control-Allow-Origin: *`) di `api/bootstrap.php`.

## 4. Autentikasi

1. `POST /login.php` → dapat `token` (access token, berlaku 1 jam) dan `refresh_token` (30 hari).
2. Semua endpoint lain memakai header `Authorization: Bearer <token>`.
3. Token kedaluwarsa → server membalas `401` dengan `code: "TOKEN_EXPIRED"`.
4. `POST /refresh.php` dengan `refresh_token` → access token baru + refresh token baru
   (refresh token lama dicabut).
5. `POST /logout.php` → token dicabut di server.

Token disimpan di tabel `api_tokens` dalam bentuk **hash SHA-256**, bukan teks asli.

## 5. Akun demo

| Username | Email | Password | Role |
|---|---|---|---|
| admin | admin@transistock.test | admin123 | admin |
| manager | manager@transistock.test | manager123 | manager |
| kasir | kasir@transistock.test | kasir123 | kasir |
| kasir2 | kasir2@transistock.test | kasir123 | kasir |

## 6. Catatan perubahan dari API mata kuliah lain

- Ditambahkan endpoint `login.php`, `refresh.php`, `logout.php`, `me.php`, `options.php`,
  `stats.php`, dan tabel `api_tokens`.
- `products.php`: ditambahkan detail (`?id=`), pagination (`page`, `limit`, `meta`),
  kolom `image_url`, dan validasi yang lebih lengkap.
- `distributions.php`: ditambahkan `PUT/PATCH` dan `DELETE` (stok gudang & stok kasir
  disesuaikan kembali secara transaksional).
- `transactions.php`: ditambahkan detail (`?id=`), pagination, `PUT/PATCH` (pembayaran &
  catatan), dan `DELETE` (stok kasir dikembalikan).
- Semua endpoint kini wajib token (kecuali login & refresh).
