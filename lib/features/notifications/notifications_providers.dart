import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/admin_notification.dart';
import '../../repositories/repository_providers.dart';
import '../auth/auth_providers.dart';

/// Mengaktifkan sinkronisasi realtime tabel `notifications` saat admin login.
final notificationsRealtimeSyncProvider = Provider<void>((ref) {
  if (!ref.watch(useSupabaseBackendProvider)) return;
  final isAuthenticated =
      ref.watch(authProvider.select((s) => s.isAuthenticated));
  if (!isAuthenticated) return;

  final client = ref.watch(supabaseClientProvider);
  Timer? debounceTimer;
  var disposed = false;

  final channel = client
      .channel('admin-notifications-sync')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'notifications',
        callback: (_) {
          if (disposed) return;
          debounceTimer?.cancel();
          debounceTimer = Timer(const Duration(milliseconds: 140), () {
            if (disposed) return;
            ref.invalidate(notificationsListProvider);
            ref.invalidate(unreadNotificationsCountProvider);
          });
        },
      )
      .subscribe((status, [error]) {
        if (error != null) {
          debugPrint('[notificationsRealtimeSyncProvider] $status: $error');
        }
      });

  ref.onDispose(() {
    disposed = true;
    debounceTimer?.cancel();
    try {
      client.removeChannel(channel);
    } catch (_) {}
  });
});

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

  Future<int> broadcastPromo({
    required String title,
    required String message,
    String targetRoute = '/',
  }) {
    return _ref.read(notificationRepositoryProvider).broadcastPromo(
          title: title,
          message: message,
          targetRoute: targetRoute,
        );
  }
}

final notificationActionsProvider =
    Provider<NotificationActionsController>((ref) {
  return NotificationActionsController(ref);
});
