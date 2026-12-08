import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';
import 'category_repository.dart';
import 'chat_repository.dart';
import 'customer_repository.dart';
import 'dashboard_repository.dart';
import 'external_launcher_service.dart';
import 'media_picker_service.dart';
import 'mock_store.dart';
import 'notification_repository.dart';
import 'order_repository.dart';
import 'product_repository.dart';

final mockStoreProvider = Provider<MockStore>((ref) {
  return MockStore();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository(ref.watch(mockStoreProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return MockDashboardRepository(ref.watch(mockStoreProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return MockOrderRepository(ref.watch(mockStoreProvider));
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return MockProductRepository(ref.watch(mockStoreProvider));
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return MockCategoryRepository(ref.watch(mockStoreProvider));
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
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
  return MockChatRepository(ref.watch(mockStoreProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return MockNotificationRepository(ref.watch(mockStoreProvider));
});
