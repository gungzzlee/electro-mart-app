import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_config.dart';
import '../../core/tracking_generator.dart';
import '../../models/order.dart';
import '../order_repository.dart';

class _CachedTrackingEntry {
  const _CachedTrackingEntry({
    required this.result,
    required this.expiresAt,
  });

  final ShipmentTrackingResult result;
  final DateTime expiresAt;
}

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(
    this._client, {
    String binderbyteApiKey = SupabaseConfig.binderbyteApiKey,
  }) : _binderbyteApiKey = binderbyteApiKey;

  final SupabaseClient _client;
  final String _binderbyteApiKey;
  final Map<String, _CachedTrackingEntry> _trackingCache = {};

  static const String _selectOrder =
      'id, order_number, user_id, status, payment_method, payment_status, address_snapshot, note, subtotal, shipping_fee, voucher_code, voucher_discount, total, courier_code, courier_name, courier_service, tracking_number, payment_deadline, created_at, order_items(product_id, legacy_product_id, slug, name, price, image, quantity), order_timeline(status, note, created_at)';

  bool _isSandboxAwb(String awb) {
    final normalized = awb.trim().toUpperCase();
    return normalized.startsWith('GMEXP-') ||
        normalized.startsWith('DUMMY-') ||
        normalized.startsWith('ERR-') ||
        TrackingGenerator.isGeneratedSandboxAwb(normalized);
  }

  OrderStatus _parseStatus(String raw) {
    for (final status in OrderStatus.values) {
      if (status.label.toLowerCase() == raw.trim().toLowerCase()) {
        return status;
      }
    }
    return OrderStatus.menungguPembayaran;
  }

  Order _mapOrder(Map<String, dynamic> row) {
    final addrMap = (row['address_snapshot'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};

    final itemsRaw = (row['order_items'] as List<dynamic>?) ?? const [];
    final items = itemsRaw.whereType<Map<String, dynamic>>().map((item) {
      return OrderItemSnapshot(
        productId: (item['product_id'] ??
                item['legacy_product_id'] ??
                item['slug'] ??
                '')
            .toString(),
        slug: (item['slug'] ?? '').toString(),
        name: (item['name'] ?? '').toString(),
        price: (item['price'] as num?)?.toInt() ?? 0,
        image: (item['image'] ?? '').toString(),
        quantity: (item['quantity'] as num?)?.toInt() ?? 1,
      );
    }).toList();

    final timelineRaw = (row['order_timeline'] as List<dynamic>?) ?? const [];
    final timeline = timelineRaw
        .whereType<Map<String, dynamic>>()
        .map((entry) => OrderTimelineEntry(
              status: _parseStatus((entry['status'] ?? '').toString()),
              timestamp: DateTime.tryParse(
                    (entry['created_at'] ?? '').toString(),
                  ) ??
                  DateTime.now(),
              note: entry['note']?.toString(),
            ))
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final createdAt =
        DateTime.tryParse((row['created_at'] ?? '').toString()) ??
            DateTime.now();
    final paymentDeadline =
        DateTime.tryParse((row['payment_deadline'] ?? '').toString()) ??
            createdAt.add(const Duration(hours: 24));

    return Order(
      id: row['id'].toString(),
      orderNumber: (row['order_number'] ?? '').toString(),
      userId: row['user_id'].toString(),
      createdAt: createdAt,
      paymentDeadline: paymentDeadline,
      status: _parseStatus((row['status'] ?? '').toString()),
      items: items,
      address: OrderAddressSnapshot(
        recipientName: (addrMap['recipientName'] ?? '-').toString(),
        phone: (addrMap['phone'] ?? '').toString(),
        fullAddress: (addrMap['fullAddress'] ?? '').toString(),
        city: (addrMap['city'] ?? '').toString(),
        province: (addrMap['province'] ?? '').toString(),
        postalCode: (addrMap['postalCode'] ?? '').toString(),
      ),
      note: (row['note'] ?? '').toString(),
      subtotal: (row['subtotal'] as num?)?.toInt() ?? 0,
      shippingFee: (row['shipping_fee'] as num?)?.toInt() ?? 0,
      voucherCode: row['voucher_code']?.toString(),
      voucherDiscount: (row['voucher_discount'] as num?)?.toInt() ?? 0,
      total: (row['total'] as num?)?.toInt() ?? 0,
      courierCode: row['courier_code']?.toString(),
      courierName: row['courier_name']?.toString(),
      courierService: row['courier_service']?.toString(),
      trackingNumber: row['tracking_number']?.toString(),
      paymentMethod: row['payment_method']?.toString(),
      paymentStatus: (row['payment_status'] ?? 'pending').toString(),
      timeline: timeline,
    );
  }

  Future<void> _expireOverdueOrdersSilently() async {
    try {
      await _client.rpc('expire_overdue_orders');
    } catch (_) {
      // Abaikan apabila RPC belum tersedia.
    }
  }

  @override
  Future<List<Order>> getOrders({
    OrderStatus? status,
    String? searchQuery,
  }) async {
    await _expireOverdueOrdersSilently();

    final rows = await _client
        .from('orders')
        .select(_selectOrder)
        .order('created_at', ascending: false);

    final query = (searchQuery ?? '').trim().toLowerCase();
    return (rows as List<dynamic>)
        .map((raw) => _mapOrder(raw as Map<String, dynamic>))
        .where((order) {
      if (status != null && order.status != status) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchNo = order.orderNumber.toLowerCase().contains(query);
        final matchName =
            order.address.recipientName.toLowerCase().contains(query);
        final matchCity = order.address.city.toLowerCase().contains(query);
        return matchNo || matchName || matchCity;
      }
      return true;
    }).toList();
  }

  @override
  Future<Order?> getOrderById(String orderId) async {
    await _expireOverdueOrdersSilently();

    final row = await _client
        .from('orders')
        .select(_selectOrder)
        .eq('id', orderId)
        .maybeSingle();
    if (row == null) return null;
    return _mapOrder(row);
  }

  @override
  Future<List<Order>> getOrdersByUserId(String userId) async {
    final rows = await _client
        .from('orders')
        .select(_selectOrder)
        .eq('user_id', userId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((raw) => _mapOrder(raw as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Order> advanceOrderStatus({
    required String orderId,
    String? trackingNumber,
    String? courierCode,
  }) async {
    final current = await getOrderById(orderId);
    if (current == null) {
      throw StateError('Pesanan tidak ditemukan.');
    }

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

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final note = switch (nextStatus) {
      OrderStatus.diproses => 'Pesanan mulai dikemas oleh admin.',
      OrderStatus.dikirim =>
        'Paket diserahkan ke ${resolvedCourier.label} (Resi: $trimmedTracking).',
      OrderStatus.selesai => 'Pesanan dikonfirmasi selesai oleh admin.',
      _ => null,
    };

    await _client.from('orders').update({
      'status': nextStatus.label,
      if (nextStatus == OrderStatus.dikirim) ...{
        'courier_code': resolvedCourier.code,
        'courier_name': resolvedCourier.label,
        'tracking_number': trimmedTracking,
      },
    }).eq('id', orderId);

    await _client.from('order_timeline').insert({
      'order_id': orderId,
      'status': nextStatus.label,
      'note': note,
      'created_at': nowIso,
    });

    // Kirim notifikasi pembeli agar halaman web /notifikasi langsung terupdate.
    final buyerNotif = switch (nextStatus) {
      OrderStatus.diproses => (
          type: 'ORDER_PROCESSED',
          title: 'Pesanan sedang diproses',
          message:
              'Pesanan ${current.orderNumber} mulai dikemas di gudang GUNG MART.',
        ),
      OrderStatus.dikirim => (
          type: 'ORDER_SHIPPED',
          title: 'Pesanan sedang dikirim',
          message:
              'Pesanan ${current.orderNumber} diserahkan ke ${resolvedCourier.label} dengan resi $trimmedTracking.',
        ),
      OrderStatus.selesai => (
          type: 'ORDER_COMPLETED',
          title: 'Pesanan selesai',
          message:
              'Pesanan ${current.orderNumber} telah selesai. Terima kasih telah berbelanja di GUNG MART.',
        ),
      _ => null,
    };

    if (buyerNotif != null) {
      await _client.from('notifications').insert({
        'user_id': current.userId,
        'audience': 'buyer',
        'type': buyerNotif.type,
        'title': buyerNotif.title,
        'message': buyerNotif.message,
        'order_id': current.id,
        'order_number': current.orderNumber,
        'target_route': '/pesanan/${current.id}',
      });
    }

    final refreshed = await getOrderById(orderId);
    if (refreshed == null) {
      throw StateError('Pesanan tidak ditemukan setelah pembaruan.');
    }
    return refreshed;
  }

  @override
  Future<Order> updateShippingTracking({
    required String orderId,
    required String courierCode,
    required String trackingNumber,
  }) async {
    final current = await getOrderById(orderId);
    if (current == null) {
      throw StateError('Pesanan tidak ditemukan.');
    }

    final trimmedTracking = trackingNumber.trim().toUpperCase();
    if (trimmedTracking.isEmpty) {
      throw ArgumentError('Nomor resi wajib diisi.');
    }

    final courier = ShippingCourier.fromCode(courierCode);

    await _client.from('orders').update({
      'courier_code': courier.code,
      'courier_name': courier.label,
      'tracking_number': trimmedTracking,
    }).eq('id', orderId);

    await _client.from('order_timeline').insert({
      'order_id': orderId,
      'status': OrderStatus.dikirim.label,
      'note':
          'Resi diperbarui untuk ${courier.label} (Resi: $trimmedTracking).',
    });

    final refreshed = await getOrderById(orderId);
    if (refreshed == null) {
      throw StateError('Pesanan tidak ditemukan setelah memperbarui resi.');
    }
    return refreshed;
  }

  @override
  Future<Order> cancelOrder({
    required String orderId,
    required String reason,
  }) async {
    await _client.rpc(
      'admin_cancel_order',
      params: {
        'p_order_id': orderId,
        'p_reason': reason.trim(),
      },
    );
    final refreshed = await getOrderById(orderId);
    if (refreshed == null) {
      throw StateError('Pesanan tidak ditemukan setelah dibatalkan.');
    }
    return refreshed;
  }

  @override
  Future<Order> confirmPayment({
    required String orderId,
    String paymentMethod = 'manual_admin',
    String note = 'Pembayaran dikonfirmasi manual oleh admin.',
  }) async {
    await _client.rpc(
      'admin_confirm_order_payment',
      params: {
        'p_order_id': orderId,
        'p_payment_method': paymentMethod,
        'p_note': note.trim(),
      },
    );
    final refreshed = await getOrderById(orderId);
    if (refreshed == null) {
      throw StateError('Pesanan tidak ditemukan setelah verifikasi pembayaran.');
    }
    return refreshed;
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
      final response =
          await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw StateError('Format respons Binderbyte tidak valid.');
      }

      if (decoded['status'] != 200 ||
          decoded['data'] is! Map<String, dynamic>) {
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
