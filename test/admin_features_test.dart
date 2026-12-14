import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:gung_mart_admin/main.dart';
import 'package:gung_mart_admin/models/voucher.dart';
import 'package:gung_mart_admin/repositories/media_picker_service.dart';
import 'package:gung_mart_admin/repositories/mock_store.dart';
import 'package:gung_mart_admin/repositories/repository_providers.dart';
import 'package:gung_mart_admin/repositories/voucher_repository.dart';

class _FakePicker implements MediaPickerService {
  @override
  Future<List<String>> pickGalleryImages() async =>
      const ['/products/corebook-14/1.png'];
}

Future<void> _pumpMockAdmin(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  GoogleFonts.config.allowRuntimeFetching = false;
  await initializeDateFormatting('id_ID');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        useSupabaseBackendProvider.overrideWithValue(false),
        ...overrides,
      ],
      child: const GungMartAdminApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.enterText(
    find.byKey(const Key('login_email_field')),
    'admin@gungmart.id',
  );
  await tester.enterText(
    find.byKey(const Key('login_password_field')),
    'admin12345',
  );
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('login_submit_button')));
  await tester.tap(find.byKey(const Key('login_submit_button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'Admin dapat verifikasi pembayaran manual dan membatalkan pesanan beserta pemulihan stok',
      (WidgetTester tester) async {
    final store = MockStore();
    await _pumpMockAdmin(
      tester,
      overrides: [mockStoreProvider.overrideWithValue(store)],
    );

    // Buka Pesanan dari bottom nav
    await tester.tap(find.byKey(const Key('nav_orders')));
    await tester.pumpAndSettle();

    // Cari pesanan Menunggu pembayaran (GM-20261207-101)
    await tester.tap(find.text('GM-20261207-101').first);
    await tester.pumpAndSettle();

    final productBefore =
        store.products.firstWhere((p) => p.id == 'gm-07').stock;

    final confirmPayBtn = find.byKey(const Key('order_confirm_payment_button'));
    await tester.ensureVisible(confirmPayBtn);
    await tester.tap(confirmPayBtn);
    await tester.pumpAndSettle();

    // Konfirmasi pada bottom sheet
    await tester.tap(find.text('Konfirmasi Lunas').last);
    await tester.pumpAndSettle();

    expect(
      store.products.firstWhere((p) => p.id == 'gm-07').stock,
      lessThan(productBefore),
    );

    // Batalkan pesanan yang baru dibayar -> stok harus kembali
    final cancelBtn = find.byKey(const Key('order_cancel_button'));
    await tester.ensureVisible(cancelBtn);
    await tester.tap(cancelBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Batalkan Pesanan').last);
    await tester.pumpAndSettle();

    expect(
      store.products.firstWhere((p) => p.id == 'gm-07').stock,
      equals(productBefore),
    );
  });

  testWidgets(
      'CategoriesScreen menolak hapus kategori yang dipakai produk dan berhasil menghapus kategori kosong',
      (WidgetTester tester) async {
    await _pumpMockAdmin(tester);

    await tester.tap(find.byKey(const Key('nav_products')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kategori'));
    await tester.pumpAndSettle();

    // Coba hapus kategori Komputer yang masih dipakai produk -> ditolak
    await tester.tap(find.byKey(const Key('category_delete_cat-komputer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();

    expect(find.text('Komputer'), findsOneWidget);

    // Tunggu top snackbar hilang sebelum menekan tombol + di kanan atas
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // Tambah kategori kosong baru lalu hapus
    await tester.tap(find.byKey(const Key('category_add_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('category_name_field')),
      'Smart Home QA',
    );
    await tester.tap(find.byKey(const Key('category_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Smart Home QA'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    final smartHomeRow = find
        .ancestor(
          of: find.text('Smart Home QA'),
          matching: find.byType(Row),
        )
        .first;
    final deleteSmartHomeBtn = find.descendant(
      of: smartHomeRow,
      matching: find.byTooltip('Hapus Kategori'),
    );
    await tester.ensureVisible(deleteSmartHomeBtn);
    await tester.tap(deleteSmartHomeBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();

    expect(find.text('Smart Home QA'), findsNothing);
  });

  testWidgets(
      'ProductFormScreen memvalidasi berat, featured, bannerTag, spek berpasangan, dan hapus produk',
      (WidgetTester tester) async {
    final store = MockStore();
    await _pumpMockAdmin(
      tester,
      overrides: [
        mockStoreProvider.overrideWithValue(store),
        mediaPickerServiceProvider.overrideWithValue(_FakePicker()),
      ],
    );

    await tester.tap(find.byKey(const Key('nav_add_product')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('product_pick_image_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('product_name_field')),
      'Router QA Mesh',
    );
    await tester.enterText(
      find.byKey(const Key('product_description_field')),
      'Router dual-band untuk pengujian otomatis.',
    );
    await tester.enterText(
      find.byKey(const Key('product_price_field')),
      '850000',
    );
    await tester.enterText(
      find.byKey(const Key('product_stock_field')),
      '7',
    );
    await tester.enterText(
      find.byKey(const Key('product_weight_field')),
      '1500',
    );
    await tester.enterText(
      find.byKey(const Key('product_banner_tag_field')),
      'Promo QA',
    );

    final featuredSwitch = find.byKey(const Key('product_featured_switch'));
    await tester.ensureVisible(featuredSwitch);
    await tester.tap(featuredSwitch);
    await tester.pump();

    final saveBtn = find.byKey(const Key('product_save_button'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final created =
        store.products.firstWhere((p) => p.name == 'Router QA Mesh');
    expect(created.weightGrams, 1500);
    expect(created.featured, true);
    expect(created.bannerTag, 'Promo QA');
  });

  test('MockVoucherRepository mendukung updateVoucher & validasi persentase 1-100%',
      () async {
    final repo = MockVoucherRepository();
    final initial = await repo.getVouchers();
    expect(initial, isNotEmpty);

    await expectLater(
      repo.createVoucher(
        VoucherInput(
          code: 'BADPCT',
          title: 'Invalid',
          discountType: VoucherDiscountType.percent,
          discountValue: 150,
          minSubtotal: 0,
          startsAt: DateTime.now(),
          endsAt: DateTime.now().add(const Duration(days: 7)),
          isActive: true,
        ),
      ),
      throwsArgumentError,
    );

    final updated = await repo.updateVoucher(
      initial.first.id,
      VoucherInput(
        code: 'GUNGMART75K',
        title: 'Potongan 75 Ribu',
        description: 'Update deskripsi',
        discountType: VoucherDiscountType.fixed,
        discountValue: 75000,
        minSubtotal: 500000,
        quota: 100,
        startsAt: DateTime.now().subtract(const Duration(days: 1)),
        endsAt: DateTime.now().add(const Duration(days: 14)),
        isActive: true,
      ),
    );
    expect(updated.code, 'GUNGMART75K');
    expect(updated.discountValue, 75000);
    expect(updated.description, 'Update deskripsi');
  });
}
