import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/admin_notification.dart';
import '../../repositories/repository_providers.dart';

final notificationsListProvider =
    FutureProvider.autoDispose<List<AdminNotification>>((ref) async {
  return ref.watch(notificationRepositoryProvider).getNotifications();
});

final unreadNotificationsCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(notificationRepositoryProvider).getUnreadCount();
});

class NotificationActionsController {
  NotificationActionsController(this._ref);

  final Ref _ref;

  Future<void> markAsRead(String notificationId) async {
    await _ref.read(notificationRepositoryProvider).markAsRead(notificationId);
    _ref.invalidate(notificationsListProvider);
    _ref.invalidate(unreadNotificationsCountProvider);
  }

  Future<void> markAllAsRead() async {
    await _ref.read(notificationRepositoryProvider).markAllAsRead();
    _ref.invalidate(notificationsListProvider);
    _ref.invalidate(unreadNotificationsCountProvider);
  }
}

final notificationActionsProvider =
    Provider<NotificationActionsController>((ref) {
  return NotificationActionsController(ref);
});
