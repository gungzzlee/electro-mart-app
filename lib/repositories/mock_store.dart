import '../models/admin_notification.dart';
import '../models/admin_user.dart';
import '../models/category.dart';
import '../models/chat.dart';
import '../models/discount_campaign.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/product_review.dart';
import '../models/return_claim.dart';

/// Penyimpanan tiruan terpusat di memori agar data antar fitur tetap sinkron
/// (mis. perubahan status pesanan atau stok langsung tercermin di Dashboard).
class MockStore {
  MockStore() {
    reset();
  }

  late AdminUser adminAccount;
  late List<ProductCategoryItem> categories;
  late List<Product> products;
  late List<CustomerProfile> customers;
  late List<CustomerAddress> addresses;
  late List<Order> orders;
  late List<ChatThread> chatThreads;
  late List<AdminNotification> notifications;
  late List<DiscountCampaign> discountCampaigns;
  late List<ReturnClaim> returnClaims;
  late List<ProductReview> reviews;

  void reset() {
    discountCampaigns = [];
    returnClaims = [];
    reviews = [
      ProductReview(
        id: 'rev-demo-01',
        productId: 'gm-01',
        productName: 'Corebook 14',
        orderId: 'ord-demo-01',
        userId: 'usr-01',
        authorName: 'Andi Pratama',
        rating: 5,
        comment:
            'Layar tajam dan baterai awet untuk kerja seharian. Pengiriman cepat.',
        mediaUrls: const ['/products/corebook-14/1.png'],
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      ProductReview(
        id: 'rev-demo-02',
        productId: 'gm-02',
        productName: 'Pulse X',
        orderId: 'ord-demo-04',
        userId: 'usr-02',
        authorName: 'Siti Rahma',
        rating: 4,
        comment: 'Suara jernih, koneksi stabil. Packing sangat aman.',
        mediaUrls: const [],
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ];
    adminAccount = AdminUser(
      id: 'adm-01',
      name: 'Gung Admin',
      email: 'admin@gungmart.id',
      phone: '081100000000',
      role: UserRole.admin,
      createdAt: DateTime.utc(2026, 10, 1, 8, 0),
    );

    categories = [
      const ProductCategoryItem(
        id: 'cat-komputer',
        name: 'Komputer',
        slug: 'komputer',
      ),
      const ProductCategoryItem(
        id: 'cat-audio',
        name: 'Audio',
        slug: 'audio',
      ),
      const ProductCategoryItem(
        id: 'cat-aksesori',
        name: 'Aksesori',
        slug: 'aksesori',
      ),
      const ProductCategoryItem(
        id: 'cat-perangkat-lain',
        name: 'Perangkat Lain',
        slug: 'perangkat-lain',
      ),
    ];

    products = [
      const Product(
        id: 'gm-01',
        slug: 'corebook-14',
        name: 'Corebook 14',
        category: 'Komputer',
        price: 11490000,
        stock: 14,
        createdAt: '2026-11-28',
        featured: true,
        bannerTag: 'Unggulan Komputer',
        tagline:
            'Laptop 14 inci, RAM 16GB, SSD 512GB, prosesor 8-core, baterai 18 jam.',
        description: [
          'Corebook 14 dirancang untuk kerja harian dan mobilitas tinggi dengan bobot 1,28 kg serta sasis aluminium penuh. Layar IPS 14 inci beresolusi 2240 x 1400 piksel memberi ruang baca lega untuk dokumen, kode, dan spreadsheet.',
          'Ditenagai prosesor 8-core efisiensi tinggi, RAM 16GB LPDDR5, dan SSD NVMe 512GB, laptop ini tetap senyap saat dipakai menyunting foto maupun panggilan video.',
        ],
        specs: [
          ProductSpec(
            label: 'Layar',
            value: '14 inci IPS 2.2K (2240 x 1400), 60Hz, anti-silau',
          ),
          ProductSpec(
            label: 'Prosesor',
            value: 'Octa-core 8-core (hingga 4,4 GHz)',
          ),
          ProductSpec(label: 'Memori', value: '16GB LPDDR5 5200MHz'),
          ProductSpec(
            label: 'Penyimpanan',
            value: '512GB SSD NVMe PCIe 4.0',
          ),
          ProductSpec(label: 'Baterai', value: '60Wh, daya tahan hingga 18 jam'),
          ProductSpec(label: 'Bobot', value: '1,28 kg'),
        ],
        images: [
          '/products/corebook-14/1.png',
          '/products/corebook-14/2.png',
          '/products/corebook-14/3.png',
          '/products/corebook-14/4.png',
          '/products/corebook-14/5.png',
        ],
      ),
      const Product(
        id: 'gm-02',
        slug: 'corebook-16-studio',
        name: 'Corebook 16 Studio',
        category: 'Komputer',
        price: 17850000,
        stock: 4,
        createdAt: '2026-11-24',
        tagline:
            'Laptop kerja 16 inci 120Hz, RAM 32GB, SSD 1TB, prosesor 12-core.',
        description: [
          'Corebook 16 Studio membawa layar 16 inci rasio 16:10 dengan refresh rate 120Hz dan kalibrasi warna sRGB 100% langsung dari pabrik.',
          'Sistem pendingin kipas ganda menjaga suhu tetap stabil di beban berat tanpa menurunkan kecepatan clock.',
        ],
        specs: [
          ProductSpec(
            label: 'Layar',
            value: '16 inci IPS 2560 x 1600, 120Hz, 100% sRGB',
          ),
          ProductSpec(label: 'Prosesor', value: '12-core (hingga 4,8 GHz)'),
          ProductSpec(label: 'Memori', value: '32GB LPDDR5X'),
          ProductSpec(label: 'Penyimpanan', value: '1TB SSD NVMe PCIe 4.0'),
          ProductSpec(label: 'Bobot', value: '1,74 kg'),
        ],
        images: [
          '/products/corebook-16-studio/1.png',
          '/products/corebook-16-studio/2.png',
          '/products/corebook-16-studio/3.png',
        ],
      ),
      const Product(
        id: 'gm-03',
        slug: 'minidesk-s2',
        name: 'MiniDesk S2',
        category: 'Komputer',
        price: 7290000,
        stock: 0,
        createdAt: '2026-11-05',
        tagline:
            'Komputer meja ringkas 16GB/512GB dengan dukungan dua layar 4K.',
        description: [
          'MiniDesk S2 menghadirkan komputer meja lengkap dalam kotak aluminium berukuran 13 x 13 cm yang tidak memakan ruang kerja.',
        ],
        specs: [
          ProductSpec(
            label: 'Prosesor',
            value: '8-core Desktop Efisiensi Tinggi',
          ),
          ProductSpec(label: 'Memori', value: '16GB DDR5 SO-DIMM'),
          ProductSpec(label: 'Penyimpanan', value: '512GB SSD NVMe'),
          ProductSpec(label: 'Dimensi', value: '130 x 130 x 52 mm'),
        ],
        images: [
          '/products/minidesk-s2/1.png',
          '/products/minidesk-s2/2.png',
        ],
      ),
      const Product(
        id: 'gm-04',
        slug: 'pulse-x',
        name: 'Pulse X',
        category: 'Audio',
        price: 2490000,
        stock: 22,
        createdAt: '2026-11-30',
        featured: true,
        bannerTag: 'Unggulan Audio',
        tagline:
            'Headphone over-ear dengan active noise cancelling, baterai 30 jam, Bluetooth 5.3.',
        description: [
          'Pulse X adalah headphone nirkabel over-ear dengan peredam bising aktif empat mikrofon yang meredam suara mesin kabin dan keramaian kantor.',
        ],
        specs: [
          ProductSpec(label: 'Tipe', value: 'Headphone Over-Ear Nirkabel'),
          ProductSpec(label: 'Driver', value: 'Dinamis 40 mm'),
          ProductSpec(label: 'Baterai', value: 'Hingga 30 jam (ANC aktif)'),
          ProductSpec(label: 'Bobot', value: '245 gram'),
        ],
        images: [
          '/products/pulse-x/1.png',
          '/products/pulse-x/2.png',
          '/products/pulse-x/3.png',
        ],
      ),
      const Product(
        id: 'gm-05',
        slug: 'pulse-buds-lite',
        name: 'Pulse Buds Lite',
        category: 'Audio',
        price: 649000,
        stock: 35,
        createdAt: '2026-11-18',
        tagline:
            'Earphone TWS ringan dengan ENC panggilan jernih dan total baterai 24 jam.',
        description: [
          'Pulse Buds Lite hadir dengan bobot tiap earbud hanya 4,2 gram dan tiga ukuran eartip silikon untuk pemakaian sepanjang hari.',
        ],
        specs: [
          ProductSpec(label: 'Tipe', value: 'In-Ear True Wireless (TWS)'),
          ProductSpec(label: 'Driver', value: '10 mm Komposit'),
          ProductSpec(label: 'Ketahanan Air', value: 'IPX4'),
        ],
        images: [
          '/products/pulse-buds-lite/1.png',
          '/products/pulse-buds-lite/2.png',
        ],
      ),
      const Product(
        id: 'gm-06',
        slug: 'koda-bar-mini',
        name: 'Koda Bar Mini',
        category: 'Audio',
        price: 890000,
        stock: 3,
        createdAt: '2026-11-10',
        tagline:
            'Speaker meja stereo 20W dengan input USB-C audio dan Bluetooth 5.3.',
        description: [
          'Koda Bar Mini dirancang pas berada tepat di bawah monitor kerja tanpa menyita ruang kiri-kanan meja.',
        ],
        specs: [
          ProductSpec(label: 'Daya Keluaran', value: '20W RMS (2 x 10W)'),
          ProductSpec(label: 'Input', value: 'USB-C Audio, Bluetooth 5.3, AUX'),
          ProductSpec(label: 'Bobot', value: '760 gram'),
        ],
        images: [
          '/products/koda-bar-mini/1.png',
          '/products/koda-bar-mini/2.png',
        ],
      ),
      const Product(
        id: 'gm-07',
        slug: 'keydeck-75',
        name: 'KeyDeck 75',
        category: 'Aksesori',
        price: 1150000,
        stock: 18,
        createdAt: '2026-11-26',
        tagline:
            'Keyboard mekanik 75% hot-swappable dengan koneksi kabel, 2.4GHz, dan Bluetooth.',
        description: [
          'KeyDeck 75 mempertahankan tombol fungsi dan panah dalam tata letak 84 tombol yang hemat ruang dengan keycap PBT double-shot.',
        ],
        specs: [
          ProductSpec(label: 'Tata Letak', value: '75% (84 tombol)'),
          ProductSpec(label: 'Keycap', value: 'PBT Double-Shot'),
          ProductSpec(label: 'Baterai', value: '4000 mAh'),
        ],
        images: [
          '/products/keydeck-75/1.png',
          '/products/keydeck-75/2.png',
        ],
      ),
      const Product(
        id: 'gm-08',
        slug: 'glide-m1',
        name: 'Glide M1',
        category: 'Aksesori',
        price: 420000,
        stock: 0,
        createdAt: '2026-10-29',
        tagline:
            'Mouse nirkabel ergonomis dengan klik senyap dan sensor presisi 4000 DPI.',
        description: [
          'Glide M1 dibentuk mengikuti lekuk telapak tangan kanan agar pergelangan tetap rileks selama sesi kerja panjang.',
        ],
        specs: [
          ProductSpec(label: 'Sensor', value: 'Optik 800 - 4000 DPI'),
          ProductSpec(label: 'Bobot', value: '88 gram'),
        ],
        images: [
          '/products/glide-m1/1.png',
          '/products/glide-m1/2.png',
        ],
      ),
      const Product(
        id: 'gm-09',
        slug: 'voltbrick-65w',
        name: 'VoltBrick 65W GaN',
        category: 'Aksesori',
        price: 349000,
        stock: 40,
        createdAt: '2026-11-15',
        tagline:
            'Adaptor pengisi daya GaN 65W dengan 2 port USB-C, 1 USB-A, dan kabel 1,5 m.',
        description: [
          'VoltBrick 65W menggunakan komponen Gallium Nitride (GaN) sehingga ukurannya 45% lebih kecil dibanding adaptor laptop konvensional.',
        ],
        specs: [
          ProductSpec(
            label: 'Keluaran Total',
            value: 'Maksimum 65W Power Delivery 3.0 & PPS',
          ),
          ProductSpec(label: 'Port', value: '2x USB-C + 1x USB-A'),
        ],
        images: [
          '/products/voltbrick-65w/1.png',
          '/products/voltbrick-65w/2.png',
        ],
      ),
      const Product(
        id: 'gm-10',
        slug: 'tabnote-11',
        name: 'TabNote 11',
        category: 'Perangkat Lain',
        price: 5390000,
        stock: 5,
        createdAt: '2026-12-01',
        featured: true,
        bannerTag: 'Produk Terbaru',
        tagline:
            'Tablet 11 inci 90Hz, RAM 8GB, penyimpanan 256GB, mendukung stylus magnetik.',
        description: [
          'TabNote 11 menggabungkan layar 11 inci 90Hz berpanel matte-like untuk mencatat, membaca dokumen PDF, dan membuat sketsa.',
        ],
        specs: [
          ProductSpec(label: 'Layar', value: '11 inci IPS 2000 x 1200, 90Hz'),
          ProductSpec(label: 'Memori & Storage', value: '8GB RAM / 256GB UFS 3.1'),
          ProductSpec(label: 'Baterai', value: '8000 mAh, pengisian 33W USB-C'),
        ],
        images: [
          '/products/tabnote-11/1.png',
          '/products/tabnote-11/2.png',
        ],
      ),
      const Product(
        id: 'gm-11',
        slug: 'viewcam-2k',
        name: 'ViewCam 2K',
        category: 'Perangkat Lain',
        price: 780000,
        stock: 15,
        createdAt: '2026-11-12',
        tagline:
            'Webcam QHD 1440p 60fps dengan autofokus cepat dan penutup lensa fisik.',
        description: [
          'ViewCam 2K menangkap gambar tajam pada resolusi 2560 x 1440 piksel 60fps dengan penyesuaian pencahayaan otomatis.',
        ],
        specs: [
          ProductSpec(label: 'Resolusi', value: '2560 x 1440 (2K QHD) @ 60fps'),
          ProductSpec(label: 'Privasi', value: 'Penutup lensa fisik terintegrasi'),
        ],
        images: [
          '/products/viewcam-2k/1.png',
          '/products/viewcam-2k/2.png',
        ],
      ),
      const Product(
        id: 'gm-12',
        slug: 'vaultdrive-1tb',
        name: 'VaultDrive 1TB',
        category: 'Perangkat Lain',
        price: 1390000,
        stock: 27,
        createdAt: '2026-11-20',
        tagline:
            'SSD eksternal saku 1TB USB 3.2 Gen 2 dengan kecepatan baca hingga 1050 MB/s.',
        description: [
          'VaultDrive 1TB menyimpan proyek foto RAW, video 4K, dan cadangan sistem dalam bodi aluminium tahan benturan seukuran kartu nama.',
        ],
        specs: [
          ProductSpec(label: 'Kapasitas', value: '1TB NVMe Eksternal'),
          ProductSpec(label: 'Antarmuka', value: 'USB 3.2 Gen 2 (10Gbps)'),
        ],
        images: [
          '/products/vaultdrive-1tb/1.png',
          '/products/vaultdrive-1tb/2.png',
        ],
      ),
    ];

    customers = [
      CustomerProfile(
        id: 'usr-demo-01',
        name: 'Andi Pratama',
        email: 'andi.pratama@example.com',
        phone: '081200000001',
        createdAt: DateTime.utc(2026, 10, 15, 8, 0),
        isActive: true,
      ),
      CustomerProfile(
        id: 'usr-02',
        name: 'Siti Rahmawati',
        email: 'siti.rahma@example.com',
        phone: '081200000002',
        createdAt: DateTime.utc(2026, 10, 22, 10, 30),
        isActive: true,
      ),
      CustomerProfile(
        id: 'usr-03',
        name: 'Budi Santoso',
        email: 'budi.santoso@example.com',
        phone: '081200000003',
        createdAt: DateTime.utc(2026, 11, 2, 14, 15),
        isActive: true,
      ),
      CustomerProfile(
        id: 'usr-04',
        name: 'Dina Kartika',
        email: 'dina.kartika@example.com',
        phone: '081200000004',
        createdAt: DateTime.utc(2026, 11, 14, 9, 45),
        isActive: false,
      ),
      CustomerProfile(
        id: 'usr-05',
        name: 'Rizky Hidayat',
        email: 'rizky.h@example.com',
        phone: '081200000005',
        createdAt: DateTime.utc(2026, 11, 25, 16, 20),
        isActive: true,
      ),
      CustomerProfile(
        id: 'usr-06',
        name: 'Maya Lestari',
        email: 'maya.lestari@example.com',
        phone: '081200000006',
        createdAt: DateTime.utc(2026, 12, 5, 11, 10),
        isActive: true,
      ),
    ];

    addresses = [
      const CustomerAddress(
        id: 'addr-demo-01',
        userId: 'usr-demo-01',
        recipientName: 'Andi Pratama',
        phone: '081200000001',
        fullAddress:
            'Jl. Contoh Kemang No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
        city: 'Jakarta Selatan',
        province: 'DKI Jakarta',
        postalCode: '12730',
        isPrimary: true,
      ),
      const CustomerAddress(
        id: 'addr-demo-02',
        userId: 'usr-demo-01',
        recipientName: 'Andi Pratama (Kantor)',
        phone: '081200000001',
        fullAddress:
            'Jl. Contoh Sudirman Kav. 28, Gedung Menara Lt. 7, Karet',
        city: 'Jakarta Selatan',
        province: 'DKI Jakarta',
        postalCode: '12920',
        isPrimary: false,
      ),
      const CustomerAddress(
        id: 'addr-03',
        userId: 'usr-02',
        recipientName: 'Siti Rahmawati',
        phone: '081200000002',
        fullAddress: 'Jl. Contoh Dago Barat No. 18, Coblong',
        city: 'Bandung',
        province: 'Jawa Barat',
        postalCode: '40135',
        isPrimary: true,
      ),
      const CustomerAddress(
        id: 'addr-04',
        userId: 'usr-03',
        recipientName: 'Budi Santoso',
        phone: '081200000003',
        fullAddress: 'Jl. Contoh Darmo Selatan IV No. 9, Dukuh Pakis',
        city: 'Surabaya',
        province: 'Jawa Timur',
        postalCode: '60226',
        isPrimary: true,
      ),
      const CustomerAddress(
        id: 'addr-05',
        userId: 'usr-04',
        recipientName: 'Dina Kartika',
        phone: '081200000004',
        fullAddress: 'Jl. Contoh Kaliurang KM 6,5 No. 112, Depok, Sleman',
        city: 'Sleman',
        province: 'DI Yogyakarta',
        postalCode: '55281',
        isPrimary: true,
      ),
      const CustomerAddress(
        id: 'addr-06',
        userId: 'usr-05',
        recipientName: 'Rizky Hidayat',
        phone: '081200000005',
        fullAddress: 'Jl. Contoh Teuku Umar Barat No. 77, Denpasar Barat',
        city: 'Denpasar',
        province: 'Bali',
        postalCode: '80119',
        isPrimary: true,
      ),
      const CustomerAddress(
        id: 'addr-07',
        userId: 'usr-06',
        recipientName: 'Maya Lestari',
        phone: '081200000006',
        fullAddress: 'Jl. Contoh Pemuda No. 15, Semarang Tengah',
        city: 'Semarang',
        province: 'Jawa Tengah',
        postalCode: '50132',
        isPrimary: true,
      ),
    ];

    orders = [
      Order(
        id: 'ord-demo-01',
        orderNumber: 'GM-20261207-101',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 12, 7, 2, 15),
        paymentDeadline: DateTime.utc(2026, 12, 8, 2, 15),
        status: OrderStatus.menungguPembayaran,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-07',
            slug: 'keydeck-75',
            name: 'KeyDeck 75',
            price: 1150000,
            image: '/products/keydeck-75/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama',
          phone: '081200000001',
          fullAddress:
              'Jl. Kemang Raya No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12730',
        ),
        note: 'Tolong lapisi bubble wrap tambahan.',
        subtotal: 1150000,
        shippingFee: 20000,
        total: 1170000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 7, 2, 15),
            note: 'Pesanan dibuat dan menunggu pembayaran.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-07',
        orderNumber: 'GM-20261207-099',
        userId: 'usr-02',
        createdAt: DateTime.utc(2026, 12, 7, 1, 5),
        paymentDeadline: DateTime.utc(2026, 12, 8, 1, 5),
        status: OrderStatus.dibayar,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-10',
            slug: 'tabnote-11',
            name: 'TabNote 11',
            price: 5390000,
            image: '/products/tabnote-11/1.png',
            quantity: 1,
          ),
          OrderItemSnapshot(
            productId: 'gm-09',
            slug: 'voltbrick-65w',
            name: 'VoltBrick 65W GaN',
            price: 349000,
            image: '/products/voltbrick-65w/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Siti Rahmawati',
          phone: '081200000002',
          fullAddress: 'Jl. Dago Pakar Barat No. 18, Coblong',
          city: 'Bandung',
          province: 'Jawa Barat',
          postalCode: '40135',
        ),
        note: 'Pastikan stylus tersegel rapi.',
        subtotal: 5739000,
        shippingFee: 20000,
        total: 5759000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 7, 1, 5),
            note: 'Pesanan dibuat.',
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 12, 7, 1, 18),
            note: 'Pembayaran terverifikasi, siap diproses admin.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-02',
        orderNumber: 'GM-20261206-094',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 12, 6, 9, 30),
        paymentDeadline: DateTime.utc(2026, 12, 7, 9, 30),
        status: OrderStatus.dibayar,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-09',
            slug: 'voltbrick-65w',
            name: 'VoltBrick 65W GaN',
            price: 349000,
            image: '/products/voltbrick-65w/1.png',
            quantity: 2,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama',
          phone: '081200000001',
          fullAddress:
              'Jl. Kemang Raya No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12730',
        ),
        note: '',
        subtotal: 698000,
        shippingFee: 20000,
        total: 718000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 6, 9, 30),
            note: 'Pesanan dibuat.',
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 12, 6, 9, 42),
            note: 'Pembayaran telah diterima.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-03',
        orderNumber: 'GM-20261205-082',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 12, 5, 7, 10),
        paymentDeadline: DateTime.utc(2026, 12, 6, 7, 10),
        status: OrderStatus.diproses,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-11',
            slug: 'viewcam-2k',
            name: 'ViewCam 2K',
            price: 780000,
            image: '/products/viewcam-2k/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama (Kantor)',
          phone: '081200000001',
          fullAddress:
              'Jl. Jenderal Sudirman Kav. 28, Gedung Menara Lt. 7, Karet',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12920',
        ),
        note: 'Kirim pada jam kerja.',
        subtotal: 780000,
        shippingFee: 20000,
        total: 800000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 5, 7, 10),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 12, 5, 7, 20),
          ),
          OrderTimelineEntry(
            status: OrderStatus.diproses,
            timestamp: DateTime.utc(2026, 12, 5, 10, 5),
            note: 'Unit sedang dikemas di gudang Jakarta Selatan.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-08',
        orderNumber: 'GM-20261204-077',
        userId: 'usr-03',
        createdAt: DateTime.utc(2026, 12, 4, 14, 20),
        paymentDeadline: DateTime.utc(2026, 12, 5, 14, 20),
        status: OrderStatus.diproses,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-02',
            slug: 'corebook-16-studio',
            name: 'Corebook 16 Studio',
            price: 17850000,
            image: '/products/corebook-16-studio/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Budi Santoso',
          phone: '081200000003',
          fullAddress: 'Jl. Darmo Permai Selatan IV No. 9, Dukuh Pakis',
          city: 'Surabaya',
          province: 'Jawa Timur',
          postalCode: '60226',
        ),
        note: 'Asuransi pengiriman wajib aktif.',
        subtotal: 17850000,
        shippingFee: 20000,
        total: 17870000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 4, 14, 20),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 12, 4, 14, 35),
          ),
          OrderTimelineEntry(
            status: OrderStatus.diproses,
            timestamp: DateTime.utc(2026, 12, 4, 16, 0),
            note: 'Unit sedang dicek kelengkapannya.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-04',
        orderNumber: 'GM-20261203-061',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 12, 3, 4, 0),
        paymentDeadline: DateTime.utc(2026, 12, 4, 4, 0),
        status: OrderStatus.dikirim,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-04',
            slug: 'pulse-x',
            name: 'Pulse X',
            price: 2490000,
            image: '/products/pulse-x/1.png',
            quantity: 1,
          ),
          OrderItemSnapshot(
            productId: 'gm-12',
            slug: 'vaultdrive-1tb',
            name: 'VaultDrive 1TB',
            price: 1390000,
            image: '/products/vaultdrive-1tb/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama',
          phone: '081200000001',
          fullAddress:
              'Jl. Kemang Raya No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12730',
        ),
        note: '',
        subtotal: 3880000,
        shippingFee: 20000,
        total: 3900000,
        courierCode: 'jne',
        courierName: 'JNE Express',
        trackingNumber: 'GMEXP-8841209341',
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 12, 3, 4, 0),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 12, 3, 4, 12),
          ),
          OrderTimelineEntry(
            status: OrderStatus.diproses,
            timestamp: DateTime.utc(2026, 12, 3, 6, 30),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dikirim,
            timestamp: DateTime.utc(2026, 12, 3, 11, 45),
            note: 'Paket diserahkan ke JNE Express (Resi: GMEXP-8841209341).',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-05',
        orderNumber: 'GM-20261128-043',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 11, 28, 3, 45),
        paymentDeadline: DateTime.utc(2026, 11, 29, 3, 45),
        status: OrderStatus.selesai,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-01',
            slug: 'corebook-14',
            name: 'Corebook 14',
            price: 11490000,
            image: '/products/corebook-14/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama',
          phone: '081200000001',
          fullAddress:
              'Jl. Kemang Raya No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12730',
        ),
        note: 'Sertakan kartu garansi di dalam paket.',
        subtotal: 11490000,
        shippingFee: 20000,
        total: 11510000,
        courierCode: 'jnt',
        courierName: 'J&T Express',
        trackingNumber: 'GMEXP-7731904412',
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 11, 28, 3, 45),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 11, 28, 3, 52),
          ),
          OrderTimelineEntry(
            status: OrderStatus.diproses,
            timestamp: DateTime.utc(2026, 11, 28, 6, 15),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dikirim,
            timestamp: DateTime.utc(2026, 11, 28, 10, 30),
          ),
          OrderTimelineEntry(
            status: OrderStatus.selesai,
            timestamp: DateTime.utc(2026, 11, 30, 8, 20),
            note: 'Paket diterima oleh Andi Pratama.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-09',
        orderNumber: 'GM-20261124-031',
        userId: 'usr-05',
        createdAt: DateTime.utc(2026, 11, 24, 5, 30),
        paymentDeadline: DateTime.utc(2026, 11, 25, 5, 30),
        status: OrderStatus.selesai,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-06',
            slug: 'koda-bar-mini',
            name: 'Koda Bar Mini',
            price: 890000,
            image: '/products/koda-bar-mini/1.png',
            quantity: 2,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Rizky Hidayat',
          phone: '081200000005',
          fullAddress: 'Jl. Teuku Umar Barat No. 77, Denpasar Barat',
          city: 'Denpasar',
          province: 'Bali',
          postalCode: '80119',
        ),
        note: '',
        subtotal: 1780000,
        shippingFee: 20000,
        total: 1800000,
        courierCode: 'sicepat',
        courierName: 'SiCepat',
        trackingNumber: 'GMEXP-6610492218',
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 11, 24, 5, 30),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibayar,
            timestamp: DateTime.utc(2026, 11, 24, 5, 45),
          ),
          OrderTimelineEntry(
            status: OrderStatus.diproses,
            timestamp: DateTime.utc(2026, 11, 24, 9, 0),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dikirim,
            timestamp: DateTime.utc(2026, 11, 24, 15, 0),
          ),
          OrderTimelineEntry(
            status: OrderStatus.selesai,
            timestamp: DateTime.utc(2026, 11, 27, 11, 10),
            note: 'Pesanan selesai diterima pelanggan.',
          ),
        ],
      ),
      Order(
        id: 'ord-demo-06',
        orderNumber: 'GM-20261121-019',
        userId: 'usr-demo-01',
        createdAt: DateTime.utc(2026, 11, 21, 11, 0),
        paymentDeadline: DateTime.utc(2026, 11, 22, 11, 0),
        status: OrderStatus.dibatalkan,
        items: const [
          OrderItemSnapshot(
            productId: 'gm-05',
            slug: 'pulse-buds-lite',
            name: 'Pulse Buds Lite',
            price: 649000,
            image: '/products/pulse-buds-lite/1.png',
            quantity: 1,
          ),
        ],
        address: const OrderAddressSnapshot(
          recipientName: 'Andi Pratama',
          phone: '081200000001',
          fullAddress:
              'Jl. Kemang Raya No. 42, Kelurahan Bangka, Kecamatan Mampang Prapatan',
          city: 'Jakarta Selatan',
          province: 'DKI Jakarta',
          postalCode: '12730',
        ),
        note: '',
        subtotal: 649000,
        shippingFee: 20000,
        total: 669000,
        timeline: [
          OrderTimelineEntry(
            status: OrderStatus.menungguPembayaran,
            timestamp: DateTime.utc(2026, 11, 21, 11, 0),
          ),
          OrderTimelineEntry(
            status: OrderStatus.dibatalkan,
            timestamp: DateTime.utc(2026, 11, 21, 12, 15),
            note: 'Dibatalkan oleh pembeli.',
          ),
        ],
      ),
    ];

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day, 9, 0);
    final yesterday = todayStart.subtract(const Duration(days: 1));
    final twoDaysAgo = todayStart.subtract(const Duration(days: 2));

    chatThreads = [
      ChatThread(
        id: 'chat-01',
        customerId: 'usr-demo-01',
        customerName: 'Andi Pratama',
        unreadCount: 2,
        lastMessage: 'Apakah KeyDeck 75 bisa dikirim hari ini min?',
        lastMessageAt: now.subtract(const Duration(minutes: 14)),
        messages: [
          ChatMessage(
            id: 'msg-01',
            threadId: 'chat-01',
            sender: ChatMessageSender.customer,
            text: 'Halo admin, saya ingin cek pesanan ini.',
            createdAt: yesterday.add(const Duration(hours: 2)),
            attachment: const ChatAttachmentCard(
              type: ChatAttachmentType.order,
              targetId: 'ord-demo-03',
              title: 'GM-20261205-082',
              subtitle: 'ViewCam 2K · 1 barang',
              amount: 800000,
              imagePath: '/products/viewcam-2k/1.png',
              statusLabel: 'Diproses',
            ),
          ),
          ChatMessage(
            id: 'msg-02',
            threadId: 'chat-01',
            sender: ChatMessageSender.admin,
            text: 'Halo Kak Andi, pesanan sedang dikemas dan siap dikirim hari ini ya.',
            createdAt: yesterday.add(const Duration(hours: 2, minutes: 8)),
            status: ChatMessageStatus.read,
          ),
          ChatMessage(
            id: 'msg-03',
            threadId: 'chat-01',
            sender: ChatMessageSender.customer,
            text: 'Siap, terima kasih banyak min!',
            createdAt: yesterday.add(const Duration(hours: 2, minutes: 15)),
          ),
          ChatMessage(
            id: 'msg-04',
            threadId: 'chat-01',
            sender: ChatMessageSender.customer,
            text: 'Apakah KeyDeck 75 bisa dikirim hari ini min?',
            createdAt: now.subtract(const Duration(minutes: 14)),
            attachment: const ChatAttachmentCard(
              type: ChatAttachmentType.product,
              targetId: 'gm-07',
              title: 'KeyDeck 75',
              subtitle: 'Aksesori · Stok 18',
              amount: 1150000,
              imagePath: '/products/keydeck-75/1.png',
            ),
          ),
        ],
      ),
      ChatThread(
        id: 'chat-02',
        customerId: 'usr-02',
        customerName: 'Siti Rahmawati',
        unreadCount: 1,
        lastMessage: 'Ini foto bukti transfer saya ya kak.',
        lastMessageAt: now.subtract(const Duration(hours: 1, minutes: 20)),
        messages: [
          ChatMessage(
            id: 'msg-05',
            threadId: 'chat-02',
            sender: ChatMessageSender.customer,
            text: 'Kak, TabNote 11 apakah sudah termasuk stylus?',
            createdAt: yesterday.add(const Duration(hours: 5)),
            attachment: const ChatAttachmentCard(
              type: ChatAttachmentType.product,
              targetId: 'gm-10',
              title: 'TabNote 11',
              subtitle: 'Perangkat Lain',
              amount: 5390000,
              imagePath: '/products/tabnote-11/1.png',
            ),
          ),
          ChatMessage(
            id: 'msg-06',
            threadId: 'chat-02',
            sender: ChatMessageSender.admin,
            text: 'Betul Kak Siti, sudah termasuk stylus magnetik di dalam kotak.',
            createdAt: yesterday.add(const Duration(hours: 5, minutes: 6)),
            status: ChatMessageStatus.read,
          ),
          ChatMessage(
            id: 'msg-07',
            threadId: 'chat-02',
            sender: ChatMessageSender.customer,
            text: 'Ini foto bukti transfer saya ya kak.',
            imagePath: '/products/tabnote-11/2.png',
            createdAt: now.subtract(const Duration(hours: 1, minutes: 20)),
          ),
        ],
      ),
      ChatThread(
        id: 'chat-03',
        customerId: 'usr-03',
        customerName: 'Budi Santoso',
        unreadCount: 0,
        lastMessage: 'Baik, kami pastikan asuransi pengiriman aktif.',
        lastMessageAt: yesterday.add(const Duration(hours: 6)),
        messages: [
          ChatMessage(
            id: 'msg-08',
            threadId: 'chat-03',
            sender: ChatMessageSender.customer,
            text: 'Tolong aktifkan asuransi untuk Corebook 16 Studio saya ya.',
            createdAt: yesterday.add(const Duration(hours: 5, minutes: 30)),
          ),
          ChatMessage(
            id: 'msg-09',
            threadId: 'chat-03',
            sender: ChatMessageSender.admin,
            text: 'Baik, kami pastikan asuransi pengiriman aktif.',
            createdAt: yesterday.add(const Duration(hours: 6)),
            status: ChatMessageStatus.sent,
          ),
        ],
      ),
      ChatThread(
        id: 'chat-04',
        customerId: 'usr-06',
        customerName: 'Maya Lestari',
        unreadCount: 1,
        lastMessage: 'Halo, kapan restok MiniDesk S2?',
        lastMessageAt: twoDaysAgo.add(const Duration(hours: 4)),
        messages: [
          ChatMessage(
            id: 'msg-10',
            threadId: 'chat-04',
            sender: ChatMessageSender.customer,
            text: 'Halo, kapan restok MiniDesk S2?',
            createdAt: twoDaysAgo.add(const Duration(hours: 4)),
          ),
        ],
      ),
    ];

    notifications = [
      AdminNotification(
        id: 'notif-01',
        type: NotificationType.chatNew,
        title: 'Pesan baru dari Andi Pratama',
        body: 'Apakah KeyDeck 75 bisa dikirim hari ini min?',
        createdAt: now.subtract(const Duration(minutes: 14)),
        targetRoute: '/chat/chat-01',
        isRead: false,
      ),
      AdminNotification(
        id: 'notif-02',
        type: NotificationType.orderNew,
        title: 'Pesanan baru GM-20261207-101',
        body: 'Andi Pratama memesan KeyDeck 75 senilai Rp1.170.000.',
        createdAt: now.subtract(const Duration(hours: 1)),
        targetRoute: '/pesanan/ord-demo-01',
        isRead: false,
      ),
      AdminNotification(
        id: 'notif-03',
        type: NotificationType.orderPaid,
        title: 'Pembayaran diterima GM-20261207-099',
        body: 'Siti Rahmawati melunasi Rp5.759.000, siap diproses.',
        createdAt: now.subtract(const Duration(hours: 2, minutes: 10)),
        targetRoute: '/pesanan/ord-demo-07',
        isRead: false,
      ),
      AdminNotification(
        id: 'notif-04',
        type: NotificationType.stockLow,
        title: 'Stok menipis: Koda Bar Mini',
        body: 'Tersisa 3 unit di gudang. Segera jadwalkan restok.',
        createdAt: now.subtract(const Duration(hours: 3)),
        targetRoute: '/produk/gm-06/edit',
        isRead: false,
      ),
      AdminNotification(
        id: 'notif-05',
        type: NotificationType.customerNew,
        title: 'Pelanggan baru bergabung',
        body: 'Maya Lestari baru saja mendaftarkan akun pelanggan.',
        createdAt: yesterday.add(const Duration(hours: 3)),
        targetRoute: '/pelanggan/usr-06',
        isRead: true,
      ),
      AdminNotification(
        id: 'notif-06',
        type: NotificationType.orderCancelled,
        title: 'Pesanan dibatalkan GM-20261121-019',
        body: 'Pesanan Pulse Buds Lite dibatalkan oleh pembeli.',
        createdAt: twoDaysAgo.add(const Duration(hours: 2)),
        targetRoute: '/pesanan/ord-demo-06',
        isRead: true,
      ),
    ];
  }
}
