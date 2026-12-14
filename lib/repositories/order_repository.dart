import 'dart:convert';
import 'dart:io';

import '../core/supabase_config.dart';
import '../core/tracking_generator.dart';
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
    String? courierCode,
  });

  Future<Order> updateShippingTracking({
    required String orderId,
    required String courierCode,
    required String trackingNumber,
  });

  Future<Order> cancelOrder({
    required String orderId,
    required String reason,
  });

  Future<Order> confirmPayment({
    required String orderId,
    String paymentMethod = 'manual_admin',
    String note = 'Pembayaran dikonfirmasi manual oleh admin.',
  });

  Future<ShipmentTrackingResult> trackShipment({
    required Order order,
    bool forceRefresh = false,
  });
}

class _CachedTrackingEntry {
  const _CachedTrackingEntry({
    required this.result,
    required this.expiresAt,
  });

  final ShipmentTrackingResult result;
  final DateTime expiresAt;
}

class MockOrderRepository implements OrderRepository {
  MockOrderRepository(this._store);

  final MockStore _store;
  final Map<String, _CachedTrackingEntry> _trackingCache = {};

  static const String _binderbyteApiKey = SupabaseConfig.binderbyteApiKey;

  static const List<String> _sandboxPrefixes = [
    'GMEXP-',
    'DEMO-',
    'DUMMY-',
    'ERR-',
  ];

  bool _isSandboxAwb(String awb) {
    final upper = awb.trim().toUpperCase();
    return _sandboxPrefixes.any(upper.startsWith) ||
        TrackingGenerator.isGeneratedSandboxAwb(upper);
  }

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
    String? courierCode,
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

    final trimmedTracking = (trackingNumber ?? '').trim().toUpperCase();
    if (nextStatus == OrderStatus.dikirim && trimmedTracking.isEmpty) {
      throw ArgumentError('Nomor resi wajib diisi sebelum pesanan dikirim.');
    }

    final resolvedCourier =
        ShippingCourier.fromCode(courierCode ?? current.courierCode);

    final now = DateTime.now();
    final note = switch (nextStatus) {
      OrderStatus.diproses => 'Pesanan mulai dikemas oleh admin.',
      OrderStatus.dikirim =>
        'Paket diserahkan ke ${resolvedCourier.label} (Resi: $trimmedTracking).',
      OrderStatus.selesai => 'Pesanan dikonfirmasi selesai oleh admin.',
      _ => null,
    };

    final updated = current.copyWith(
      status: nextStatus,
      courierCode: nextStatus == OrderStatus.dikirim
          ? resolvedCourier.code
          : current.courierCode,
      courierName: nextStatus == OrderStatus.dikirim
          ? resolvedCourier.label
          : current.courierName,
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

  @override
  Future<Order> updateShippingTracking({
    required String orderId,
    required String courierCode,
    required String trackingNumber,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final index = _store.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw StateError('Pesanan tidak ditemukan.');
    }

    final trimmedTracking = trackingNumber.trim().toUpperCase();
    if (trimmedTracking.isEmpty) {
      throw ArgumentError('Nomor resi wajib diisi.');
    }

    final current = _store.orders[index];
    final courier = ShippingCourier.fromCode(courierCode);

    final updatedTimeline = [...current.timeline];
    final shippedIndex =
        updatedTimeline.lastIndexWhere((e) => e.status == OrderStatus.dikirim);
    if (shippedIndex != -1) {
      updatedTimeline[shippedIndex] = OrderTimelineEntry(
        status: OrderStatus.dikirim,
        timestamp: updatedTimeline[shippedIndex].timestamp,
        note:
            'Resi diperbarui untuk ${courier.label} (Resi: $trimmedTracking).',
      );
    }

    final updated = current.copyWith(
      courierCode: courier.code,
      courierName: courier.label,
      trackingNumber: trimmedTracking,
      timeline: updatedTimeline,
    );
    _store.orders[index] = updated;
    return updated;
  }

  @override
  Future<Order> cancelOrder({
    required String orderId,
    required String reason,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _store.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw StateError('Pesanan tidak ditemukan.');
    }
    final current = _store.orders[index];
    if (!current.canAdminCancel) {
      throw StateError(
        'Pesanan berstatus "${current.status.label}" tidak dapat dibatalkan.',
      );
    }

    if (current.status == OrderStatus.dibayar ||
        current.status == OrderStatus.diproses) {
      for (final item in current.items) {
        final pIdx = _store.products.indexWhere((p) => p.id == item.productId);
        if (pIdx >= 0) {
          final prod = _store.products[pIdx];
          _store.products[pIdx] = prod.copyWith(stock: prod.stock + item.quantity);
        }
      }
    }

    final note =
        reason.trim().isNotEmpty ? reason.trim() : 'Dibatalkan oleh admin.';
    final updated = current.copyWith(
      status: OrderStatus.dibatalkan,
      paymentStatus:
          current.status == OrderStatus.menungguPembayaran ? 'cancelled' : current.paymentStatus,
      timeline: [
        ...current.timeline,
        OrderTimelineEntry(
          status: OrderStatus.dibatalkan,
          timestamp: DateTime.now(),
          note: note,
        ),
      ],
    );
    _store.orders[index] = updated;
    return updated;
  }

  @override
  Future<Order> confirmPayment({
    required String orderId,
    String paymentMethod = 'manual_admin',
    String note = 'Pembayaran dikonfirmasi manual oleh admin.',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _store.orders.indexWhere((o) => o.id == orderId);
    if (index == -1) {
      throw StateError('Pesanan tidak ditemukan.');
    }
    final current = _store.orders[index];
    if (current.status != OrderStatus.menungguPembayaran) {
      throw StateError('Pesanan ini sudah diproses atau dibatalkan.');
    }

    for (final item in current.items) {
      final pIdx = _store.products.indexWhere((p) => p.id == item.productId);
      if (pIdx >= 0) {
        final prod = _store.products[pIdx];
        if (prod.stock < item.quantity) {
          throw StateError('Stok ${prod.name} tidak mencukupi.');
        }
      }
    }
    for (final item in current.items) {
      final pIdx = _store.products.indexWhere((p) => p.id == item.productId);
      if (pIdx >= 0) {
        final prod = _store.products[pIdx];
        _store.products[pIdx] = prod.copyWith(stock: prod.stock - item.quantity);
      }
    }

    final updated = current.copyWith(
      status: OrderStatus.dibayar,
      paymentMethod: paymentMethod,
      paymentStatus: 'paid',
      timeline: [
        ...current.timeline,
        OrderTimelineEntry(
          status: OrderStatus.dibayar,
          timestamp: DateTime.now(),
          note: note,
        ),
      ],
    );
    _store.orders[index] = updated;
    return updated;
  }

  @override
  Future<ShipmentTrackingResult> trackShipment({
    required Order order,
    bool forceRefresh = false,
  }) async {
    final awb = (order.trackingNumber ?? '').trim().toUpperCase();
    if (awb.isEmpty) {
      throw StateError('Nomor resi belum tersedia untuk pesanan ini.');
    }

    final courier = ShippingCourier.fromCode(order.courierCode);
    final useSandbox = _isSandboxAwb(awb) || _binderbyteApiKey.trim().isEmpty;

    if (useSandbox) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      return _buildSandboxResult(
        courier: courier,
        awb: awb,
        order: order,
      );
    }

    final cacheKey = '${courier.code}:$awb';
    final now = DateTime.now();
    final cached = _trackingCache[cacheKey];
    if (!forceRefresh && cached != null && cached.expiresAt.isAfter(now)) {
      return ShipmentTrackingResult(
        isSandbox: cached.result.isSandbox,
        cached: true,
        courierName: cached.result.courierName,
        awb: cached.result.awb,
        status: cached.result.status,
        service: cached.result.service,
        origin: cached.result.origin,
        destination: cached.result.destination,
        events: cached.result.events,
      );
    }

    final result = await _fetchLiveBinderbyte(
      courier: courier,
      awb: awb,
      recipientPhone: order.address.phone,
    );

    final ttl = result.isDelivered
        ? const Duration(hours: 24)
        : const Duration(minutes: 30);
    _trackingCache[cacheKey] = _CachedTrackingEntry(
      result: result,
      expiresAt: now.add(ttl),
    );
    return result;
  }

  ShipmentTrackingResult _buildSandboxResult({
    required ShippingCourier courier,
    required String awb,
    required Order order,
  }) {
    if (awb.startsWith('ERR-') || awb.startsWith('DUMMY-ERR')) {
      throw StateError(
        'Nomor resi tidak ditemukan di sistem kurir.',
      );
    }

    final isDelivered = order.status == OrderStatus.selesai ||
        awb.contains('DONE') ||
        awb.contains('DELIVERED') ||
        awb == 'GMEXP-7731904412' ||
        awb == 'GMEXP-6610492218';

    final destination = order.address.city.toUpperCase();
    final receiver = order.address.recipientName.toUpperCase();
    final now = DateTime.now();

    String fmt(DateTime dt) {
      final y = dt.year.toString().padLeft(4, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final d = dt.day.toString().padLeft(2, '0');
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$y-$m-$d $hh:$mm:00';
    }

    final t0 = now.subtract(const Duration(hours: 36));
    final t1 = now.subtract(const Duration(hours: 28));
    final t2 = now.subtract(const Duration(hours: 14));
    final t3 = now.subtract(const Duration(hours: 4));
    final t4 = now.subtract(const Duration(minutes: 45));

    final events = isDelivered
        ? [
            ShipmentTrackingEvent(
              date: fmt(t4),
              description: 'DELIVERED TO [$receiver | YBS]',
              location: destination,
            ),
            ShipmentTrackingEvent(
              date: fmt(t3),
              description:
                  'WITH DELIVERY COURIER [${courier.label} menuju alamat penerima]',
              location: destination,
            ),
            ShipmentTrackingEvent(
              date: fmt(t2),
              description: 'ARRIVED AT DROP POINT [$destination]',
              location: destination,
            ),
            ShipmentTrackingEvent(
              date: fmt(t1),
              description: 'DEPARTED FROM TRANSIT HUB [JAKARTA GATEWAY]',
              location: 'JAKARTA SELATAN',
            ),
            ShipmentTrackingEvent(
              date: fmt(t0),
              description:
                  'SHIPMENT PICKED UP BY ${courier.label.toUpperCase()} COURIER',
              location: 'JAKARTA SELATAN',
            ),
          ]
        : [
            ShipmentTrackingEvent(
              date: fmt(t3),
              description:
                  'ARRIVED AT TRANSIT HUB [$destination SORTING CENTER]',
              location: destination,
            ),
            ShipmentTrackingEvent(
              date: fmt(t2),
              description: 'PROCESSED AT SORTING CENTER [JAKARTA GATEWAY]',
              location: 'JAKARTA PUSAT',
            ),
            ShipmentTrackingEvent(
              date: fmt(t1),
              description: 'RECEIVED AT ORIGIN HUB [JAKARTA SELATAN]',
              location: 'JAKARTA SELATAN',
            ),
            ShipmentTrackingEvent(
              date: fmt(t0),
              description:
                  'SHIPMENT PICKED UP BY ${courier.label.toUpperCase()} COURIER',
              location: 'JAKARTA SELATAN',
            ),
          ];

    return ShipmentTrackingResult(
      isSandbox: true,
      cached: false,
      courierName: courier.label,
      awb: awb,
      status: isDelivered ? 'DELIVERED' : 'ON PROCESS',
      service: 'REG',
      origin: 'JAKARTA SELATAN',
      destination: destination,
      events: events,
    );
  }

  Future<ShipmentTrackingResult> _fetchLiveBinderbyte({
    required ShippingCourier courier,
    required String awb,
    required String recipientPhone,
  }) async {
    final queryParams = <String, String>{
      'api_key': _binderbyteApiKey.trim(),
      'courier': courier.code,
      'awb': awb,
    };

    final digits = recipientPhone.replaceAll(RegExp(r'\D'), '');
    if ((courier == ShippingCourier.jne ||
            courier == ShippingCourier.sicepat) &&
        digits.length >= 5) {
      queryParams['number'] = digits.substring(digits.length - 5);
    }

    final uri = Uri.https('api.binderbyte.com', '/v1/track', queryParams);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw StateError('Format respons Binderbyte tidak valid.');
      }

      if (decoded['status'] != 200 || decoded['data'] is! Map<String, dynamic>) {
        final msg = (decoded['message'] as String?)?.trim();
        throw StateError(
          (msg != null && msg.isNotEmpty)
              ? msg
              : 'Data resi tidak ditemukan di Binderbyte.',
        );
      }

      final data = decoded['data'] as Map<String, dynamic>;
      final summary =
          (data['summary'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final detail =
          (data['detail'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      final historyRaw = (data['history'] as List<dynamic>?) ?? const [];

      final events = historyRaw.whereType<Map<String, dynamic>>().map((item) {
        return ShipmentTrackingEvent(
          date: (item['date'] ?? '').toString(),
          description: (item['desc'] ?? '-').toString(),
          location: (item['location'] ?? '').toString(),
        );
      }).toList();

      return ShipmentTrackingResult(
        isSandbox: false,
        cached: false,
        courierName: (summary['courier'] ?? courier.label).toString(),
        awb: (summary['awb'] ?? awb).toString(),
        status: (summary['status'] ?? 'ON PROCESS').toString(),
        service: (summary['service'] ?? '-').toString(),
        origin: (detail['origin'] ?? '-').toString(),
        destination: (detail['destination'] ?? '-').toString(),
        events: events,
      );
    } finally {
      client.close(force: true);
    }
  }
}
