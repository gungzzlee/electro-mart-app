# Skema Manual Testing & Daftar Fitur Lengkap — `electro-mart-app` (GUNG MART Admin Panel)

Dokumen ini berisi daftar fitur lengkap serta skenario pengujian manual (*Functional*, *Lifecycle/UI*, *Integrasi Supabase & Web API*, *Native/Export*, dan *Keamanan*) untuk aplikasi Flutter Admin **GUNG MART** (`electro-mart-app`).

---

## 1. Persiapan Lingkungan & Konfigurasi Jalankan

### 1.1 Mode Pengujian & Perintah `flutter run`
Aplikasi mendukung dua mode backend melalui `useSupabaseBackendProvider`:
- **Mode Unit/Widget Test (MockStore)**:
  ```bash
  flutter analyze
  flutter test
  ```
- **Mode Live Supabase + Web API** (pengujian manual penuh):
  1. Pastikan server Next.js (`electro-mart-web`) berjalan (`npm run dev` di port `3000`) dan seluruh 22 migrasi SQL (`001` s.d. `022`) + seed sudah dijalankan.
  2. Jalankan Flutter sesuai target perangkat (acuan ada di `lib/core/supabase_config.dart`):
     - **Desktop (Windows/macOS) / Web / iOS Simulator**:
       ```bash
       flutter run
       ```
     - **Android Emulator** (wajib override `WEB_API_URL` agar tombol Auto-Refund Midtrans bisa menghubungi server Web):
       ```bash
       flutter run --dart-define=WEB_API_URL=http://10.0.2.2:3000
       ```
     - **Perangkat Fisik Android/iOS** (satu jaringan Wi-Fi dengan PC server):
       ```bash
       flutter run --dart-define=WEB_API_URL=http://<IP_PC_ANDA>:3000 --dart-define=BINDERBYTE_API_KEY=<OPSIONAL>
       ```

### 1.2 Akun Uji Admin
- **Live Supabase** (`electro-mart-web/scripts/seeders/UserSeeder.ts`):
  - Admin Aktif: `admin@gungmart.id` / `password123`
  - Akun Customer (untuk uji penolakan akses admin): `andi@gungmart.id` / `demo12345`
- **Mock Mode** (`lib/repositories/auth_repository.dart`):
  - Admin Mock: `admin@gungmart.id` / `admin12345`

---

## 2. Daftar Fitur Lengkap `electro-mart-app`

Berdasarkan `lib/router/app_router.dart` dan fitur-fitur di `lib/features/`:
1. **Autentikasi & Profil Admin** (`/login`, `/profil`):
   - Login khusus akun `role = 'admin'` & `is_active = true` (auto-logout jika query profil gagal atau bukan admin aktif).
   - **Lupa Password Admin** (bottom sheet kirim tautan reset password).
   - **Profil Admin** (`AdminProfileScreen`): ubah nama, nomor telepon, ganti password admin, dan keluar (*logout*).
2. **Dashboard & Analitik Penjualan** (`/dashboard`, `/analitik`):
   - Dashboard (`DashboardScreen`): kartu KPI omzet, total pesanan, perlu diproses, stok menipis (ketuk langsung membuka tab Produk dengan filter `Stok menipis`), pintasan Diskon & Jadwal Promo, Retur & Klaim Garansi, Ulasan & Rating Pembeli, 5 pesanan terbaru, badge chat & notifikasi, serta sinkronisasi **Realtime** pesanan & notifikasi.
   - Analitik (`AnalyticsScreen`): filter periode **Hari ini / Minggu / Bulan** dihitung dari `DateTime.now()`, omzet bersih sudah dikurangi nilai klaim `refund` berstatus `Selesai`, grafik penjualan 7 hari, daftar produk terlaris, serta ekspor **Laporan Penjualan PDF (multi-halaman)** dan **CSV** sesuai periode aktif.
3. **Manajemen Katalog Produk & Kategori** (`/produk`, `/produk/tambah`, `/produk/:id/edit`, `/produk/kategori`):
   - Daftar produk: pencarian, segmen *Semua / Stok menipis*, chip kategori, filter arsip, indikator diskon live terisolasi (tidak me-rebuild seluruh halaman tiap detik).
   - Form produk (`ProductFormScreen`): nama, kategori, deskripsi, harga, stok, **berat pengiriman (`weightGrams`)**, **tag banner (`bannerTag`)**, toggle **produk unggulan (`featured`)**, gambar upload ke Supabase Storage (tanpa fallback base64), baris spesifikasi dinamis (validasi pasangan Label & Nilai), status arsip, serta **Hapus Produk Permanen**.
   - Kategori (`CategoriesScreen`): tambah, ubah, dan **hapus kategori** (ditolak jika masih dipakai oleh produk).
4. **Manajemen Diskon, Kode Voucher & Moderasi Ulasan** (`/produk/diskon`, `/produk/ulasan`):
   - **Kampanye Diskon** (`DiscountsScreen`): buat, edit (mendukung tanggal lama & produk terarsip), aktif/nonaktifkan, hapus, serta broadcast promo cepat dari kampanye.
   - **Kode Voucher**: buat & **edit voucher** lengkap (`fixed` / `percent` / `free_shipping`, deskripsi, `maxDiscount`, `minSubtotal`, `quota`, pemilih tanggal/jam `startsAt` & `endsAt`, preset +7/+30/+90 hari, validasi persentase 1–100%), toggle aktif, hapus.
   - **Moderasi Ulasan** (`ReviewsScreen`): ringkasan rata-rata rating, filter bintang 1–5, pencarian produk/penulis, preview foto/video, dan **hapus ulasan pembeli**.
5. **Manajemen Pesanan** (`/pesanan`, `/pesanan/:id`):
   - Daftar pesanan: filter status, pencarian, pull-to-refresh, realtime sync.
   - Detail pesanan (`OrderDetailScreen`): informasi `paymentMethod` & `paymentStatus`, **Verifikasi Pembayaran Manual** (RPC `admin_confirm_order_payment` -> potong stok atomik), **Batalkan Pesanan** (RPC `admin_cancel_order` -> pulihkan stok & kuota voucher), proses `Dibayar` -> `Diproses` -> `Dikirim` (input/generate resi & kurir), lacak resi kurir, chat pembeli, serta cetak/bagikan **Invoice PDF multi-halaman**.
6. **Manajemen Retur, Garansi & Refund** (`/retur`, `/retur/:id`):
   - Daftar retur: filter status, ekspor **Rekap Retur PDF multi-halaman & CSV**.
   - Detail retur (`ReturnDetailScreen`): pull-to-refresh, putar video unboxing & lihat foto bukti, **Setujui** (wajib instruksi alamat), **Tolak** (wajib alasan), tandai barang diterima/diproses, input resi pengiriman unit pengganti, proses **Auto-Refund Midtrans** (`POST /api/payments/midtrans/refund`) atau **Tandai Refund Manual** (`refund_status = 'manual'`, `refund_reference`, `refunded_at`), serta buka chat pembeli terkait.
7. **Manajemen Pelanggan** (`/pelanggan`, `/pelanggan/:id`):
   - Daftar pelanggan: pencarian nama/email/HP, ringkasan metrik berbasis `DateTime.now()`, avatar `UserAvatar`.
   - Detail pelanggan: ringkasan belanja, riwayat pesanan, dan **Aktifkan / Nonaktifkan akun pelanggan** (`is_active`).
8. **Chat Realtime & Notifikasi** (`/chat`, `/chat/:id`, `/notifikasi`):
   - Chat (`ChatListScreen`, `ChatRoomScreen`): balas pesan teks & kirim gambar, indikator mengetik (`{'role': 'seller', 'isTyping': ...}` yang terbaca di Web), **lampiran produk/pesanan** lengkap dengan pencarian & navigasi `context.push` (Back kembali ke chat).
   - Notifikasi (`NotificationsScreen`): realtime sync, tandai semua dibaca, routing akurat `RETURN_NEW` -> `/retur` dan `/` -> `/dashboard`, serta modal **Broadcast Promo ke Pelanggan** (RPC `broadcast_promo_notification`).

---

## 3. Skema Manual Testing Lengkap (`electro-mart-app`)

### A. Autentikasi & Profil Admin
| Kode | Skenario | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **APP-AUTH-01** | Login Valid, Non-Admin & Nonaktif (`/login`) | 1. Login memakai `andi@gungmart.id` (role `customer`).<br>2. Login memakai `dina.kartika@example.com` (`is_active = false`).<br>3. Login memakai `admin@gungmart.id` / `password123`. | 1 & 2. Ditolak dengan pesan error yang jelas dan sesi tidak tersimpan.<br>3. Berhasil masuk dan diarahkan ke `/dashboard`. |
| **APP-AUTH-02** | Lupa Password & Profil Admin (`/profil`) | 1. Di `/login`, klik **Lupa Password?**, masukkan email -> **Kirim Tautan**.<br>2. Setelah login, buka `/profil` dari ikon profil di Dashboard.<br>3. Ubah nama & nomor telepon -> simpan.<br>4. Isi password baru & konfirmasi -> simpan.<br>5. Klik keluar (*logout*) -> konfirmasi. | 1. Permintaan terkirim dan tampil snackbar sukses.<br>3. Profil ter-update di tabel `profiles` dan tampil setelah refresh.<br>4. Password berhasil diperbarui.<br>5. Sesi bersih dan kembali ke `/login`. |

### B. Dashboard, Analitik & Export Laporan
| Kode | Skenario | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **APP-DASH-01** | KPI, Pintasan & Realtime Dashboard (`/dashboard`) | 1. Di `/dashboard`, ketuk kartu **Stok Menipis**.<br>2. Kembali ke `/dashboard`, dari browser Web buat pesanan baru & klaim retur baru secara paralel sambil memantau layar Dashboard Flutter. | 1. Langsung masuk ke `/produk` dengan segmen **Stok menipis** aktif.<br>2. Daftar pesanan terbaru & badge notifikasi di Dashboard ter-update otomatis via Supabase Realtime. |
| **APP-ANA-01** | Perhitungan Analitik & Export PDF/CSV (`/analitik`) | 1. Pindah tab periode **Hari ini**, **Minggu**, dan **Bulan**.<br>2. Selesaikan 1 klaim **Refund Dana** (`status = Selesai`), lalu cek ulang angka pendapatan di Analitik.<br>3. Tekan **Export PDF** dan **Export CSV** (uji juga saat ada > 36 order). | 1. Data difilter berdasarkan `DateTime.now()` (bukan tanggal order terakhir).<br>2. Total omzet sudah dikurangi nominal `refund_amount` yang selesai.<br>3. PDF ter-generate multi-halaman (tidak terpotong di baris 36), CSV terbaca rapi di Excel (UTF-8 BOM), dan dialog share/simpan muncul di perangkat. |

### C. Manajemen Produk, Kategori, Diskon, Voucher & Ulasan
| Kode | Skenario | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **APP-PROD-01** | Tambah, Validasi Spek, Edit & Hapus Produk (`/produk/tambah`, `/produk/:id/edit`) | 1. Buka `/produk/tambah`, isi data utama + upload foto + isi `Berat Pengiriman = 2500`, `Banner Tag = Promo Baru`, aktifkan `Unggulan (featured)`.<br>2. Pada baris spesifikasi, isi `Label = "RAM"` dan kosongkan `Nilai` -> simpan.<br>3. Lengkapi `Nilai = "16 GB"` -> simpan.<br>4. Edit produk yang sama, pastikan tidak ada error *setState during build*, lalu tekan **Hapus Produk** -> konfirmasi. | 2. Muncul error validasi agar Label & Nilai diisi berpasangan (tidak diam-diam hilang).<br>3. Produk tersimpan dan muncul di Web (`featured` tampil di Hero Slider, `weightGrams` memengaruhi ongkir).<br>4. Produk terhapus permanen dari katalog. |
| **APP-CAT-01** | Manajemen Kategori (`/produk/kategori`) | 1. Tambah kategori baru `"Smart Home"`, edit namanya menjadi `"Smart Home & IoT"`.<br>2. Coba hapus kategori yang masih memiliki produk (mis. `"Laptop"`).<br>3. Hapus kategori kosong `"Smart Home & IoT"`. | 2. Gagal/ditolak dengan pesan bahwa kategori masih digunakan produk.<br>3. Kategori kosong berhasil dihapus dan daftar ter-refresh. |
| **APP-DISC-01** | Kampanye Diskon Lama & Produk Terarsip (`/produk/diskon`) | 1. Uji edit kampanye diskon yang tanggal `startsAt`-nya sudah lewat > 1 hari lalu, buka date picker.<br>2. Arsipkan 1 produk, lalu edit kampanye diskon yang menargetkan produk tersebut.<br>3. Tekan tombol **Broadcast** pada salah satu kampanye. | 1. Date picker terbuka normal tanpa crash `AssertionError`.<br>2. Target produk terarsip tetap terjaga (tidak diam-diam berpindah ke produk aktif pertama).<br>3. Broadcast terkirim ke pelanggan aktif. |
| **APP-VOUCH-01** | Buat & Edit Voucher Lengkap (`/produk/diskon` -> Tab `Kode Voucher`) | 1. Buat voucher tipe **Persen**, coba isi nilai `150` -> simpan.<br>2. Ubah ke `15`, isi `maxDiscount = 200000`, `minSubtotal = 750000`, deskripsi, preset `+30 Hari` -> simpan.<br>3. Tekan tombol **Edit** pada voucher tersebut, ubah `startsAt`/`endsAt` kustom & nominalnya -> simpan.<br>4. Toggle aktif/nonaktif lalu hapus voucher uji. | 1. Ditolak validasi persen harus `1–100%`.<br>2 & 3. Seluruh field (termasuk deskripsi, `maxDiscount`, tanggal kustom) tersimpan ke Supabase dan langsung terlihat di modal voucher Web.<br>4. Toggle dan hapus berjalan dengan loading/konfirmasi yang aman. |
| **APP-REV-01** | Moderasi Ulasan Pembeli (`/produk/ulasan`) | 1. Buka `/produk/ulasan` dari Dashboard atau tab Produk.<br>2. Filter berdasarkan bintang (mis. 5 bintang) & ketik kata kunci pencarian.<br>3. Tap gambar/video lampiran ulasan jika ada.<br>4. Tekan ikon **Hapus** pada 1 ulasan -> konfirmasi. | Rata-rata rating akurat, filter berfungsi, preview media terbuka, dan setelah dihapus ulasan langsung hilang di Web. |

### D. Manajemen Pesanan & Retur/Refund
| Kode | Skenario | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **APP-ORD-01** | Verifikasi Bayar Manual & Batalkan Pesanan (`/pesanan/:id`) | 1. Buat 2 pesanan di Web (`Menunggu pembayaran`, salah satunya pakai voucher).<br>2. Di Flutter `/pesanan/:id` pesanan ke-1, cek tampilan `paymentMethod` & `paymentStatus`, tekan **Verifikasi Pembayaran** -> isi catatan -> konfirmasi.<br>3. Setelah status menjadi `Dibayar`, tekan **Batalkan Pesanan** -> isi alasan -> konfirmasi.<br>4. Pada pesanan ke-2 (`Menunggu pembayaran`), tekan **Batalkan Pesanan**. | 2. Status berubah jadi `Dibayar`, stok produk di DB berkurang secara atomik.<br>3. Status menjadi `Dibatalkan`, **stok produk dipulihkan kembali** dan kuota voucher dikembalikan.<br>4. Order ke-2 batal dan kuota voucher kembali; pembeli menerima notifikasi. |
| **APP-ORD-02** | Proses Pengiriman, Resi, Lacak & Invoice PDF (`/pesanan/:id`) | 1. Ubah pesanan `Dibayar` -> `Diproses`.<br>2. Ubah ke `Dikirim`, input kurir & generate/isi resi (`GMEXP-TEST01`).<br>3. Buka detail pelacakan resi & tekan **Unduh / Bagikan Invoice PDF**. | Status berubah ke `Dikirim`, resi muncul di Web, pelacakan menampilkan data kurir, dan PDF multi-halaman berhasil dibuat (tidak terpotong jika item > 24). |
| **APP-RET-01** | Alur Retur Ganti/Servis (`/retur`, `/retur/:id`) | 1. Tarik layar ke bawah (*pull-to-refresh*) di `/retur/:id`.<br>2. Coba tap **Setujui** dengan catatan kosong.<br>3. Setujui dengan catatan instruksi alamat gudang.<br>4. Setelah pembeli input resi retur di Web, tandai barang diterima -> diproses -> input resi unit pengganti (`GMEXP-RPL01`) -> selesaikan.<br>5. Uji **Tolak Klaim** pada klaim lain dengan alasan penolakan. | 2. Muncul error catatan wajib diisi.<br>3–4. Setiap perubahan status & resi pengganti langsung tersinkron ke Web `ReturnClaimCard` + mengirim notifikasi `RETURN_STATUS`.<br>5. Status menjadi `Ditolak` dengan `admin_note` tersimpan. |
| **APP-RET-02** | Refund Otomatis Midtrans vs Transfer Manual (`/retur/:id`) | 1. Pada klaim `refund` dari order yang dibayar Midtrans (`payment_status = 'paid'`), tap **Proses Refund Midtrans**.<br>2. Pada klaim `refund` dari order non-Midtrans/simulasi, tap **Tandai Refund Manual**. | 1. Memanggil `WEB_API_URL/api/payments/midtrans/refund`; jika sukses status klaim `Selesai`, `refund_status = 'refunded'`, dan pembeli mendapat notifikasi.<br>2. Mengisi `refund_status = 'manual'`, `refund_reference`, `refunded_at`, status `Selesai`, serta mengirim notifikasi ke pembeli. |

### E. Pelanggan, Chat, Notifikasi & Konfigurasi Native
| Kode | Skenario | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **APP-CUST-01** | Detail Pelanggan & Nonaktifkan Akun (`/pelanggan`, `/pelanggan/:id`) | 1. Cari pelanggan `andi@gungmart.id`, buka detailnya.<br>2. Pastikan periode ringkasan memakai bulan berjalan, klik **Nonaktifkan Pelanggan** -> konfirmasi.<br>3. Uji pelanggan tersebut mencoba transaksi di Web, lalu **Aktifkan Pelanggan** kembali. | Status `is_active` berubah real-time di DB; saat nonaktif Web API menolak transaksi dengan `401`; saat diaktifkan kembali bisa bertransaksi normal. |
| **APP-CHAT-01** | Chat, Typing Indicator & Lampiran (`/chat/:id`) | 1. Masuk ke `/chat/:id` langsung dari notifikasi atau Dashboard (bukan dari tab Produk).<br>2. Mulai mengetik di kolom pesan dan perhatikan Web.<br>3. Tekan tombol **Lampirkan Produk/Pesanan**, ketik kata kunci di kolom cari, pilih item lalu kirim.<br>4. Tap kartu lampiran pada chat, lalu tekan tombol Back. | 2. Indikator mengetik muncul di Web.<br>3. Daftar produk & pesanan terisi penuh (provider ter-watch/load) dan mendukung pencarian.<br>4. Membuka detail produk/pesanan via `context.push` dan tombol Back kembali ke `/chat/:id`. |
| **APP-NOTIF-01** | Notifikasi Realtime, Routing & Broadcast (`/notifikasi`) | 1. Ketuk ikon lonceng -> uji pull-to-refresh & **Tandai semua dibaca**.<br>2. Ketuk notifikasi bertipe `RETURN_NEW` dan notifikasi dengan `target_route = '/'`.<br>3. Tekan ikon **Broadcast Promo**, isi judul, pesan, & target route -> **Kirim Broadcast**. | 2. `RETURN_NEW` membuka `/retur` (bukan `/pesanan/:id`); route `'/'` membuka `/dashboard` tanpa error GoRouter.<br>3. Semua akun customer aktif menerima notifikasi promo di Web. |
| **APP-NAT-01** | Build & Izin Native (Android Release & iOS) | 1. Uji build/jalankan di Android device (`flutter build apk --release` atau emulator) dan iOS.<br>2. Uji upload gambar dari galeri/kamera di Form Produk & Chat.<br>3. Uji tap tombol putar video bukti retur / telepon pelanggan (`url_launcher`) & ekspor PDF/CSV. | 1. Release APK memiliki izin `INTERNET` & `<queries>` di `AndroidManifest.xml`; iOS memiliki izin kamera/galeri & `LSApplicationQueriesSchemes` di `Info.plist`.<br>2. Upload berjalan via Supabase Storage (tidak pernah menulis base64 ke kolom DB).<br>3. Video/URL terbuka eksternal dan share sheet Android menyimpan file tanpa crash. |

---

## 4. Uji Keamanan & Integritas Sisi Admin (`SEC-APP`)

| Kode | Skenario Uji | Langkah Uji | Ekspektasi Hasil |
|---|---|---|---|
| **SEC-APP-01** | Isolasi Session Non-Admin | Ubah sementara `role` akun admin di DB menjadi `'customer'` (atau `is_active = false`), lalu coba buka/refresh data di aplikasi Flutter atau tembak RPC `admin_cancel_order` / `admin_confirm_order_payment` dengan token customer. | Flutter menolak sesi; RPC Supabase melempar exception *"Hanya akun admin aktif yang diizinkan"*. |
| **SEC-APP-02** | Validasi Pembatalan Order Terkirim | Coba panggil/picu pembatalan untuk order yang sudah berstatus `Dikirim` atau `Selesai`. | Tombol aksi tidak tersedia di UI dan RPC `admin_cancel_order` menolak dengan error status tidak dapat dibatalkan. |
| **SEC-APP-03** | Kegagalan Koneksi Web API saat Refund | Matikan server Next.js atau pakai `WEB_API_URL` salah, lalu coba tekan **Proses Refund Midtrans** di `/retur/:id`. | Aplikasi tidak crash atau menggantung; timeout/error tertangkap rapi, menampilkan snackbar error, dan tidak mengubah `refund_status` menjadi `'refunded'` secara keliru. |
| **SEC-APP-04** | Keamanan Upload Media | Uji kirim file rusak/hilang atau jalankan fitur upload pada Flutter Web (`kIsWeb`). | Upload gagal bersih dengan pesan error yang jelas dan **tidak** menyimpan string base64 ke kolom tabel Supabase. |
