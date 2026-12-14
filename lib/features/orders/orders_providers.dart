import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/order.dart';
import '../../repositories/repository_providers.dart';
import '../auth/auth_providers.dart';
import '../customers/customers_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../products/products_providers.dart';

/// Mengaktifkan sinkronisasi realtime tabel `orders` saat admin login.
final ordersRealtimeSyncProvider = Provider<void>((ref) {
  if (!ref.watch(useSupabaseBackendProvider)) return;
  final isAuthenticated =
      ref.watch(authProvider.select((s) => s.isAuthenticated));
  if (!isAuthenticated) return;

  final client = ref.watch(supabaseClientProvider);
  final pendingIds = <String>{};
  Timer? debounceTimer;
  var disposed = false;

  final channel = client
      .channel('admin-orders-sync')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'orders',
        callback: (payload) {
          if (disposed) return;
          final orderId =
              (payload.newRecord['id'] ?? payload.oldRecord['id'])?.toString();
          if (orderId != null && orderId.isNotEmpty) {
            pendingIds.add(orderId);
          }
          debounceTimer?.cancel();
          debounceTimer = Timer(const Duration(milliseconds: 160), () {
            if (disposed) return;
            ref.invalidate(allOrdersProvider);
            ref.invalidate(filteredOrdersProvider);
            ref.invalidate(dashboardSummaryProvider);
            final ids = pendingIds.toList();
            pendingIds.clear();
            for (final id in ids) {
              ref.invalidate(orderDetailProvider(id));
            }
          });
        },
      )
      .subscribe((status, [error]) {
        if (error != null) {
          debugPrint('[ordersRealtimeSyncProvider] $status: $error');
        }
      });

  ref.onDispose(() {
    disposed = true;
    debounceTimer?.cancel();
    try {
      client.removeChannel(channel);
    } catch (_) {}
  });
});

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

/// Pelacakan pengiriman pesanan berdasarkan ID pesanan.
final shipmentTrackingProvider = FutureProvider.autoDispose
    .family<ShipmentTrackingResult?, String>((ref, orderId) async {
  final repo = ref.watch(orderRepositoryProvider);
  final order = await repo.getOrderById(orderId);
  if (order == null ||
      order.trackingNumber == null ||
      order.trackingNumber!.trim().isEmpty) {
    return null;
  }
  return repo.trackShipment(order: order);
});

/// Controller mutasi status pesanan.
class OrderActionsController {
  OrderActionsController(this._ref);

  final Ref _ref;

  Future<Order> advanceStatus({
    required String orderId,
    String? trackingNumber,
    String? courierCode,
  }) async {
    final updated = await _ref.read(orderRepositoryProvider).advanceOrderStatus(
          orderId: orderId,
          trackingNumber: trackingNumber,
          courierCode: courierCode,
        );
    _ref.invalidate(allOrdersProvider);
    _ref.invalidate(filteredOrdersProvider);
    _ref.invalidate(orderDetailProvider(orderId));
    _ref.invalidate(shipmentTrackingProvider(orderId));
    _ref.invalidate(dashboardSummaryProvider);
    _ref.invalidate(customerOrdersProvider(updated.userId));
    return updated;
  }

  Future<Order> updateShippingTracking({
    required String orderId,
    required String courierCode,
    required String trackingNumber,
  }) async {
    final updated =
        await _ref.read(orderRepositoryProvider).updateShippingTracking(
              orderId: orderId,
              courierCode: courierCode,
              trackingNumber: trackingNumber,
            );
    _ref.invalidate(allOrdersProvider);
    _ref.invalidate(filteredOrdersProvider);
    _ref.invalidate(orderDetailProvider(orderId));
    _ref.invalidate(shipmentTrackingProvider(orderId));
    _ref.invalidate(dashboardSummaryProvider);
    _ref.invalidate(customerOrdersProvider(updated.userId));
    return updated;
  }

  Future<ShipmentTrackingResult> refreshTracking(Order order) async {
    final result = await _ref.read(orderRepositoryProvider).trackShipment(
          order: order,
          forceRefresh: true,
        );
    _ref.invalidate(shipmentTrackingProvider(order.id));
    return result;
  }

  Future<Order> cancelOrder({
    required String orderId,
    required String reason,
  }) async {
    final updated = await _ref.read(orderRepositoryProvider).cancelOrder(
          orderId: orderId,
          reason: reason,
        );
    _invalidateAfterOrderMutation(orderId, updated.userId, includeProducts: true);
    return updated;
  }

  Future<Order> confirmPayment({
    required String orderId,
    String paymentMethod = 'manual_admin',
    String note = 'Pembayaran dikonfirmasi manual oleh admin.',
  }) async {
    final updated = await _ref.read(orderRepositoryProvider).confirmPayment(
          orderId: orderId,
          paymentMethod: paymentMethod,
          note: note,
        );
    _invalidateAfterOrderMutation(orderId, updated.userId, includeProducts: true);
    return updated;
  }

  void _invalidateAfterOrderMutation(
    String orderId,
    String userId, {
    bool includeProducts = false,
  }) {
    _ref.invalidate(allOrdersProvider);
    _ref.invalidate(filteredOrdersProvider);
    _ref.invalidate(orderDetailProvider(orderId));
    _ref.invalidate(shipmentTrackingProvider(orderId));
    _ref.invalidate(dashboardSummaryProvider);
    _ref.invalidate(customerOrdersProvider(userId));
    if (includeProducts) {
      _ref.invalidate(productsListProvider);
      _ref.invalidate(allProductsCountProvider);
    }
  }
}

final orderActionsProvider = Provider<OrderActionsController>((ref) {
  return OrderActionsController(ref);
});
