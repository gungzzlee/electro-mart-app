import 'dart:math' as math;

import '../../models/dashboard_summary.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../models/return_claim.dart';
import '../dashboard_repository.dart';
import '../order_repository.dart';
import '../product_repository.dart';
import '../return_repository.dart';

class SupabaseDashboardRepository implements DashboardRepository {
  SupabaseDashboardRepository(
    this._orderRepository,
    this._productRepository,
    this._returnRepository,
  );

  final OrderRepository _orderRepository;
  final ProductRepository _productRepository;
  final ReturnRepository _returnRepository;

  @override
  Future<DashboardSummary> getSummary() async {
    final results = await Future.wait<dynamic>([
      _orderRepository.getOrders(),
      _productRepository.getProducts(includeArchived: false),
      _returnRepository.getClaims().catchError((_) => <ReturnClaim>[]),
    ]);

    final orders = results[0] as List<Order>;
    final products = results[1] as List<Product>;
    final claims = results[2] as List<ReturnClaim>;

    const paidStatuses = {
      OrderStatus.dibayar,
      OrderStatus.diproses,
      OrderStatus.dikirim,
      OrderStatus.selesai,
    };

    final refundedByOrderId = <String, int>{};
    for (final claim in claims) {
      if (claim.status == ReturnClaimStatus.selesai &&
          claim.resolution == ReturnResolution.refund &&
          claim.refundAmount > 0) {
        refundedByOrderId[claim.orderId] =
            (refundedByOrderId[claim.orderId] ?? 0) + claim.refundAmount;
      }
    }

    int netTotal(Order o) =>
        math.max(0, o.total - (refundedByOrderId[o.id] ?? 0));

    final totalSales = orders
        .where((o) => paidStatuses.contains(o.status))
        .fold<int>(0, (sum, o) => sum + netTotal(o));

    final ordersToProcessCount = orders
        .where(
          (o) =>
              o.status == OrderStatus.dibayar ||
              o.status == OrderStatus.diproses,
        )
        .length;

    final lowStockProducts = products
        .where((p) => !p.isArchived && p.stock <= 5)
        .toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));

    final recentOrders = List<Order>.from(orders)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return DashboardSummary(
      totalSales: totalSales,
      ordersToProcessCount: ordersToProcessCount,
      lowStockProducts: lowStockProducts,
      recentOrders: recentOrders.take(5).toList(),
      totalOrdersCount: orders.length,
      salesTrend: _buildSevenDayTrend(orders, paidStatuses, refundedByOrderId),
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
