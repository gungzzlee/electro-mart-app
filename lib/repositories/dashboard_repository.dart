import 'dart:math' as math;

import '../models/dashboard_summary.dart';
import '../models/order.dart';
import '../models/return_claim.dart';
import 'mock_store.dart';

/// Kontrak repository ringkasan Dashboard admin.
abstract interface class DashboardRepository {
  Future<DashboardSummary> getSummary();
}

class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository(this._store);

  final MockStore _store;

  @override
  Future<DashboardSummary> getSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));

    final paidStatuses = {
      OrderStatus.dibayar,
      OrderStatus.diproses,
      OrderStatus.dikirim,
      OrderStatus.selesai,
    };

    final refundedByOrderId = <String, int>{};
    for (final claim in _store.returnClaims) {
      if (claim.status == ReturnClaimStatus.selesai &&
          claim.resolution == ReturnResolution.refund &&
          claim.refundAmount > 0) {
        refundedByOrderId[claim.orderId] =
            (refundedByOrderId[claim.orderId] ?? 0) + claim.refundAmount;
      }
    }

    int netTotal(Order o) =>
        math.max(0, o.total - (refundedByOrderId[o.id] ?? 0));

    final totalSales = _store.orders
        .where((o) => paidStatuses.contains(o.status))
        .fold<int>(0, (sum, o) => sum + netTotal(o));

    final ordersToProcessCount = _store.orders
        .where(
          (o) =>
              o.status == OrderStatus.dibayar ||
              o.status == OrderStatus.diproses,
        )
        .length;

    final lowStockProducts = _store.products
        .where((p) => !p.isArchived && p.stock <= 5)
        .toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));

    final recentOrders = List<Order>.from(_store.orders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final salesTrend =
        _buildSevenDayTrend(_store.orders, paidStatuses, refundedByOrderId);

    return DashboardSummary(
      totalSales: totalSales,
      ordersToProcessCount: ordersToProcessCount,
      lowStockProducts: lowStockProducts,
      recentOrders: recentOrders.take(5).toList(),
      totalOrdersCount: _store.orders.length,
      salesTrend: salesTrend,
    );
  }

  List<SalesTrendPoint> _buildSevenDayTrend(
    List<Order> orders,
    Set<OrderStatus> paidStatuses,
    Map<String, int> refundedByOrderId,
  ) {
    final today = _dateOnly(DateTime.now());
    final revenueByDay = <DateTime, int>{};
    final countByDay = <DateTime, int>{};

    for (final order in orders) {
      if (!paidStatuses.contains(order.status)) continue;
      final day = _dateOnly(order.createdAt.toLocal());
      final net = math.max(0, order.total - (refundedByOrderId[order.id] ?? 0));
      revenueByDay[day] = (revenueByDay[day] ?? 0) + net;
      countByDay[day] = (countByDay[day] ?? 0) + 1;
    }

    return List.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      return SalesTrendPoint(
        date: day,
        revenue: revenueByDay[day] ?? 0,
        ordersCount: countByDay[day] ?? 0,
      );
    });
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}
