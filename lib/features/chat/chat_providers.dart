import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/chat.dart';
import '../../repositories/repository_providers.dart';

final chatSearchQueryProvider = StateProvider<String>((ref) => '');
final chatUnreadOnlyProvider = StateProvider<bool>((ref) => false);

final chatThreadsProvider =
    FutureProvider.autoDispose<List<ChatThread>>((ref) async {
  final query = ref.watch(chatSearchQueryProvider);
  final unreadOnly = ref.watch(chatUnreadOnlyProvider);
  return ref
      .watch(chatRepositoryProvider)
      .getThreads(searchQuery: query, unreadOnly: unreadOnly);
});

final totalUnreadChatCountProvider =
    FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(chatRepositoryProvider).getTotalUnreadCount();
});

final chatThreadDetailProvider =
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
