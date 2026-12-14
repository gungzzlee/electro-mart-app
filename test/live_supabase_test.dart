import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gung_mart_admin/core/supabase_config.dart';
import 'package:gung_mart_admin/models/voucher.dart';
import 'package:gung_mart_admin/repositories/auth_repository.dart' as app_auth;
import 'package:gung_mart_admin/repositories/supabase/supabase_auth_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_category_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_customer_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_dashboard_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_notification_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_order_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_product_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_return_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_review_repository.dart';
import 'package:gung_mart_admin/repositories/supabase/supabase_voucher_repository.dart';

void main() {
  late SupabaseClient client;
  late SupabaseAuthRepository authRepo;

  setUpAll(() async {
    HttpOverrides.global = null;
    client = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.anonKey,
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
      ),
    );
    authRepo = SupabaseAuthRepository(client);
  });

  tearDownAll(() async {
    await client.auth.signOut();
    await client.dispose();
  });

  test('Live Supabase Auth: menolak customer/nonaktif dan menerima admin aktif',
      () async {
    await expectLater(
      authRepo.login(email: 'andi@gungmart.id', password: 'demo12345'),
      throwsA(isA<app_auth.AuthException>()),
    );

    await expectLater(
      authRepo.login(
        email: 'dina.kartika@example.com',
        password: 'demo12345',
      ),
      throwsA(isA<app_auth.AuthException>()),
    );

    final admin = await authRepo.login(
      email: 'admin@gungmart.id',
      password: 'password123',
    );
    expect(admin.email, 'admin@gungmart.id');
    expect(admin.role.name, 'admin');
  });

  test('Live Supabase Repositories: Products, Categories (CRUD+hapus), Vouchers (CRUD+validasi), Orders, Dashboard, Reviews, Returns & Notifications',
      () async {
    // Pastikan sudah login sebagai admin
    await authRepo.login(
      email: 'admin@gungmart.id',
      password: 'password123',
    );

    final productRepo = SupabaseProductRepository(client);
    final categoryRepo = SupabaseCategoryRepository(client);
    final voucherRepo = SupabaseVoucherRepository(client);
    final orderRepo = SupabaseOrderRepository(client);
    final returnRepo = SupabaseReturnRepository(client);
    final dashboardRepo = SupabaseDashboardRepository(
      orderRepo,
      productRepo,
      returnRepo,
    );
    final customerRepo = SupabaseCustomerRepository(client);
    final reviewRepo = SupabaseReviewRepository(client);
    final notifRepo = SupabaseNotificationRepository(client);

    // 1. Produk & Kategori live
    final products = await productRepo.getProducts(includeArchived: true);
    expect(products, isNotEmpty);
    expect(products.first.weightGrams, greaterThan(0));

    final categories = await categoryRepo.getCategories();
    expect(categories, isNotEmpty);

    // Tambah kategori sementara -> ubah -> hapus (cleanup)
    final tempCatName = 'QA Cat ${DateTime.now().millisecondsSinceEpoch}';
    final createdCat = await categoryRepo.createCategory(tempCatName);
    try {
      final renamed = await categoryRepo.updateCategory(
        id: createdCat.id,
        name: '$tempCatName Renamed',
      );
      expect(renamed.name, '$tempCatName Renamed');
    } finally {
      await categoryRepo.deleteCategory(createdCat.id);
    }

    // 2. Voucher CRUD + validasi persen > 100%
    final vouchers = await voucherRepo.getVouchers();
    expect(vouchers.any((v) => v.code == 'GUNGMART50K'), isTrue);

    await expectLater(
      voucherRepo.createVoucher(
        VoucherInput(
          code: 'QABAD120',
          title: 'Invalid',
          discountType: VoucherDiscountType.percent,
          discountValue: 120,
          minSubtotal: 0,
          startsAt: DateTime.now(),
          endsAt: DateTime.now().add(const Duration(days: 7)),
          isActive: true,
        ),
      ),
      throwsArgumentError,
    );

    final tempCode = 'QAV${DateTime.now().millisecondsSinceEpoch % 1000000}';
    final createdVoucher = await voucherRepo.createVoucher(
      VoucherInput(
        code: tempCode,
        title: 'Voucher QA Live',
        description: 'Uji live CRUD',
        discountType: VoucherDiscountType.percent,
        discountValue: 15,
        maxDiscount: 50000,
        minSubtotal: 100000,
        quota: 10,
        startsAt: DateTime.now().subtract(const Duration(hours: 1)),
        endsAt: DateTime.now().add(const Duration(days: 5)),
        isActive: true,
      ),
    );
    try {
      final updatedVoucher = await voucherRepo.updateVoucher(
        createdVoucher.id,
        VoucherInput(
          code: tempCode,
          title: 'Voucher QA Updated',
          description: 'Updated',
          discountType: VoucherDiscountType.percent,
          discountValue: 20,
          maxDiscount: 75000,
          minSubtotal: 150000,
          quota: 20,
          startsAt: createdVoucher.startsAt,
          endsAt: createdVoucher.endsAt,
          isActive: false,
        ),
      );
      expect(updatedVoucher.title, 'Voucher QA Updated');
      expect(updatedVoucher.discountValue, 20);
      expect(updatedVoucher.isActive, isFalse);
    } finally {
      await voucherRepo.deleteVoucher(createdVoucher.id);
    }

    // 3. Orders, Dashboard, Customers, Reviews, Returns, Notifications
    final orders = await orderRepo.getOrders();
    expect(orders, isNotEmpty);

    final summary = await dashboardRepo.getSummary();
    expect(summary.totalOrdersCount, orders.length);
    expect(summary.totalSales, greaterThanOrEqualTo(0));

    final customers = await customerRepo.getCustomers();
    expect(customers.any((c) => c.email == 'andi@gungmart.id'), isTrue);

    final reviews = await reviewRepo.getReviews();
    expect(reviews, isA<List>());

    final claims = await returnRepo.getClaims();
    expect(claims, isA<List>());

    final notifs = await notifRepo.getNotifications();
    expect(notifs, isA<List>());
  });
}
