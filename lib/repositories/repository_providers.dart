import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_config.dart';
import '../models/admin_user.dart';
import 'auth_repository.dart';
import 'category_repository.dart';
import 'chat_repository.dart';
import 'customer_repository.dart';
import 'dashboard_repository.dart';
import 'discount_repository.dart';
import 'external_launcher_service.dart';
import 'media_picker_service.dart';
import 'mock_store.dart';
import 'notification_repository.dart';
import 'order_repository.dart';
import 'product_repository.dart';
import 'return_repository.dart';
import 'review_repository.dart';
import 'voucher_repository.dart';
import 'supabase/supabase_auth_repository.dart';
import 'supabase/supabase_category_repository.dart';
import 'supabase/supabase_chat_repository.dart';
import 'supabase/supabase_customer_repository.dart';
import 'supabase/supabase_dashboard_repository.dart';
import 'supabase/supabase_discount_repository.dart';
import 'supabase/supabase_notification_repository.dart';
import 'supabase/supabase_order_repository.dart';
import 'supabase/supabase_product_repository.dart';
import 'supabase/supabase_return_repository.dart';
import 'supabase/supabase_review_repository.dart';
import 'supabase/supabase_voucher_repository.dart';

final useSupabaseBackendProvider = Provider<bool>((ref) {
  return SupabaseConfig.isConfigured && SupabaseConfig.isInitialized;
});

final initialAdminUserProvider = Provider<AdminUser?>((ref) => null);

final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final mockStoreProvider = Provider<MockStore>((ref) {
  return MockStore();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseAuthRepository(ref.watch(supabaseClientProvider));
  }
  return MockAuthRepository(ref.watch(mockStoreProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseDashboardRepository(
      ref.watch(orderRepositoryProvider),
      ref.watch(productRepositoryProvider),
      ref.watch(returnRepositoryProvider),
    );
  }
  return MockDashboardRepository(ref.watch(mockStoreProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseOrderRepository(ref.watch(supabaseClientProvider));
  }
  return MockOrderRepository(ref.watch(mockStoreProvider));
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseProductRepository(ref.watch(supabaseClientProvider));
  }
  return MockProductRepository(ref.watch(mockStoreProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseCategoryRepository(ref.watch(supabaseClientProvider));
  }
  return MockCategoryRepository(ref.watch(mockStoreProvider));
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseCustomerRepository(ref.watch(supabaseClientProvider));
  }
  return MockCustomerRepository(ref.watch(mockStoreProvider));
});

final mediaPickerServiceProvider = Provider<MediaPickerService>((ref) {
  return ImagePickerMediaService();
});

final externalLauncherServiceProvider =
    Provider<ExternalLauncherService>((ref) {
  return UrlLauncherExternalService();
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseChatRepository(ref.watch(supabaseClientProvider));
  }
  return MockChatRepository(ref.watch(mockStoreProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseNotificationRepository(ref.watch(supabaseClientProvider));
  }
  return MockNotificationRepository(ref.watch(mockStoreProvider));
});

final discountRepositoryProvider = Provider<DiscountRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseDiscountRepository(ref.watch(supabaseClientProvider));
  }
  return MockDiscountRepository(ref.watch(mockStoreProvider));
});

final voucherRepositoryProvider = Provider<VoucherRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseVoucherRepository(ref.watch(supabaseClientProvider));
  }
  return MockVoucherRepository();
});

final returnRepositoryProvider = Provider<ReturnRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseReturnRepository(ref.watch(supabaseClientProvider));
  }
  return MockReturnRepository(ref.watch(mockStoreProvider));
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  if (ref.watch(useSupabaseBackendProvider)) {
    return SupabaseReviewRepository(ref.watch(supabaseClientProvider));
  }
  return MockReviewRepository(ref.watch(mockStoreProvider));
});
