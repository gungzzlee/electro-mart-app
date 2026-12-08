import 'order.dart';
import 'product.dart';

/// Satu titik data harian untuk grafik tren penjualan Dashboard.
class SalesTrendPoint {
  const SalesTrendPoint({
    required this.date,
    required this.revenue,
    required this.ordersCount,
  });

  final DateTime date;
  final int revenue;
  final int ordersCount;
}

/// Ringkasan metrik untuk layar Dashboard admin.
class DashboardSummary {
  const DashboardSummary({
    required this.totalSales,
    required this.ordersToProcessCount,
    required this.lowStockProducts,
    required this.recentOrders,
    this.totalOrdersCount = 0,
    this.salesTrend = const [],
  });

  final int totalSales;
  final int ordersToProcessCount;
  final List<Product> lowStockProducts;
  final List<Order> recentOrders;
  final int totalOrdersCount;
  final List<SalesTrendPoint> salesTrend;
}
