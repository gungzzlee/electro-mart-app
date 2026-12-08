import '../models/order.dart';
import 'mock_store.dart';

/// Kontrak repository pesanan admin.
abstract interface class OrderRepository {
  Future<List<Order>> getOrders({
    OrderStatus? status,
    String? searchQuery,
  });

  Future<Order?> getOrderById(String orderId);

  Future<List<Order>> getOrdersByUserId(String userId);

  Future<Order> advanceOrderStatus({
    required String orderId,
    String? trackingNumber,
  });
}

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._store);

  final MockStore _store;

  @override
  Future<List<Order>> getOrders({
    OrderStatus? status,
    String? searchQuery,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final query = (searchQuery ?? '').trim().toLowerCase();

    final list = _store.orders.where((order) {
      if (status != null && order.status != status) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchNumber = order.orderNumber.toLowerCase().contains(query);
        final matchRecipient =
            order.address.recipientName.toLowerCase().contains(query);
        return matchNumber || matchRecipient;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return list;
  }

  @override
  Future<Order?> getOrderById(String orderId) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    for (final order in _store.orders) {
      if (order.id == orderId) {
        return order;
      }
    }
    return null;
  }

  @override
  Future<List<Order>> getOrdersByUserId(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _store.orders
        .where((o) => o.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Order> advanceOrderStatus({
    required String orderId,
    String? trackingNumber,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final index = _store.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw StateError('Pesanan tidak ditemukan.');
    }

    final current = _store.orders[index];
    final nextStatus = current.status.nextAdminStatus;
    if (nextStatus == null) {
      throw StateError(
        'Status "${current.status.label}" tidak memiliki langkah berikutnya.',
      );
    }

    final trimmedTracking = trackingNumber?.trim() ?? '';
    if (nextStatus == OrderStatus.dikirim && trimmedTracking.isEmpty) {
      throw ArgumentError('Nomor resi wajib diisi sebelum pesanan dikirim.');
    }

    final now = DateTime.now();
    final note = switch (nextStatus) {
      OrderStatus.diproses => 'Pesanan mulai dikemas oleh admin.',
      OrderStatus.dikirim =>
        'Paket diserahkan ke kurir ekspedisi (Resi: $trimmedTracking).',
      OrderStatus.selesai => 'Pesanan dikonfirmasi selesai oleh admin.',
      _ => null,
    };

    final updated = current.copyWith(
      status: nextStatus,
      trackingNumber: nextStatus == OrderStatus.dikirim
          ? trimmedTracking
          : current.trackingNumber,
      timeline: [
        ...current.timeline,
        OrderTimelineEntry(
          status: nextStatus,
          timestamp: now,
          note: note,
        ),
      ],
    );

    _store.orders[index] = updated;
    return updated;
  }
}
