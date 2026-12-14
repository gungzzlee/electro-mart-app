/// Daftar ekspedisi yang selaras dengan kode kurir resmi Binderbyte.
enum ShippingCourier {
  jne('jne', 'JNE Express'),
  jnt('jnt', 'J&T Express'),
  sicepat('sicepat', 'SiCepat'),
  anteraja('anteraja', 'AnterAja'),
  pos('pos', 'POS Indonesia'),
  tiki('tiki', 'TIKI'),
  ninja('ninja', 'Ninja Xpress'),
  ide('ide', 'ID Express');

  const ShippingCourier(this.code, this.label);
  final String code;
  final String label;

  static ShippingCourier fromCode(String? code) {
    final normalized = (code ?? '').trim().toLowerCase();
    for (final courier in ShippingCourier.values) {
      if (courier.code == normalized) {
        return courier;
      }
    }
    return ShippingCourier.jne;
  }

  static String labelForCode(String? code, {String? fallback}) {
    final normalized = (code ?? '').trim().toLowerCase();
    for (final courier in ShippingCourier.values) {
      if (courier.code == normalized) {
        return courier.label;
      }
    }
    return fallback ?? 'Ekspedisi';
  }
}

/// Satu titik riwayat pelacakan paket dari Binderbyte atau Sandbox.
class ShipmentTrackingEvent {
  const ShipmentTrackingEvent({
    required this.date,
    required this.description,
    required this.location,
  });

  final String date;
  final String description;
  final String location;
}

/// Ringkasan hasil pelacakan pengiriman (Sandbox / Live Binderbyte).
class ShipmentTrackingResult {
  const ShipmentTrackingResult({
    required this.isSandbox,
    required this.cached,
    required this.courierName,
    required this.awb,
    required this.status,
    required this.service,
    required this.origin,
    required this.destination,
    required this.events,
  });

  final bool isSandbox;
  final bool cached;
  final String courierName;
  final String awb;
  final String status;
  final String service;
  final String origin;
  final String destination;
  final List<ShipmentTrackingEvent> events;

  bool get isDelivered => status.toUpperCase().contains('DELIVERED');
}

/// Status pesanan yang sama persis dengan `OrderStatus` di versi web.
enum OrderStatus {
  menungguPembayaran('Menunggu pembayaran'),
  dibayar('Dibayar'),
  diproses('Diproses'),
  dikirim('Dikirim'),
  selesai('Selesai'),
  dibatalkan('Dibatalkan');

  const OrderStatus(this.label);
  final String label;

  /// Mengembalikan status berikutnya untuk alur admin:
  /// Dibayar > Diproses > Dikirim (wajib resi) > Selesai.
  OrderStatus? get nextAdminStatus {
    switch (this) {
      case OrderStatus.dibayar:
        return OrderStatus.diproses;
      case OrderStatus.diproses:
        return OrderStatus.dikirim;
      case OrderStatus.dikirim:
        return OrderStatus.selesai;
      case OrderStatus.menungguPembayaran:
      case OrderStatus.selesai:
      case OrderStatus.dibatalkan:
        return null;
    }
  }

  String? get nextAdminActionLabel {
    switch (this) {
      case OrderStatus.dibayar:
        return 'Proses Pesanan';
      case OrderStatus.diproses:
        return 'Kirim Pesanan';
      case OrderStatus.dikirim:
        return 'Tandai Selesai';
      case OrderStatus.menungguPembayaran:
      case OrderStatus.selesai:
      case OrderStatus.dibatalkan:
        return null;
    }
  }

  bool get requiresTrackingForNext => this == OrderStatus.diproses;
}

/// Snapshot item pesanan (`OrderItemSnapshot` pada versi web).
class OrderItemSnapshot {
  const OrderItemSnapshot({
    required this.productId,
    required this.slug,
    required this.name,
    required this.price,
    required this.image,
    required this.quantity,
  });

  final String productId;
  final String slug;
  final String name;
  final int price;
  final String image;
  final int quantity;

  int get lineTotal => price * quantity;
}

/// Snapshot alamat pesanan (`OrderAddressSnapshot` pada versi web).
class OrderAddressSnapshot {
  const OrderAddressSnapshot({
    required this.recipientName,
    required this.phone,
    required this.fullAddress,
    required this.city,
    required this.province,
    required this.postalCode,
  });

  final String recipientName;
  final String phone;
  final String fullAddress;
  final String city;
  final String province;
  final String postalCode;
}

/// Entri riwayat perubahan status pesanan (`OrderTimelineEntry` pada versi web).
class OrderTimelineEntry {
  const OrderTimelineEntry({
    required this.status,
    required this.timestamp,
    this.note,
  });

  final OrderStatus status;
  final DateTime timestamp;
  final String? note;
}

/// Model pesanan (`Order` pada versi web).
class Order {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.userId,
    required this.createdAt,
    required this.paymentDeadline,
    required this.status,
    required this.items,
    required this.address,
    required this.note,
    required this.subtotal,
    required this.shippingFee,
    this.voucherCode,
    this.voucherDiscount = 0,
    required this.total,
    this.courierCode,
    this.courierName,
    this.courierService,
    this.trackingNumber,
    this.paymentMethod,
    this.paymentStatus = 'pending',
    required this.timeline,
  });

  final String id;
  final String orderNumber;
  final String userId;
  final DateTime createdAt;
  final DateTime paymentDeadline;
  final OrderStatus status;
  final List<OrderItemSnapshot> items;
  final OrderAddressSnapshot address;
  final String note;
  final int subtotal;
  final int shippingFee;
  final String? voucherCode;
  final int voucherDiscount;
  final int total;
  final String? courierCode;
  final String? courierName;
  final String? courierService;
  final String? trackingNumber;
  final String? paymentMethod;
  final String paymentStatus;
  final List<OrderTimelineEntry> timeline;

  bool get canAdminCancel =>
      status == OrderStatus.menungguPembayaran ||
      status == OrderStatus.dibayar ||
      status == OrderStatus.diproses;

  bool get canAdminConfirmPayment => status == OrderStatus.menungguPembayaran;

  int get totalItemsCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  Order copyWith({
    String? id,
    String? orderNumber,
    String? userId,
    DateTime? createdAt,
    DateTime? paymentDeadline,
    OrderStatus? status,
    List<OrderItemSnapshot>? items,
    OrderAddressSnapshot? address,
    String? note,
    int? subtotal,
    int? shippingFee,
    String? voucherCode,
    int? voucherDiscount,
    int? total,
    String? courierCode,
    String? courierName,
    String? courierService,
    String? trackingNumber,
    String? paymentMethod,
    String? paymentStatus,
    List<OrderTimelineEntry>? timeline,
  }) {
    return Order(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      paymentDeadline: paymentDeadline ?? this.paymentDeadline,
      status: status ?? this.status,
      items: items ?? this.items,
      address: address ?? this.address,
      note: note ?? this.note,
      subtotal: subtotal ?? this.subtotal,
      shippingFee: shippingFee ?? this.shippingFee,
      voucherCode: voucherCode ?? this.voucherCode,
      voucherDiscount: voucherDiscount ?? this.voucherDiscount,
      total: total ?? this.total,
      courierCode: courierCode ?? this.courierCode,
      courierName: courierName ?? this.courierName,
      courierService: courierService ?? this.courierService,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      timeline: timeline ?? this.timeline,
    );
  }
}
