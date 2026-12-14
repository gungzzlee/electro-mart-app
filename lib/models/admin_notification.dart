/// Jenis notifikasi admin sesuai alur toko.
enum NotificationType {
  orderNew('ORDER_NEW', 'Pesanan Baru'),
  orderPaid('ORDER_PAID', 'Pembayaran Diterima'),
  orderCancelled('ORDER_CANCELLED', 'Pesanan Dibatalkan'),
  chatNew('CHAT_NEW', 'Pesan Baru'),
  stockLow('STOCK_LOW', 'Stok Menipis'),
  customerNew('CUSTOMER_NEW', 'Pelanggan Baru'),
  returnNew('RETURN_NEW', 'Retur / Garansi'),
  promoBroadcast('PROMO_BROADCAST', 'Broadcast Promo');

  const NotificationType(this.code, this.label);
  final String code;
  final String label;
}

/// Entri notifikasi admin yang mengarahkan ke halaman terkait saat diketuk.
class AdminNotification {
  const AdminNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.targetRoute,
    this.isRead = false,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String targetRoute;
  final bool isRead;

  AdminNotification copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    DateTime? createdAt,
    String? targetRoute,
    bool? isRead,
  }) {
    return AdminNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      targetRoute: targetRoute ?? this.targetRoute,
      isRead: isRead ?? this.isRead,
    );
  }
}
