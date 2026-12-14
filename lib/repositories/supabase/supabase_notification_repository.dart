import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/admin_notification.dart';
import '../notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  static const String _selectColumns =
      'id, type, title, message, order_id, thread_id, target_route, read_at, created_at';

  @override
  Future<List<AdminNotification>> getNotifications() async {
    final rows = await _client
        .from('notifications')
        .select(_selectColumns)
        .eq('audience', 'admin')
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((raw) => _mapNotification(raw as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', notificationId)
        .isFilter('read_at', null);
  }

  @override
  Future<void> markAllAsRead() async {
    await _client
        .from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('audience', 'admin')
        .isFilter('read_at', null);
  }

  @override
  Future<int> getUnreadCount() async {
    final rows = await _client
        .from('notifications')
        .select('id')
        .eq('audience', 'admin')
        .isFilter('read_at', null);
    return (rows as List<dynamic>).length;
  }

  @override
  Future<int> broadcastPromo({
    required String title,
    required String message,
    String targetRoute = '/',
  }) async {
    final count = await _client.rpc(
      'broadcast_promo_notification',
      params: {
        'p_title': title.trim(),
        'p_message': message.trim(),
        'p_target_route': targetRoute.trim().isEmpty ? '/' : targetRoute.trim(),
      },
    );
    return (count as num?)?.toInt() ?? 0;
  }

  NotificationType _parseType(String raw) {
    final upper = raw.trim().toUpperCase();
    for (final t in NotificationType.values) {
      if (t.code == upper) return t;
    }
    return NotificationType.orderNew;
  }

  String _resolveTargetRoute(Map<String, dynamic> row) {
    final typeUpper = (row['type'] ?? '').toString().trim().toUpperCase();
    final rawRoute = (row['target_route'] ?? '').toString().trim();

    if (typeUpper == 'RETURN_NEW' ||
        typeUpper == 'RETURN_STATUS' ||
        rawRoute.startsWith('/retur')) {
      return '/retur';
    }
    final threadId = row['thread_id']?.toString();
    if (threadId != null && threadId.isNotEmpty) {
      return '/chat/$threadId';
    }
    final orderId = row['order_id']?.toString();
    if (orderId != null && orderId.isNotEmpty) {
      return '/pesanan/$orderId';
    }
    if (rawRoute == '/') {
      return '/dashboard';
    }
    if (rawRoute.startsWith('/') && !rawRoute.contains('ord-demo-')) {
      return rawRoute;
    }
    return '/pesanan';
  }

  AdminNotification _mapNotification(Map<String, dynamic> row) {
    final readAt = row['read_at']?.toString();
    return AdminNotification(
      id: row['id'].toString(),
      type: _parseType((row['type'] ?? '').toString()),
      title: (row['title'] ?? '').toString(),
      body: (row['message'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ??
              DateTime.now(),
      targetRoute: _resolveTargetRoute(row),
      isRead: readAt != null && readAt.isNotEmpty,
    );
  }
}
