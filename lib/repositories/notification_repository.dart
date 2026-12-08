import '../models/admin_notification.dart';
import 'mock_store.dart';

/// Kontrak repository notifikasi admin.
abstract interface class NotificationRepository {
  Future<List<AdminNotification>> getNotifications();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
  Future<int> getUnreadCount();
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this._store);

  final MockStore _store;

  @override
  Future<List<AdminNotification>> getNotifications() async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final list = List<AdminNotification>.from(_store.notifications)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final index =
        _store.notifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;
    if (_store.notifications[index].isRead) return;
    _store.notifications[index] = _store.notifications[index].copyWith(
      isRead: true,
    );
  }

  @override
  Future<void> markAllAsRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _store.notifications = _store.notifications
        .map((n) => n.isRead ? n : n.copyWith(isRead: true))
        .toList();
  }

  @override
  Future<int> getUnreadCount() async {
    return _store.notifications.where((n) => !n.isRead).length;
  }
}
