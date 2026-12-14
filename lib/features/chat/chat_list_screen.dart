import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/widgets/async_state_view.dart';
import '../../models/chat.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'chat_providers.dart';

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(chatSearchQueryProvider);
    Future.microtask(() {
      if (!mounted) return;
      final list = ref.read(chatThreadsProvider).valueOrNull;
      if (list != null) {
        ref
            .read(chatTypingCoordinatorProvider)
            .syncThreads(list.map((t) => t.id));
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(totalUnreadChatCountProvider);
    ref.invalidate(chatThreadsProvider);
    await ref.read(chatThreadsProvider.future);
  }

  String _formatChatTime(DateTime timestamp) {
    final local = timestamp.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays == 0) {
      return DateFormat('HH:mm').format(local);
    }
    if (diffDays == 1) {
      return 'Kemarin';
    }
    return DateFormat('d MMM', 'id_ID').format(local);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(chatRealtimeSyncProvider);
    ref.listen<AsyncValue<List<ChatThread>>>(
      chatThreadsProvider,
      (_, next) {
        final list = next.valueOrNull;
        if (list != null) {
          ref
              .read(chatTypingCoordinatorProvider)
              .syncThreads(list.map((t) => t.id));
        }
      },
    );
    final typingThreadIds = ref.watch(typingThreadIdsProvider);
    final searchQuery = ref.watch(chatSearchQueryProvider);
    final unreadOnly = ref.watch(chatUnreadOnlyProvider);
    final threadsAsync = ref.watch(chatThreadsProvider);
    final unreadTotal =
        ref.watch(totalUnreadChatCountProvider).valueOrNull ?? 0;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Chat Pelanggan',
                subtitle: unreadTotal > 0
                    ? '$unreadTotal pesan belum dibaca'
                    : 'Semua pesan terbaca',
                showBack: true,
                backButtonKey: const Key('chat_list_back_button'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: GungSearchField(
                  fieldKey: const Key('chat_search_field'),
                  controller: _searchController,
                  hintText: 'Cari nama pelanggan atau pesan...',
                  queryText: searchQuery,
                  onChanged: (value) {
                    ref.read(chatSearchQueryProvider.notifier).state = value;
                  },
                  onClear: () {
                    ref.read(chatSearchQueryProvider.notifier).state = '';
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterCapsuleChip(
                        key: const Key('chat_filter_all'),
                        label: 'Semua',
                        selected: !unreadOnly,
                        onTap: () {
                          ref.read(chatUnreadOnlyProvider.notifier).state =
                              false;
                        },
                      ),
                      FilterCapsuleChip(
                        key: const Key('chat_filter_unread'),
                        label: unreadTotal > 0
                            ? 'Belum dibaca ($unreadTotal)'
                            : 'Belum dibaca',
                        selected: unreadOnly,
                        onTap: () {
                          ref.read(chatUnreadOnlyProvider.notifier).state =
                              true;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: _refresh,
                  child: threadsAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(message: 'Memuat percakapan...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: _refresh,
                        ),
                      ],
                    ),
                    data: (threads) {
                      if (threads.isEmpty) {
                        final hasFilter =
                            unreadOnly || searchQuery.trim().isNotEmpty;
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 40),
                            EmptyStateView(
                              icon: PhosphorIconsRegular.chatCircleDots,
                              title: 'Belum ada percakapan',
                              description: hasFilter
                                  ? 'Tidak ada chat yang cocok dengan pencarian atau filter ini.'
                                  : 'Pesan dari pelanggan akan tampil di sini.',
                              actionLabel: hasFilter ? 'Reset Filter' : null,
                              onAction: hasFilter
                                  ? () {
                                      _searchController.clear();
                                      ref
                                          .read(
                                            chatSearchQueryProvider.notifier,
                                          )
                                          .state = '';
                                      ref
                                          .read(
                                            chatUnreadOnlyProvider.notifier,
                                          )
                                          .state = false;
                                    }
                                  : null,
                            ),
                          ],
                        );
                      }

                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        itemCount: threads.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final thread = threads[index];
                          return _ChatThreadCard(
                            thread: thread,
                            timeLabel: _formatChatTime(thread.lastMessageAt),
                            isTyping: typingThreadIds.contains(thread.id),
                            onTap: () => context.push('/chat/${thread.id}'),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatThreadCard extends StatelessWidget {
  const _ChatThreadCard({
    required this.thread,
    required this.timeLabel,
    required this.isTyping,
    required this.onTap,
  });

  final ChatThread thread;
  final String timeLabel;
  final bool isTyping;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasUnread = thread.unreadCount > 0;

    return GungBlueGlassCard(
      key: Key('chat_thread_${thread.id}'),
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      child: Row(
        children: [
          UserAvatar(
            name: thread.customerName,
            avatarUrl: thread.customerAvatarUrl,
            size: 48,
            showCobaltRing: hasUnread,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        thread.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeLabel,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: hasUnread
                                ? AppColors.cobalt
                                : AppColors.textSecondary,
                            fontWeight:
                                hasUnread ? FontWeight.w500 : FontWeight.w400,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isTyping ? 'Sedang mengetik...' : thread.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isTyping
                                  ? AppColors.cobalt
                                  : (hasUnread
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary),
                              fontWeight: isTyping
                                  ? FontWeight.w600
                                  : (hasUnread
                                      ? FontWeight.w500
                                      : FontWeight.w400),
                            ),
                      ),
                    ),
                    if (hasUnread) ...[
                      const SizedBox(width: 8),
                      Container(
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cobalt,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${thread.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
