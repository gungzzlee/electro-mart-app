import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:gung_mart_admin/main.dart';
import 'package:gung_mart_admin/models/order.dart';
import 'package:gung_mart_admin/repositories/external_launcher_service.dart';
import 'package:gung_mart_admin/repositories/media_picker_service.dart';
import 'package:gung_mart_admin/repositories/order_repository.dart';
import 'package:gung_mart_admin/repositories/repository_providers.dart';

class _FakeMediaPickerService implements MediaPickerService {
  _FakeMediaPickerService(this.batches);

  final List<List<String>> batches;
  int _callIndex = 0;

  @override
  Future<List<String>> pickGalleryImages() async {
    if (batches.isEmpty) return const [];
    final idx = _callIndex < batches.length ? _callIndex : batches.length - 1;
    _callIndex++;
    return batches[idx];
  }
}

class _FakeExternalLauncherService implements ExternalLauncherService {
  final List<String> calledPhones = [];
  final List<String> sentEmails = [];

  @override
  Future<bool> callPhone(String phone) async {
    calledPhones.add(phone);
    return true;
  }

  @override
  Future<bool> sendEmail(String email) async {
    sentEmails.add(email);
    return true;
  }
}

class _FailingOrderRepository implements OrderRepository {
  @override
  Future<Order> advanceOrderStatus({
    required String orderId,
    String? trackingNumber,
  }) {
    throw Exception('Koneksi gagal');
  }

  @override
  Future<Order?> getOrderById(String orderId) async => null;

  @override
  Future<List<Order>> getOrders({OrderStatus? status, String? searchQuery}) {
    return Future.error(Exception('Server tidak merespons'));
  }

  @override
  Future<List<Order>> getOrdersByUserId(String userId) async => const [];
}

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Size physicalSize = const Size(1170, 2532),
  double devicePixelRatio = 3.0,
}) async {
  tester.view.physicalSize = physicalSize;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(tester.view.reset);

  GoogleFonts.config.allowRuntimeFetching = false;
  await initializeDateFormatting('id_ID');
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: const GungMartAdminApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _loginAsDemoAdmin(WidgetTester tester) async {
  final demoBtn = find.byKey(const Key('login_demo_button'));
  await tester.ensureVisible(demoBtn);
  await tester.tap(demoBtn);
  await tester.pump();
  final submitBtn = find.byKey(const Key('login_submit_button'));
  await tester.ensureVisible(submitBtn);
  await tester.tap(submitBtn);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Login hanya menerima ADMIN dan menampilkan Dashboard',
      (WidgetTester tester) async {
    await _pumpApp(tester);

    expect(find.text('Masuk ke Panel Admin'), findsOneWidget);
    expect(find.text('Daftar'), findsNothing);

    // Uji login akun customer ditolak.
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'andi.pratama@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'demo12345',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Akses ditolak. Hanya akun dengan role ADMIN yang dapat masuk.'),
      findsOneWidget,
    );

    // Isi akun demo ADMIN dan masuk ke Dashboard.
    await _loginAsDemoAdmin(tester);

    expect(find.text('Ringkasan Toko'), findsOneWidget);
    expect(find.text('Total Penjualan'), findsOneWidget);
    expect(find.text('Pesanan'), findsOneWidget);
    expect(find.text('Perlu Diproses'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tren Penjualan'), 300);
    expect(find.text('Tren Penjualan'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('5 Pesanan Terbaru'), 300);
    expect(find.text('5 Pesanan Terbaru'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_logout_button')), findsOneWidget);
  });

  testWidgets('Analitik dari kartu Total Penjualan menampilkan periode dan grafik batang',
      (WidgetTester tester) async {
    await _pumpApp(tester);
    await _loginAsDemoAdmin(tester);

    await tester.tap(find.byKey(const Key('dashboard_sales_card')));
    await tester.pumpAndSettle();

    expect(find.text('Analitik Penjualan'), findsOneWidget);
    expect(find.text('Grafik Pendapatan'), findsOneWidget);
    expect(find.text('Total Pendapatan (Minggu)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('analytics_period_today')));
    await tester.pumpAndSettle();
    expect(find.text('Total Pendapatan (Hari ini)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('analytics_period_month')));
    await tester.pumpAndSettle();
    expect(find.text('Total Pendapatan (Bulan)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('analytics_bar_0')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('analytics_back_button')));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Toko'), findsOneWidget);
  });

  testWidgets('Alur pesanan: cari nomor pesanan dan kirim wajib resi',
      (WidgetTester tester) async {
    await _pumpApp(tester);
    await _loginAsDemoAdmin(tester);

    // Buka tab Pesanan lewat bottom nav.
    await tester.tap(find.byKey(const Key('nav_orders')));
    await tester.pumpAndSettle();

    // Cari pesanan berstatus Diproses.
    await tester.enterText(
      find.byKey(const Key('orders_search_field')),
      'GM-20261205-082',
    );
    await tester.pumpAndSettle();

    final orderCards = find.text('GM-20261205-082');
    expect(orderCards, findsNWidgets(2)); // search field + card
    expect(
      find.byKey(const Key('order_product_image_ord-demo-03')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('order_user_avatar_ord-demo-03')),
      findsOneWidget,
    );
    expect(find.textContaining('Andi · '), findsOneWidget);
    await tester.tap(orderCards.last);
    await tester.pumpAndSettle();

    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Kirim Pesanan'), findsOneWidget);

    // Tekan Kirim Pesanan -> validasi resi wajib diisi via bottom sheet.
    await tester.tap(find.byKey(const Key('order_next_status_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('order_confirm_ship_button')));
    await tester.pumpAndSettle();
    expect(find.text('Nomor resi wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('order_tracking_field')),
      'GMEXP-99112233',
    );
    await tester.tap(find.byKey(const Key('order_confirm_ship_button')));
    await tester.pumpAndSettle();

    expect(find.text('No. Resi: GMEXP-99112233'), findsOneWidget);
    expect(find.text('Tandai Selesai'), findsOneWidget);
  });

  testWidgets(
      'Produk, Kategori bottom sheet, foto bebas jumlah (>5) dengan hapus, dan arsipkan',
      (WidgetTester tester) async {
    await _pumpApp(
      tester,
      overrides: [
        mediaPickerServiceProvider.overrideWithValue(
          _FakeMediaPickerService([
            [
              '/products/corebook-14/1.png',
              '/products/corebook-14/2.png',
              '/products/corebook-14/3.png',
              '/products/corebook-14/4.png',
              '/products/corebook-14/5.png',
              '/products/pulse-x/1.png',
            ],
            [
              '/products/tabnote-11/1.png',
            ],
          ]),
        ),
      ],
    );
    await _loginAsDemoAdmin(tester);

    // Buka tab Produk lewat bottom nav.
    await tester.tap(find.byKey(const Key('nav_products')));
    await tester.pumpAndSettle();

    // Verifikasi 4 kartu ringkas dan segmented control.
    expect(find.text('Total Produk'), findsOneWidget);
    expect(find.text('Unit Terjual'), findsOneWidget);
    expect(find.text('Pendapatan'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);
    expect(find.text('Terlaris'), findsOneWidget);

    // Buka layar Kategori dari Produk dan tambah kategori baru via bottom sheet.
    await tester.tap(find.byKey(const Key('products_categories_button')));
    await tester.pumpAndSettle();
    expect(find.text('Komputer'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category_add_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('category_name_field')),
      'Monitor',
    );
    await tester.tap(find.byKey(const Key('category_save_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gung_top_snackbar')), findsOneWidget);
    expect(find.text('Monitor'), findsOneWidget);

    // Tunggu top snackbar selesai auto-dismiss lalu kembali ke daftar Produk.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('categories_back_button')));
    await tester.pumpAndSettle();

    // Tambah produk baru lewat tombol tengah cobalt dan uji foto > 5.
    await tester.tap(find.byKey(const Key('nav_add_product')));
    await tester.pumpAndSettle();

    // Uji validasi minimal 1 foto saat mencoba simpan kosong.
    await tester.tap(find.byKey(const Key('product_save_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Minimal 1 foto produk wajib ditambahkan.'),
      findsOneWidget,
    );

    // Pilih 6 foto sekaligus (tanpa batas 5 foto).
    await tester.tap(find.byKey(const Key('product_pick_image_button')));
    await tester.pumpAndSettle();
    expect(find.text('6 foto'), findsOneWidget);
    expect(find.text('Sampul'), findsOneWidget);

    // Tambah lagi 1 foto -> total 7 foto, kotak "+" tetap tersedia di akhir grid.
    await tester.tap(find.byKey(const Key('product_pick_image_button')));
    await tester.pumpAndSettle();
    expect(find.text('7 foto'), findsOneWidget);
    expect(find.byKey(const Key('product_pick_image_button')), findsOneWidget);

    // Hapus 1 foto -> tersisa 6 foto.
    await tester.tap(find.byKey(const Key('product_delete_image_1')));
    await tester.pumpAndSettle();
    expect(find.text('6 foto'), findsOneWidget);

    // Kembali dan uji arsipkan produk dengan konfirmasi bottom sheet.
    await tester.tap(find.byKey(const Key('product_form_back_button')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Corebook 14'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Corebook 14'));
    await tester.pumpAndSettle();

    final archiveButton = find.byKey(const Key('product_archive_button'));
    await tester.scrollUntilVisible(
      archiveButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(archiveButton);
    await tester.pumpAndSettle();

    expect(find.text('Arsipkan Produk?'), findsOneWidget);
    await tester.tap(find.text('Arsipkan'));
    await tester.pumpAndSettle();

    expect(find.text('Corebook 14'), findsNothing);
  });

  testWidgets(
      'Pelanggan: ringkasan, filter, aksi telepon/email/salin, detail, dan nonaktifkan',
      (WidgetTester tester) async {
    final fakeLauncher = _FakeExternalLauncherService();
    await _pumpApp(
      tester,
      overrides: [
        externalLauncherServiceProvider.overrideWithValue(fakeLauncher),
      ],
    );
    await _loginAsDemoAdmin(tester);

    await tester.tap(find.byKey(const Key('nav_customers')));
    await tester.pumpAndSettle();

    // Header ringkasan 3 kartu & filter chip
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Baru bulan ini'), findsOneWidget);
    expect(find.byKey(const Key('customer_filter_all')), findsOneWidget);
    expect(find.byKey(const Key('customer_filter_active')), findsOneWidget);
    expect(find.byKey(const Key('customer_filter_inactive')), findsOneWidget);
    expect(find.byKey(const Key('customer_filter_newThisMonth')), findsOneWidget);

    // Total belanja Andi Pratama hanya dari pesanan terbayar (Rp16.928.000)
    final callBtn = find.byKey(const Key('customer_call_usr-demo-01'));
    await tester.scrollUntilVisible(
      callBtn,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(callBtn), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(find.text('Rp16.928.000'), findsOneWidget);

    // Uji tombol Telepon dan Email memanggil launcher
    await tester.tap(callBtn);
    await tester.pumpAndSettle();
    expect(fakeLauncher.calledPhones, ['081200000001']);

    await tester.tap(find.byKey(const Key('customer_email_usr-demo-01')));
    await tester.pumpAndSettle();
    expect(fakeLauncher.sentEmails, ['andi.pratama@example.com']);

    // Uji tombol Salin nomor menampilkan snackbar di bagian atas
    await tester.tap(find.byKey(const Key('customer_copy_usr-demo-01')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('gung_top_snackbar')), findsOneWidget);
    expect(find.text('Nomor 081200000001 disalin.'), findsOneWidget);
    final snackRect = tester.getRect(find.byKey(const Key('gung_top_snackbar')));
    expect(snackRect.top, lessThan(120));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gung_top_snackbar')), findsNothing);

    // Gulir kembali ke atas untuk menguji filter chip Nonaktif
    await tester.scrollUntilVisible(
      find.text('Total'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customer_filter_inactive')));
    await tester.pumpAndSettle();
    expect(find.text('Dina Kartika'), findsOneWidget);
    expect(find.text('Andi Pratama'), findsNothing);

    // Uji chip Baru menampilkan pelanggan baru bulan ini (Maya Lestari)
    await tester.tap(find.byKey(const Key('customer_filter_newThisMonth')));
    await tester.pumpAndSettle();
    expect(find.text('Maya Lestari'), findsOneWidget);

    await tester.tap(find.byKey(const Key('customer_filter_all')));
    await tester.pumpAndSettle();

    // Masuk ke detail pelanggan lewat tombol kapsul Lihat detail
    final detailBtn = find.byKey(const Key('customer_detail_btn_usr-demo-01'));
    await tester.scrollUntilVisible(
      detailBtn,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(detailBtn), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(detailBtn);
    await tester.pumpAndSettle();

    expect(find.text('Kontak'), findsOneWidget);
    expect(find.text('Alamat'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Riwayat Pesanan'), 300);
    expect(find.text('Riwayat Pesanan'), findsOneWidget);
    expect(find.text('GM-20261207-101'), findsOneWidget);

    // Gulir kembali ke tombol nonaktifkan dan uji konfirmasi bottom sheet.
    final toggleBtn = find.byKey(const Key('customer_toggle_status_button'));
    await tester.scrollUntilVisible(toggleBtn, -300);
    await tester.tap(toggleBtn);
    await tester.pumpAndSettle();
    expect(find.text('Nonaktifkan Pelanggan?'), findsOneWidget);

    await tester.tap(find.text('Nonaktifkan'));
    await tester.pumpAndSettle();
    expect(find.text('Nonaktif'), findsOneWidget);
    expect(find.text('Aktifkan Pelanggan'), findsOneWidget);
  });

  testWidgets('Keadaan error pada daftar menampilkan Coba Lagi',
      (WidgetTester tester) async {
    await _pumpApp(
      tester,
      overrides: [
        orderRepositoryProvider.overrideWithValue(_FailingOrderRepository()),
      ],
    );
    await _loginAsDemoAdmin(tester);

    await tester.tap(find.byKey(const Key('nav_orders')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets(
      'Semua layar utama rapi di lebar 360 dan konten paling bawah tidak tertutup bottom nav',
      (WidgetTester tester) async {
    await _pumpApp(
      tester,
      physicalSize: const Size(360, 780),
      devicePixelRatio: 1.0,
    );
    await _loginAsDemoAdmin(tester);

    // 5 tombol bulat bottom nav memiliki area sentuh >= 48.
    final navKeys = [
      const Key('nav_dashboard'),
      const Key('nav_orders'),
      const Key('nav_add_product'),
      const Key('nav_products'),
      const Key('nav_customers'),
    ];
    for (final key in navKeys) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    // Dashboard item ke-5 tidak tertutup bottom nav saat digulir ke bawah.
    await tester.scrollUntilVisible(find.text('GM-20261204-077'), 300);
    await tester.pumpAndSettle();
    final lastOrderRect = tester.getRect(find.text('GM-20261204-077'));
    final navRect = tester.getRect(find.byKey(const Key('nav_orders')));
    expect(lastOrderRect.bottom, lessThan(navRect.top));

    // Buka tab Produk & Pelanggan pada lebar 360 tanpa overflow.
    await tester.tap(find.byKey(const Key('nav_products')));
    await tester.pumpAndSettle();
    expect(find.text('Produk'), findsOneWidget);

    // Buka tab Pelanggan pada lebar 360 tanpa overflow & uji tinggi bottom sheet >= 50%.
    await tester.tap(find.byKey(const Key('nav_customers')));
    await tester.pumpAndSettle();
    expect(find.text('Pelanggan'), findsOneWidget);
    expect(find.byKey(const Key('customers_search_toggle')), findsOneWidget);
    expect(find.byKey(const Key('customers_sort_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('customers_sort_button')));
    await tester.pumpAndSettle();
    final sortSheetRect =
        tester.getRect(find.byKey(const Key('gung_bottom_sheet_container')));
    expect(sortSheetRect.height, greaterThanOrEqualTo(780 * 0.50));
    await tester.tap(find.text('Nama A–Z'));
    await tester.pumpAndSettle();

    // Buka form tambah produk pada lebar 360 tanpa overflow.
    await tester.tap(find.byKey(const Key('nav_add_product')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('product_save_button')), findsOneWidget);
  });

  testWidgets(
      'Chat dan Notifikasi: badge header, daftar/ruang chat tanpa bottom nav, balasan cepat, dan tandai semua dibaca',
      (WidgetTester tester) async {
    await _pumpApp(
      tester,
      physicalSize: const Size(360, 780),
      devicePixelRatio: 1.0,
    );
    await _loginAsDemoAdmin(tester);

    // Header Dashboard memiliki tombol Chat dan Lonceng
    expect(find.byKey(const Key('dashboard_chat_button')), findsOneWidget);
    expect(
      find.byKey(const Key('dashboard_notifications_button')),
      findsOneWidget,
    );

    // Buka Daftar Chat
    await tester.tap(find.byKey(const Key('dashboard_chat_button')));
    await tester.pumpAndSettle();
    expect(find.text('Chat Pelanggan'), findsOneWidget);
    expect(find.byKey(const Key('chat_filter_all')), findsOneWidget);
    expect(find.byKey(const Key('chat_filter_unread')), findsOneWidget);

    // Uji filter Belum dibaca lalu kembali ke Semua
    await tester.tap(find.byKey(const Key('chat_filter_unread')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat_thread_chat-03')), findsNothing);
    expect(find.byKey(const Key('chat_thread_chat-01')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat_filter_all')));
    await tester.pumpAndSettle();

    // Masuk ke Ruang Chat -> tanpa bottom nav
    await tester.tap(find.byKey(const Key('chat_thread_chat-01')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_dashboard')), findsNothing);
    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);

    // Kirim balasan cepat dan pesan teks -> status Terkirim muncul
    await tester.tap(find.byKey(const Key('chat_quick_reply_0')));
    await tester.pumpAndSettle();
    expect(find.text('Halo! Ada yang bisa dibantu?'), findsNWidgets(2));
    expect(find.text('Terkirim'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('chat_message_input')),
      'Siap dikirim hari ini kak.',
    );
    await tester.tap(find.byKey(const Key('chat_send_button')));
    await tester.pumpAndSettle();
    expect(find.text('Siap dikirim hari ini kak.'), findsOneWidget);

    // Kembali ke Dashboard lalu buka Notifikasi
    await tester.tap(find.byKey(const Key('chat_room_back_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat_list_back_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dashboard_notifications_button')));
    await tester.pumpAndSettle();
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Sebelumnya'), findsOneWidget);

    // Tandai semua dibaca
    await tester.tap(find.byKey(const Key('notifications_mark_all_read')));
    await tester.pumpAndSettle();
    expect(find.text('Semua sudah dibaca'), findsOneWidget);

    // Tunggu top snackbar auto-dismiss sebelum ketuk notifikasi terkait
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Ketuk notifikasi pesanan membuka Detail Pesanan yang punya tombol Chat
    await tester.tap(find.byKey(const Key('notif_card_notif-02')));
    await tester.pumpAndSettle();
    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.byKey(const Key('order_chat_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('order_chat_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chat_message_input')), findsOneWidget);
  });
}
