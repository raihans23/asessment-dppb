# TransiStock — Aplikasi Inventaris & Point of Sale (Flutter)

Aplikasi Flutter (Dart) untuk mengelola produk, distribusi stok dari manager ke kasir,
transaksi penjualan (POS), dan login berbasis token. Semua data diambil dari REST API
milik kelompok (folder [`backend/`](backend)) yang dapat dihosting di hosting publik.

---

## 1. Peta Ketentuan Teknis → Implementasi

| Materi | Implementasi di proyek ini |
|---|---|
| **ListView & GridView** | `lib/screens/product_screen.dart` memakai `ListView.builder`; `lib/screens/product_grid_screen.dart` memakai `GridView.builder`. Data produk dari API (24 item hasil seed, bisa ditambah). Ada **pull-to-refresh**, **pencarian** (debounce 400 ms, query `search` ke API), dan **pagination / infinite scroll** (`page` + `limit` + `meta.total_pages`). |
| **API di-hosting** | Base URL ada di satu file: `lib/config/app_config.dart` (dibaca dari `--dart-define`). Backend PHP+MySQL ada di `backend/` dan siap diunggah ke hosting publik. Data hasil POST/PUT/DELETE tersimpan di database dan terlihat saat di-GET ulang. |
| **Koleksi Postman** | `postman/TransiStock.postman_collection.json` (22 request: Auth, Products, Distributions, Transactions, Referensi). |
| **HTTP & CRUD per anggota** | Package `http`. CRUD lengkap (GET list + detail, POST, PUT/PATCH, DELETE) untuk **3 resource**: `products`, `distributions`, `transactions` — masing-masing punya halaman daftar, halaman detail, form tambah/ubah, konfirmasi hapus, indikator loading, dan pesan gagal. |
| **Parsing ke class model** | `lib/models/` — `product.dart`, `distribution.dart`, `transaction.dart`, `user.dart`, `auth_session.dart`, `paged_result.dart`, `api_options.dart`, `dashboard_stats.dart`, `category.dart`, `pos_data.dart`, `cart_line.dart` (semua `fromJson`). |
| **Tombol coba lagi** | `lib/widgets/error_view.dart` dipakai di dashboard, produk, katalog, transaksi, distribusi, detail transaksi, form distribusi, dan POS. |
| **Validasi form** | `lib/utils/validators.dart` + `Form`/`TextFormField.validator` di form login, produk, distribusi, dan ubah transaksi. |
| **Login & token** | `lib/screens/login_screen.dart` → `AuthService.login()` → `POST /login.php`. Token disimpan dengan `shared_preferences`; `ApiClient` mengirim header `Authorization: Bearer <token>`; logout (`widgets/logout_button.dart`) meminta konfirmasi, mencabut token di server, menghapus token, lalu kembali ke login. |
| **Auto-login** | `lib/screens/splash_screen.dart` memanggil `AuthService.restoreSession()`. |
| **Respons 401 → login** | `ApiClient` mencoba **refresh token** (`POST /refresh.php`) lalu mengulang request sekali; jika gagal, sesi dihapus dan `AppNavigator.toLogin()` mengarahkan ke halaman login. |
| **Refresh token** | `AuthService.refreshSession()` + rotasi refresh token di server (`api_tokens`). |
| **Widget dasar** | `Scaffold`, `AppBar`, `Card`, `ListTile`, `Image.network` (`widgets/product_image.dart`), `Text`, `Icon`, `TextField`, `ElevatedButton`, `OutlinedButton`, `FloatingActionButton`. |
| **Hero & animasi** | `Hero` pada gambar produk (daftar/grid → detail), `TweenAnimationBuilder` di `widgets/stat_card.dart`, `FadeTransition` di splash, `LinearProgressIndicator` saat refresh detail. |
| **Layout** | `Row`, `Column`, `Stack` (banner dashboard), `Expanded`, `Padding` di seluruh halaman; `SingleChildScrollView` + `ConstrainedBox(maxWidth: 640)` pada form. |
| **Responsif tablet / landscape** | `LayoutBuilder`: jumlah kolom `GridView` mengikuti lebar layar (2 kolom di ponsel, 3–5 di tablet/landscape); halaman POS berubah menjadi 2 kolom saat lebar ≥ 840 px. |
| **Navigasi** | Named routes (`lib/utils/app_routes.dart`, `main.dart`) + `Navigator.push`/`pop` sambil **mengirim data** (produk dari daftar → detail → form ubah, distribusi → form ubah, transaksi → form ubah). Menu navigasi utama: `BottomNavigationBar` di `lib/screens/home_screen.dart`. |
| **Alert** | `AlertDialog` untuk konfirmasi hapus produk/distribusi/transaksi, batalkan checkout, dan logout; `SnackBar` untuk umpan balik tambah/ubah/hapus, login gagal, dan error jaringan; `showModalBottomSheet` untuk menu aksi (ubah/hapus) pada halaman distribusi. |
| **≥ 4 halaman** | Splash, Login, Home (Dashboard, Produk, Transaksi, Distribusi), Katalog Grid, Detail Produk, Form Produk, Form Distribusi, Detail Transaksi, Form Transaksi, Keranjang POS. |
| **Kualitas source code** | `lib/` terpisah ke `config/ models/ services/ screens/ utils/ widgets/`; `main.dart` hanya `runApp` + `MaterialApp` + routes; satu halaman per file; semua pemanggilan API di `services/`; `flutter analyze` bersih (0 issue); 35 unit/widget test lulus. |
| **API key tidak di repo publik** | Base URL & kredensial database tidak di-commit: `env.json` dan `backend/config/config.php` ada di `.gitignore`; contohnya disediakan di `env.example.json` dan `backend/config/config.example.php`. |

---

## 2. Struktur Folder

```
.
├── lib/
│   ├── main.dart                 # titik masuk: runApp, MaterialApp, routes
│   ├── config/
│   │   ├── app_config.dart       # base URL API + konstanta aplikasi
│   │   └── app_theme.dart        # tema Material 3
│   ├── models/                   # class model + fromJson
│   │   ├── product.dart, distribution.dart, transaction.dart, user.dart,
│   │   ├── auth_session.dart, paged_result.dart, api_options.dart,
│   │   ├── dashboard_stats.dart, category.dart, pos_data.dart, cart_line.dart
│   ├── services/                 # semua pemanggilan API
│   │   ├── api_client.dart       # HTTP + header Bearer + refresh token + 401
│   │   ├── auth_service.dart     # login, simpan token, refresh, logout
│   │   ├── product_service.dart, distribution_service.dart,
│   │   ├── transaction_service.dart, pos_service.dart,
│   │   ├── option_service.dart, dashboard_service.dart, api_exception.dart
│   ├── screens/                  # satu halaman per file
│   │   ├── splash_screen.dart, login_screen.dart, home_screen.dart,
│   │   ├── dashboard_screen.dart, product_screen.dart, product_grid_screen.dart,
│   │   ├── product_detail_screen.dart, product_form_screen.dart,
│   │   ├── distribution_screen.dart, distribution_form_screen.dart,
│   │   ├── transaction_screen.dart, transaction_detail_screen.dart,
│   │   ├── transaction_form_screen.dart, cart_screen.dart
│   ├── utils/                    # route, navigator, formatter, validator, helper JSON
│   └── widgets/                  # widget dipakai ulang (kartu, error view, gambar, dll.)
├── backend/                      # REST API PHP + MySQL (siap diunggah ke hosting)
│   ├── api/                      # login, refresh, logout, me, products, distributions,
│   │                             # transactions, options, stats, cashier_products
│   ├── config/config.example.php # contoh kredensial database
│   ├── schema.sql                # skema + data awal (24 produk, 4 user, dll.)
│   └── README.md                 # langkah hosting
├── postman/TransiStock.postman_collection.json
├── test/                         # unit + widget test (35 test)
├── env.example.json              # contoh konfigurasi base URL
└── env.json                      # konfigurasi lokal (di-ignore Git)
```

---

## 3. Konfigurasi Base URL (wajib sebelum menjalankan)

Base URL **tidak ditulis di kode**. Nilainya dibaca dari `--dart-define`:

1. Salin contoh konfigurasi:
   ```bash
   cp env.example.json env.json      # Windows: copy env.example.json env.json
   ```
2. Isi `env.json` dengan URL publik API hasil hosting:
   ```json
   {
     "API_BASE_URL": "https://domain-kamu.com/api"
   }
   ```
3. Jalankan aplikasi:
   ```bash
   flutter pub get
   flutter run --dart-define-from-file=env.json
   ```
   Untuk build APK:
   ```bash
   flutter build apk --release --dart-define-from-file=env.json
   ```

> `env.json` sudah ada di `.gitignore` sehingga URL/kredensial asli tidak ikut ke repositori publik.
> Jika `API_BASE_URL` belum diisi, halaman login menampilkan peringatan bahwa base URL belum dikonfigurasi.

### 3.1 Uji coba lokal (sementara, sebelum hosting)

API bisa dijalankan lokal dengan dua cara:

| Cara | URL API | Perintah |
|---|---|---|
| Apache XAMPP (sudah terpasang) | `http://localhost/transistock_api/api` | hidupkan **MySQL + Apache** di XAMPP Control Panel |
| PHP built-in server (tanpa Apache) | `http://localhost:8000/api` | `backend\run_local.bat` (Windows) / `bash backend/run_local.sh` |

Langkah menyiapkan lokal:

1. Import database (sekali saja, butuh MySQL hidup):
   `C:\xampp\mysql\bin\mysql.exe -u root < backend\schema.sql`
   (membuat database `transistock_api` + 24 produk, 4 user, 8 distribusi, 2 transaksi).
2. Pastikan `backend/config/config.php` ada — salin dari `config.example.php`
   (default lokal: host `localhost`, user `root`, password kosong, database `transistock_api`).
3. Pilih file env sesuai target uji:

| Target uji | File env | `API_BASE_URL` |
|---|---|---|
| Chrome / Flutter web / Windows desktop | `env.json` | `http://localhost/transistock_api/api` |
| Emulator Android (AVD) | `env.emulator.json` | `http://10.0.2.2/transistock_api/api` |
| HP fisik via kabel USB | `env.json` + `adb reverse tcp:80 tcp:80` | `http://localhost/transistock_api/api` |
| HP fisik via Wi-Fi yang sama | salin `env.device.example.json` → `env.device.json`, ganti IP PC | `http://192.168.x.x/transistock_api/api` |

4. Jalankan aplikasi:
   ```bash
   flutter run --dart-define-from-file=env.json            # web / desktop / HP via adb reverse
   flutter run --dart-define-from-file=env.emulator.json   # emulator Android
   flutter run --dart-define-from-file=env.device.json     # HP fisik via Wi-Fi
   ```

Catatan:
- Semua `env*.json` (kecuali `env.example.json`) dan `backend/config/config.php` sudah di-ignore Git.
- Untuk HP fisik via Wi-Fi: izinkan Apache di Windows Firewall (port 80) dan pastikan HP satu jaringan dengan PC.
- Ingin mengosongkan data uji? Import ulang `backend/schema.sql`.
- **Sebelum presentasi** ganti `env.json` ke URL publik hasil hosting. Base URL `localhost`, `10.0.2.2`,
  atau IP LAN **tidak memenuhi** syarat wajib "API di-hosting pada URL publik".

---

## 4. Backend API (folder `backend/`)

Backend adalah REST API PHP + MySQL yang melengkapi API mata kuliah lain dengan
**endpoint login bertoken, refresh token, dan CRUD lengkap 3 resource**.

### 4.1 Menjalankan di hosting publik

1. Buat database MySQL di hosting (mis. InfinityFree / cPanel / Railway), lalu import `backend/schema.sql`
   lewat phpMyAdmin (lewati baris `CREATE DATABASE`/`USE` jika database sudah dibuat hosting).
2. Unggah seluruh isi folder `backend/` ke `public_html/` (atau subfolder `api/`).
3. Salin `backend/config/config.example.php` → `backend/config/config.php`, isi host/username/password/nama database.
4. Uji: `https://domain-kamu.com/api/login.php` (POST) harus mengembalikan token.
5. Isi `API_BASE_URL` di `env.json` sesuai URL tersebut.

Detail langkah ada di [`backend/README.md`](backend/README.md).

### 4.2 Akun demo

| Username | Email | Password | Role |
|---|---|---|---|
| `admin` | admin@transistock.test | `admin123` | admin |
| `manager` | manager@transistock.test | `manager123` | manager |
| `kasir` | kasir@transistock.test | `kasir123` | kasir |
| `kasir2` | kasir2@transistock.test | `kasir123` | kasir |

### 4.3 Daftar endpoint

Semua endpoint (kecuali login & refresh) wajib header `Authorization: Bearer ***

| Method | Endpoint | Keterangan |
|---|---|---|
| POST | `/login.php` | Login (`username`/`email` + `password`) → `token`, `refresh_token`, `user` |
| POST | `/refresh.php` | Perbarui access token dengan `refresh_token` (rotasi) |
| POST | `/logout.php` | Cabut token di server |
| GET | `/me.php` | Profil user pemilik token |
| GET | `/products.php` | List produk: `page`, `limit`, `search`, `category_id` + `meta` paginasi |
| GET | `/products.php?id=` | Detail produk |
| POST | `/products.php` | Tambah produk |
| PUT/PATCH | `/products.php?id=` | Ubah produk |
| DELETE | `/products.php?id=` | Hapus produk |
| GET | `/distributions.php` | List distribusi (+ paginasi) |
| GET | `/distributions.php?id=` | Detail distribusi |
| POST | `/distributions.php` | Tambah distribusi (stok gudang berkurang, stok kasir bertambah) |
| PUT/PATCH | `/distributions.php?id=` | Ubah distribusi (stok lama dikembalikan, stok baru diterapkan) |
| DELETE | `/distributions.php?id=` | Hapus distribusi (stok dikembalikan) |
| GET | `/transactions.php` | List transaksi + item (+ paginasi) |
| GET | `/transactions.php?id=` | Detail transaksi |
| POST | `/transactions.php` | Buat transaksi (stok kasir berkurang) |
| PUT/PATCH | `/transactions.php?id=` | Ubah pembayaran & catatan |
| DELETE | `/transactions.php?id=` | Hapus transaksi (stok kasir dikembalikan) |
| GET | `/options.php` | Data dropdown: managers, cashiers, categories, products |
| GET | `/stats.php` | Ringkasan dashboard |
| GET | `/cashier_products.php?cashier_id=` | Daftar kasir + stok produk kasir (POS) |

Format respons: `{ "success": bool, "message": string, "data": ..., "meta": {...} }`.
Respons 401 memakai `code: "TOKEN_EXPIRED"` / `"UNAUTHORIZED"` / `"REFRESH_TOKEN_INVALID"`.

### 4.4 Koleksi Postman

Import `postman/TransiStock.postman_collection.json` ke Postman, ubah variabel `baseUrl`,
lalu jalankan **Auth → Login** (token otomatis tersimpan ke variabel koleksi dan dipakai
oleh seluruh request lain).

---

## 5. Resource CRUD & Pemilik

Setiap anggota kelompok mengerjakan CRUD lengkap untuk 3 resource berikut
(daftar ini juga menjadi acuan pembagian tugas di proposal):

| Resource | Endpoint | Pemilik | Halaman Flutter |
|---|---|---|---|
| Produk | `/products.php` | _(isi nama anggota)_ | `product_screen.dart`, `product_grid_screen.dart`, `product_detail_screen.dart`, `product_form_screen.dart` |
| Distribusi Stok | `/distributions.php` | _(isi nama anggota)_ | `distribution_screen.dart`, `distribution_form_screen.dart` |
| Transaksi | `/transactions.php` | _(isi nama anggota)_ | `transaction_screen.dart`, `transaction_detail_screen.dart`, `transaction_form_screen.dart`, `cart_screen.dart` |

> Ganti teks _(isi nama anggota)_ dengan nama anggota kelompok sebelum dikumpulkan.

---

## 6. Menjalankan & Menguji

```bash
flutter pub get
flutter analyze                       # harus bersih
flutter test                          # 35 test: model, ApiClient (token/401/refresh), AuthService, Login/Product/Form screen
flutter run --dart-define-from-file=env.json
```

Cakupan test:
- `test/models_test.dart` — parsing `fromJson` model, `PagedResult`, formatter, validator.
- `test/api_client_test.dart` — header `Authorization: Bearer`, 401 → refresh → ulang request, refresh gagal → sesi dihapus + `onUnauthorized`, pesan error server, error jaringan.
- `test/auth_service_test.dart` — login menyimpan token, login gagal, auto-login, refresh token kedaluwarsa, logout menghapus token.
- `test/login_screen_test.dart` — validasi form kosong, login sukses → home, login gagal → SnackBar.
- `test/product_screen_test.dart` — `ListView.builder` dari API, `ErrorView` + tombol "Coba Lagi", infinite scroll (halaman berikutnya dimuat saat digulir), konfirmasi `AlertDialog` sebelum DELETE.
- `test/product_form_screen_test.dart` — validasi form kosong, submit form mengirim `POST /products.php` dengan payload benar dan mengembalikan produk hasil simpan.
- `test/distribution_form_screen_test.dart` — validasi jumlah melebihi stok gudang, `POST /distributions.php`, dan mode ubah memuat detail lewat `GET /distributions.php?id=`.

---

## 7. Sumber & Referensi

- Tidak memakai template aplikasi dari internet; seluruh kode ditulis sendiri oleh kelompok.
- Referensi dokumentasi resmi: [Flutter docs](https://docs.flutter.dev/), [`http` package](https://pub.dev/packages/http), [`shared_preferences`](https://pub.dev/packages/shared_preferences), [Material 3 widgets](https://docs.flutter.dev/ui/widgets/material).
- Gambar produk pada data seed memakai layanan placeholder publik `https://picsum.photos` (bukan aset milik proyek).
- API dasar (produk, distribusi, transaksi) berasal dari proyek mata kuliah lain kelompok; endpoint login/token, refresh, pagination, dan CRUD lengkap ditambahkan di `backend/` dan dilaporkan ke dosen.

## Perubahan Role Manager (Dashboard & Routing)

- `lib/screens/manager_dashboard_screen.dart` — Dashboard terpisah khusus role `manager` (ringkasan metrik, loading, error state, dan akses modul CRUD).
- `lib/screens/login_screen.dart` — Pengalihan setelah login berdasarkan role pengguna ke dashboard manager atau halaman utama.
- `lib/utils/app_routes.dart` — Penambahan konstanta route untuk dashboard manager.
- `lib/main.dart` — Registrasi route dashboard manager pada `MaterialApp`.

> Catatan: periksa `git status` dan `git diff --stat` sebelum commit agar file terdampak lain (seperti `dashboard_screen.dart`, `product_screen.dart`, `splash_screen.dart`, atau `test/login_screen_test.dart`) hanya dicantumkan jika memang ikut diperbaiki[cite: 2, 3, 4].