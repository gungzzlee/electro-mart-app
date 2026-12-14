import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/chat.dart';
import '../../repositories/repository_providers.dart';
import '../auth/auth_providers.dart';

final chatSearchQueryProvider = StateProvider<String>((ref) => '');
final chatUnreadOnlyProvider = StateProvider<bool>((ref) => false);

/// Menyimpan ID thread yang pelanggannya sedang mengetik secara realtime.
final typingThreadIdsProvider = StateProvider<Set<String>>((ref) => const {});

/// Mengelola channel broadcast `chat-typing:<threadId>` secara terpusat agar
/// Daftar Chat dan Ruang Chat berbagi 1 channel per thread tanpa saling menimpa.
class ChatTypingCoordinator {
  ChatTypingCoordinator(this._ref, this._client);

  final Ref _ref;
  final SupabaseClient? _client;
  final Map<String, RealtimeChannel> _channels = {};
  final Set<String> _subscribed = {};
  final Map<String, Timer> _expireTimers = {};
  bool _disposed = false;

  bool get _isActive => _client != null && !_disposed;

  void syncThreads(Iterable<String> threadIds) {
    if (!_isActive) return;
    for (final id in threadIds.take(20)) {
      ensureListening(id);
    }
  }

  void ensureListening(String threadId) {
    if (!_isActive || threadId.isEmpty) return;
    if (_channels.containsKey(threadId)) return;

    final channel = _client!
        .channel(
          'chat-typing:$threadId',
          opts: const RealtimeChannelConfig(self: false),
        )
        .onBroadcast(
          event: 'typing',
          callback: (payload) {
            if (_disposed) return;
            final rawNested = payload['payload'];
            final Map<dynamic, dynamic> data =
                rawNested is Map ? rawNested : payload;
            if (data['role']?.toString() == 'buyer') {
              setCustomerTyping(threadId, data['isTyping'] == true);
            }
          },
        )
        .subscribe((status, [error]) {
          if (_disposed) return;
          if (status == RealtimeSubscribeStatus.subscribed) {
            _subscribed.add(threadId);
          } else {
            _subscribed.remove(threadId);
          }
          if (error != null) {
            debugPrint('[ChatTypingCoordinator] ($threadId) $status: $error');
          }
        });

    _channels[threadId] = channel;
  }

  void setCustomerTyping(String threadId, bool typing) {
    if (_disposed || threadId.isEmpty) return;
    _expireTimers.remove(threadId)?.cancel();

    final current = _ref.read(typingThreadIdsProvider);
    if (typing) {
      _expireTimers[threadId] = Timer(
        const Duration(milliseconds: 4500),
        () => setCustomerTyping(threadId, false),
      );
      if (!current.contains(threadId)) {
        _ref.read(typingThreadIdsProvider.notifier).state = {
          ...current,
          threadId,
        };
      }
    } else {
      if (current.contains(threadId)) {
        _ref.read(typingThreadIdsProvider.notifier).state = {
          for (final id in current)
            if (id != threadId) id,
        };
      }
    }
  }

  void sendAdminTyping(String threadId, bool typing) {
    if (!_isActive) return;
    final ch = _channels[threadId];
    if (ch == null || !_subscribed.contains(threadId)) return;
    try {
      ch.sendBroadcastMessage(
        event: 'typing',
        payload: {
          'role': 'seller',
          'isTyping': typing,
        },
      );
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    for (final timer in _expireTimers.values) {
      timer.cancel();
    }
    _expireTimers.clear();
    _subscribed.clear();
    if (_client != null) {
      for (final ch in _channels.values) {
        try {
          _client.removeChannel(ch);
        } catch (_) {}
      }
    }
    _channels.clear();
  }
}

final chatTypingCoordinatorProvider = Provider<ChatTypingCoordinator>((ref) {
  final useSupabase = ref.watch(useSupabaseBackendProvider);
  final isAuthenticated =
      ref.watch(authProvider.select((s) => s.isAuthenticated));
  final client =
      (useSupabase && isAuthenticated) ? ref.watch(supabaseClientProvider) : null;

  final coordinator = ChatTypingCoordinator(ref, client);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

/// Mengaktifkan sinkronisasi realtime chat_threads & chat_messages saat admin login.
final chatRealtimeSyncProvider = Provider<void>((ref) {
  if (!ref.watch(useSupabaseBackendProvider)) return;
  final isAuthenticated = ref.watch(authProvider.select((s) => s.isAuthenticated));
  if (!isAuthenticated) return;

  final client = ref.watch(supabaseClientProvider);
  final typingCoordinator = ref.watch(chatTypingCoordinatorProvider);
  final pendingThreadIds = <String>{};
  var refreshAllThreads = false;
  Timer? debounceTimer;
  var disposed = false;

  void scheduleInvalidation({String? threadId}) {
    if (disposed) return;
    refreshAllThreads = true;
    if (threadId != null && threadId.isNotEmpty) {
      pendingThreadIds.add(threadId);
    }
    debounceTimer?.cancel();
    debounceTimer = Timer(const Duration(milliseconds: 100), () {
      if (disposed) return;
      if (refreshAllThreads) {
        refreshAllThreads = false;
        ref.invalidate(chatThreadsProvider);
        ref.invalidate(totalUnreadChatCountProvider);
      }
      if (pendingThreadIds.isNotEmpty) {
        final ids = pendingThreadIds.toList();
        pendingThreadIds.clear();
        for (final id in ids) {
          ref.invalidate(chatThreadDetailProvider(id));
        }
      }
    });
  }

  final channel = client
      .channel('admin-chat-sync')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'chat_threads',
        callback: (payload) {
          final threadId =
              (payload.newRecord['id'] ?? payload.oldRecord['id'])?.toString();
          if (threadId != null && threadId.isNotEmpty) {
            typingCoordinator.ensureListening(threadId);
          }
          scheduleInvalidation(threadId: threadId);
        },
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'chat_messages',
        callback: (payload) {
          final threadId =
              (payload.newRecord['thread_id'] ?? payload.oldRecord['thread_id'])
                  ?.toString();
          if (threadId != null &&
              threadId.isNotEmpty &&
              payload.eventType == PostgresChangeEvent.insert &&
              payload.newRecord['sender_role']?.toString() == 'buyer') {
            typingCoordinator.setCustomerTyping(threadId, false);
          }
          scheduleInvalidation(threadId: threadId);
        },
      )
      .subscribe((status, [error]) {
        if (error != null) {
          debugPrint('[chatRealtimeSyncProvider] subscribe error ($status): $error');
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

final AutoDisposeFutureProvider<List<ChatThread>> chatThreadsProvider =
    FutureProvider.autoDispose<List<ChatThread>>((ref) async {
  final query = ref.watch(chatSearchQueryProvider);
  final unreadOnly = ref.watch(chatUnreadOnlyProvider);
  return ref
      .watch(chatRepositoryProvider)
      .getThreads(searchQuery: query, unreadOnly: unreadOnly);
});

final AutoDisposeFutureProvider<int> totalUnreadChatCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(chatRepositoryProvider).getTotalUnreadCount();
});

final AutoDisposeFutureProviderFamily<ChatThread?, String>
    chatThreadDetailProvider =
    FutureProvider.autoDispose.family<ChatThread?, String>((ref, threadId) async {
  return ref.watch(chatRepositoryProvider).getThreadById(threadId);
});

class ChatActionsController {
  ChatActionsController(this._ref);

  final Ref _ref;

  Future<ChatThread> openThreadForCustomer({
    required String customerId,
    String? relatedOrderId,
  }) async {
    final thread = await _ref
        .read(chatRepositoryProvider)
        .getOrCreateThreadForCustomer(
          customerId: customerId,
          relatedOrderId: relatedOrderId,
        );
    _ref.invalidate(chatThreadsProvider);
    _ref.invalidate(totalUnreadChatCountProvider);
    return thread;
  }

  Future<ChatMessage> sendMessage({
    required String threadId,
    required String text,
    String? imagePath,
    ChatAttachmentCard? attachment,
  }) async {
    final msg = await _ref.read(chatRepositoryProvider).sendMessage(
          threadId: threadId,
          text: text,
          imagePath: imagePath,
          attachment: attachment,
        );
    _ref.invalidate(chatThreadDetailProvider(threadId));
    _ref.invalidate(chatThreadsProvider);
    _ref.invalidate(totalUnreadChatCountProvider);
    return msg;
  }

  Future<void> markAsRead(String threadId) async {
    await _ref.read(chatRepositoryProvider).markThreadAsRead(threadId);
    _ref.invalidate(chatThreadDetailProvider(threadId));
    _ref.invalidate(chatThreadsProvider);
    _ref.invalidate(totalUnreadChatCountProvider);
  }
}

final chatActionsProvider = Provider<ChatActionsController>((ref) {
  return ChatActionsController(ref);
});
