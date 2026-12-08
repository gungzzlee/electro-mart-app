import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/order.dart';
import '../../repositories/repository_providers.dart';
import '../dashboard/dashboard_providers.dart';

/// Tab filter aktif di daftar pesanan (`null` berarti "Semua").
final orderStatusFilterProvider = StateProvider<OrderStatus?>((ref) => null);

/// Kata kunci pencarian nomor pesanan.
final orderSearchQueryProvider = StateProvider<String>((ref) => '');

/// Seluruh pesanan untuk menghitung jumlah per tab status.
final allOrdersProvider = FutureProvider.autoDispose<List<Order>>((ref) async {
  return ref.watch(orderRepositoryProvider).getOrders();
});

/// Pesanan terfilter berdasarkan tab status dan pencarian nomor pesanan.
final filteredOrdersProvider =
    FutureProvider.autoDispose<List<Order>>((ref) async {
  final status = ref.watch(orderStatusFilterProvider);
  final query = ref.watch(orderSearchQueryProvider);
  return ref
      .watch(orderRepositoryProvider)
      .getOrders(status: status, searchQuery: query);
});

/// Detail pesanan berdasarkan ID.
final orderDetailProvider =
    FutureProvider.autoDispose.family<Order?, String>((ref, orderId) async {
  return ref.watch(orderRepositoryProvider).getOrderById(orderId);
});

/// Controller mutasi status pesanan.
class OrderActionsController {
  OrderActionsController(this._ref);

  final Ref _ref;

  Future<Order> advanceStatus({
    required String orderId,
    String? trackingNumber,
  }) async {
    final updated = await _ref.read(orderRepositoryProvider).advanceOrderStatus(
          orderId: orderId,
          trackingNumber: trackingNumber,
        );
    _ref.invalidate(allOrdersProvider);
    _ref.invalidate(filteredOrdersProvider);
    _ref.invalidate(orderDetailProvider(orderId));
    _ref.invalidate(dashboardSummaryProvider);
    return updated;
  }
}

final orderActionsProvider = Provider<OrderActionsController>((ref) {
  return OrderActionsController(ref);
});
