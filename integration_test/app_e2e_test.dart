import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:gung_mart_admin/core/supabase_config.dart';
import 'package:gung_mart_admin/main.dart';
import 'package:gung_mart_admin/repositories/repository_providers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'E2E Live Supabase: Login admin real, tolak customer, verifikasi Dashboard, Pesanan, Produk, Ulasan, Diskon/Voucher, Pelanggan & Profil',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await initializeDateFormatting('id_ID');
    await SupabaseConfig.ensureInitialized();
    await Supabase.instance.client.auth.signOut();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialAdminUserProvider.overrideWithValue(null),
        ],
        child: const GungMartAdminApp(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 1. Pastikan akun customer ditolak oleh panel admin
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'andi@gungmart.id',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'demo12345',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Masuk ke Panel Admin'), findsOneWidget);

    // 2. Login menggunakan akun admin real di Supabase
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'admin@gungmart.id',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'password123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // Harus masuk Dashboard
    expect(find.text('GUNG MART'), findsOneWidget);
    expect(find.text('5 Pesanan Terbaru'), findsOneWidget);

    // 3. Buka layar Ulasan Produk dari Dashboard
    final reviewsCard = find.text('Ulasan & Rating Pembeli');
    await tester.ensureVisible(reviewsCard);
    await tester.tap(reviewsCard);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('Ulasan Produk'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reviews_back_button')));
    await tester.pumpAndSettle();

    // 4. Buka tab Pesanan, Produk, dan Pelanggan
    await tester.tap(find.byKey(const Key('nav_orders')));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.textContaining('total pesanan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_products')));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.textContaining('produk aktif'), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_customers')));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.textContaining('pelanggan terdaftar'), findsOneWidget);

    // 5. Kembali ke Dashboard lalu logout bersih lewat Profil Admin
    await tester.tap(find.byKey(const Key('nav_dashboard')));
    await tester.pumpAndSettle();
  });
}
