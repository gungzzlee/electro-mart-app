<div align="center">
  <img src="./assets/logo/gung-mart-logo-a.svg" alt="Logo GUNG MART Admin" width="76" height="96" />
  <h1>GUNG MART Admin — Aplikasi Mobile Panel Admin</h1>
  <p>
    Aplikasi mobile panel admin resmi <strong>GUNG MART</strong> berbasis <strong>Flutter Material 3</strong>
    dan <strong>Supabase</strong> untuk mengelola katalog produk, stok, kampanye diskon, voucher, pesanan,
    klaim retur/refund, pelanggan, analitik, serta chat pembeli secara real-time.
  </p>
</div>

---

## Deskripsi Project

**`electro-mart-app`** (`gung_mart_admin`) adalah aplikasi mobile admin (Android, iOS, serta mendukung target Web & Desktop) yang terhubung langsung dengan database Supabase dan backend API [`electro-mart-web`](../electro-mart-web). Aplikasi ini dirancang khusus untuk operasional toko oleh akun berstatus `role = 'admin'` yang aktif, sekaligus mendukung *Mock Mode* untuk pengujian unit & widget lokal tanpa koneksi server.

---

## Preview / Screenshot Aplikasi

<div align="center">
  <img src="./assets/logo/konsep-logo-gung-mart.svg" alt="Konsep Identitas Visual GUNG MART" width="680" />
</div>

> **Catatan Screenshot:** Simpan tangkapan layar aplikasi di folder `docs/screenshots/` (atau sesuaikan path gambar di bawah) untuk menampilkan preview tampilan mobile.

| Layar | Preview |
|---|---|
| Login Admin (`/login`) | `![Login Admin](./docs/screenshots/login.png)` *(ganti dengan screenshot)* |
| Dashboard & Analitik (`/dashboard`, `/analitik`) | `![Dashboard & Analitik](./docs/screenshots/dashboard-analytics.png)` *(ganti dengan screenshot)* |
| Manajemen Produk & Diskon (`/produk`, `/produk/diskon`) | `![Produk & Diskon](./docs/screenshots/products-discounts.png)` *(ganti dengan screenshot)* |
| Detail Pesanan, Retur & Chat (`/pesanan/:id`, `/retur/:id`, `/chat/:id`) | `![Pesanan, Retur & Chat](./docs/screenshots/orders-returns-chat.png)` *(ganti dengan screenshot)* |

---

## Video Demo YouTube

- **Demo Aplikasi Mobile Admin**: [Tonton Video Demo di YouTube](https://www.youtube.com/watch?v=GANTI_DENGAN_ID_VIDEO_DEMO) *(ganti dengan link video YouTube Anda)*

---

## Daftar Fitur Utama

- **Autentikasi & Profil Admin** (`/login`, `/profil`):
  - Login khusus akun `role = 'admin'` dan `is_active = true` (sesi ditolak otomatis jika bukan admin aktif).
  - Fitur *Lupa Password Admin*, ubah data profil (nama & nomor telepon), ganti password, dan logout.
- **Dashboard & Analitik Penjualan** (`/dashboard`, `/analitik`):
  - Kartu KPI omzet, total pesanan, perlu diproses, dan stok menipis (ketuk langsung menuju filter stok menipis), daftar 5 pesanan terbaru, serta sinkronisasi **Supabase Realtime**.
  - Filter analitik **Hari ini / Minggu / Bulan** berbasis `DateTime.now()`, perhitungan omzet bersih (dikurangi klaim `refund` berstatus `Selesai`), grafik penjualan 7 hari, produk terlaris, serta ekspor **Laporan Penjualan PDF multi-halaman** dan **CSV (UTF-8 BOM)**.
- **Manajemen Katalog Produk & Kategori** (`/produk`, `/produk/tambah`, `/produk/:id/edit`, `/produk/kategori`):
  - Pencarian produk, filter stok menipis, chip kategori, filter arsip, dan indikator diskon live.
  - Tambah/edit/hapus produk dengan upload foto ke Supabase Storage (`product-images`), berat pengiriman (`weightGrams`), tag banner (`bannerTag`), status unggulan (`featured`), baris spesifikasi dinamis, dan arsip produk.
  - Manajemen kategori (tambah, ubah, hapus dengan proteksi kategori yang masih memiliki produk).
- **Kampanye Diskon, Kode Voucher & Moderasi Ulasan** (`/produk/diskon`, `/produk/ulasan`):
  - Buat, edit, aktif/nonaktifkan, hapus, dan broadcast promo langsung dari kampanye diskon.
  - Kelola kode voucher (`fixed`, `percent`, `free_shipping`) lengkap dengan `maxDiscount`, `minSubtotal`, kuota, jadwal aktif, dan validasi nilai.
  - Moderasi ulasan pembeli: ringkasan rating rata-rata, filter bintang 1–5, pencarian, preview foto/video, dan hapus ulasan.
- **Manajemen Pesanan & Pengiriman** (`/pesanan`, `/pesanan/:id`):
  - Verifikasi pembayaran manual (`admin_confirm_order_payment` — potong stok atomik), batalkan pesanan (`admin_cancel_order` — pulihkan stok & kuota voucher), proses status `Dibayar` → `Diproses` → `Dikirim` dengan input/generator nomor resi, pelacakan kurir, serta cetak/bagikan **Invoice PDF multi-halaman**.
- **Manajemen Retur, Garansi & Refund** (`/retur`, `/retur/:id`):
  - Tinjau foto bukti & putar video unboxing, setujui klaim (dengan instruksi alamat retur), tolak dengan alasan, lacak resi pengembalian & input resi unit pengganti, proses **Auto-Refund Midtrans** via Web API atau **Tandai Refund Manual**, serta ekspor rekap retur PDF & CSV.
- **Manajemen Pelanggan** (`/pelanggan`, `/pelanggan/:id`):
  - Pencarian pelanggan, riwayat belanja & pesanan pelanggan, serta aktifkan/nonaktifkan status akun (`is_active`).
- **Chat Real-Time & Notifikasi** (`/chat`, `/chat/:id`, `/notifikasi`):
  - Chat real-time dengan pembeli, kirim teks & gambar, indikator mengetik (`seller` typing), dan lampiran kartu produk/pesanan.
  - Pusat notifikasi real-time, tandai semua dibaca, navigasi target route otomatis, dan **Broadcast Promo** ke seluruh pelanggan aktif.

---

## Teknologi yang Dipakai

| Kategori | Teknologi |
|---|---|
| **Framework & Bahasa** | Flutter (Material 3), Dart (`>=3.4.0 <4.0.0`) |
| **State Management & Routing** | `flutter_riverpod`, `go_router` |
| **Backend & Realtime** | `supabase_flutter` (Auth, PostgreSQL, Realtime, Storage) |
| **UI, Font & Aset** | `google_fonts` (Inter), `phosphor_flutter`, `flutter_svg`, `cupertino_icons` |
| **Utilitas & Native** | `image_picker`, `url_launcher`, `intl`, ekspor PDF 1.4 & CSV native |
| **Testing & Linting** | `flutter_test`, `integration_test`, `flutter_lints` |

---

## Cara Instalasi & Menjalankan

### 1. Prasyarat
- **Flutter SDK** (`Dart >= 3.4.0`) terpasang dan tersedia di `PATH` (`flutter doctor` bersih untuk target Android/iOS/Desktop)
- Backend **Supabase** dan server Web API ([`electro-mart-web`](../electro-mart-web)) aktif untuk mode live (dibutuhkan untuk aksi Auto-Refund Midtrans & pelacakan resi)

### 2. Instalasi Dependensi
```bash
cd electro-mart-app
flutter pub get
```

### 3. Menjalankan Aplikasi
Konfigurasi koneksi berada di [lib/core/supabase_config.dart](./lib/core/supabase_config.dart) dan dapat di-override melalui `--dart-define`:

- **Desktop (Windows/macOS), Web, atau iOS Simulator** (default `WEB_API_URL=http://127.0.0.1:3000`):
  ```bash
  flutter run
  ```
- **Android Emulator** (`10.0.2.2` mengarah ke `localhost` host PC):
  ```bash
  flutter run --dart-define=WEB_API_URL=http://10.0.2.2:3000
  ```
- **Perangkat Fisik Android / iOS** (satu jaringan Wi-Fi dengan server `electro-mart-web`):
  ```bash
  flutter run \
    --dart-define=SUPABASE_URL=https://<project-id>.supabase.co \
    --dart-define=SUPABASE_ANON_KEY=<supabase-anon-key> \
    --dart-define=WEB_API_URL=http://<IP_PC_ANDA>:3000 \
    --dart-define=BINDERBYTE_API_KEY=<OPSIONAL>
  ```

### 4. Build Release (Android APK)
```bash
flutter build apk --release --dart-define=WEB_API_URL=https://<domain-web-api-anda>
```

### 5. Analisis Kode & Pengujian
```bash
# Analisis statis
flutter analyze

# Jalankan unit & widget test (Mock Mode)
flutter test test/widget_test.dart test/admin_features_test.dart
```

### Akun Uji Admin
| Mode | Email | Password | Keterangan |
|---|---|---|---|
| **Live Supabase** | `admin@gungmart.id` | `password123` | Akun admin aktif dari seeder `electro-mart-web` |
| **Mock Mode** | `admin@gungmart.id` | `admin12345` | Akun admin lokal saat `MockStore` aktif |

Panduan skenario pengujian manual lengkap tersedia di [MANUAL_TESTING.md](./MANUAL_TESTING.md).

---

## Informasi Lisensi

Project ini dilisensikan di bawah **Non-Commercial Software License** — lihat file [LICENCE](./LICENCE) untuk detail lengkap.

- **Diizinkan**: Bebas digunakan, dipelajari, dimodifikasi, dan dibagikan untuk keperluan **non-komersial** (pribadi, edukasi, riset, portofolio).
- **Dilarang**: Penggunaan untuk keperluan **komersial** (penjualan, layanan berbayar/SaaS, operasional bisnis komersial, atau distribusi berbayar) tanpa izin tertulis terlebih dahulu dari pemegang hak cipta.
