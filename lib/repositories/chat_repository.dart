import '../models/chat.dart';
import 'mock_store.dart';

/// Kontrak repository chat admin dengan pelanggan.
abstract interface class ChatRepository {
  Future<List<ChatThread>> getThreads({
    String? searchQuery,
    bool unreadOnly = false,
  });

  Future<ChatThread?> getThreadById(String threadId);

  Future<ChatThread> getOrCreateThreadForCustomer({
    required String customerId,
    String? relatedOrderId,
  });

  Future<ChatMessage> sendMessage({
    required String threadId,
    required String text,
    String? imagePath,
    ChatAttachmentCard? attachment,
  });

  Future<void> markThreadAsRead(String threadId);

  Future<int> getTotalUnreadCount();
}

class MockChatRepository implements ChatRepository {
  MockChatRepository(this._store);

  final MockStore _store;

  @override
  Future<List<ChatThread>> getThreads({
    String? searchQuery,
    bool unreadOnly = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final query = (searchQuery ?? '').trim().toLowerCase();

    final list = _store.chatThreads.where((thread) {
      if (unreadOnly && thread.unreadCount <= 0) return false;
      if (query.isNotEmpty) {
        final matchName = thread.customerName.toLowerCase().contains(query);
        final matchMsg = thread.lastMessage.toLowerCase().contains(query);
        return matchName || matchMsg;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

    return list;
  }

  @override
  Future<ChatThread?> getThreadById(String threadId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final thread in _store.chatThreads) {
      if (thread.id == threadId) {
        return thread;
      }
    }
    return null;
  }

  @override
  Future<ChatThread> getOrCreateThreadForCustomer({
    required String customerId,
    String? relatedOrderId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final thread in _store.chatThreads) {
      if (thread.customerId == customerId) {
        return thread;
      }
    }

    final customer = _store.customers.where((c) => c.id == customerId).firstOrNull;
    final now = DateTime.now();
    final newThread = ChatThread(
      id: 'chat-${now.millisecondsSinceEpoch}',
      customerId: customerId,
      customerName: customer?.name ?? 'Pelanggan',
      customerAvatarUrl: customer?.avatarUrl,
      unreadCount: 0,
      lastMessage: 'Belum ada pesan',
      lastMessageAt: now,
      messages: const [],
    );
    _store.chatThreads.insert(0, newThread);
    return newThread;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String threadId,
    required String text,
    String? imagePath,
    ChatAttachmentCard? attachment,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final index = _store.chatThreads.indexWhere((t) => t.id == threadId);
    if (index == -1) {
      throw StateError('Utas chat tidak ditemukan.');
    }

    final thread = _store.chatThreads[index];
    final now = DateTime.now();
    final trimmed = text.trim();
    final preview = trimmed.isNotEmpty
        ? trimmed
        : (imagePath != null
            ? 'Mengirim foto'
            : (attachment != null ? attachment.title : 'Pesan baru'));

    final message = ChatMessage(
      id: 'msg-${now.millisecondsSinceEpoch}',
      threadId: threadId,
      sender: ChatMessageSender.admin,
      text: trimmed,
      imagePath: imagePath,
      attachment: attachment,
      createdAt: now,
      status: ChatMessageStatus.sent,
    );

    _store.chatThreads[index] = thread.copyWith(
      unreadCount: 0,
      lastMessage: preview,
      lastMessageAt: now,
      messages: [...thread.messages, message],
    );

    return message;
  }

  @override
  Future<void> markThreadAsRead(String threadId) async {
    final index = _store.chatThreads.indexWhere((t) => t.id == threadId);
    if (index == -1) return;
    final current = _store.chatThreads[index];
    if (current.unreadCount == 0) return;
    _store.chatThreads[index] = current.copyWith(unreadCount: 0);
  }

  @override
  Future<int> getTotalUnreadCount() async {
    return _store.chatThreads.fold<int>(0, (sum, t) => sum + t.unreadCount);
  }
}
