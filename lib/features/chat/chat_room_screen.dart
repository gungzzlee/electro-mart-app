import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/chat.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../repositories/repository_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../orders/orders_providers.dart';
import '../products/products_providers.dart';
import 'chat_providers.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.threadId,
  });

  final String threadId;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  String? _pendingImagePath;
  ChatAttachmentCard? _pendingAttachment;
  bool _isSending = false;
  int _lastMarkedMessageCount = -1;

  ChatTypingCoordinator? _typingCoordinator;
  bool _wasCustomerTyping = false;
  int _lastRenderedMessageCount = -1;
  Timer? _adminTypingIdleTimer;
  DateTime? _lastAdminTypingSentAt;

  static const List<String> _quickReplies = [
    'Halo! Ada yang bisa dibantu?',
    'Pesanan sedang diproses ya.',
    'Stok ready, silakan checkout.',
    'Resi pengiriman sudah diperbarui.',
  ];

  @override
  void initState() {
    super.initState();
    _typingCoordinator = ref.read(chatTypingCoordinatorProvider);
    Future.microtask(() {
      if (mounted) {
        _typingCoordinator?.ensureListening(widget.threadId);
      }
    });
  }

  void _sendAdminTypingSignal(bool typing) {
    _typingCoordinator?.sendAdminTyping(widget.threadId, typing);
  }

  void _handleAdminTextChanged(String value) {
    _adminTypingIdleTimer?.cancel();
    _adminTypingIdleTimer = null;

    if (value.trim().isEmpty) {
      _sendAdminTypingSignal(false);
      return;
    }

    final now = DateTime.now();
    if (_lastAdminTypingSentAt == null ||
        now.difference(_lastAdminTypingSentAt!).inMilliseconds >= 1200) {
      _lastAdminTypingSentAt = now;
      _sendAdminTypingSignal(true);
    }

    _adminTypingIdleTimer = Timer(const Duration(milliseconds: 2000), () {
      _sendAdminTypingSignal(false);
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _adminTypingIdleTimer?.cancel();
    _sendAdminTypingSignal(false);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _markThreadReadIfNeeded(ChatThread thread) {
    if (thread.unreadCount <= 0) return;
    if (_lastMarkedMessageCount == thread.messages.length) return;
    _lastMarkedMessageCount = thread.messages.length;
    Future.microtask(() {
      if (mounted) {
        ref.read(chatActionsProvider).markAsRead(thread.id);
      }
    });
  }

  Future<void> _pickPhoto() async {
    try {
      final picked =
          await ref.read(mediaPickerServiceProvider).pickGalleryImages();
      if (picked.isNotEmpty && mounted) {
        setState(() => _pendingImagePath = picked.first);
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memilih foto: $e',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _showAttachmentPicker() async {
    var products = ref.read(allProductsCountProvider).valueOrNull ?? const <Product>[];
    var orders = ref.read(allOrdersProvider).valueOrNull ?? const <Order>[];
    if (products.isEmpty || orders.isEmpty) {
      try {
        final pFuture = products.isEmpty
            ? ref.read(allProductsCountProvider.future)
            : Future<List<Product>>.value(products);
        final oFuture = orders.isEmpty
            ? ref.read(allOrdersProvider.future)
            : Future<List<Order>>.value(orders);
        products = await pFuture;
        orders = await oFuture;
      } catch (e) {
        if (mounted) {
          showGungSnackBar(
            context,
            'Gagal memuat lampiran: $e',
            type: GungSnackBarType.error,
          );
        }
        return;
      }
    }
    if (!mounted) return;

    var showOrders = false;
    var query = '';
    final searchCtrl = TextEditingController();

    final chosen = await showGungBottomSheet<ChatAttachmentCard>(
      context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final q = query.trim().toLowerCase();
            final activeProducts = products
                .where((p) => !p.isArchived)
                .where(
                  (p) =>
                      q.isEmpty ||
                      p.name.toLowerCase().contains(q) ||
                      p.category.toLowerCase().contains(q),
                )
                .toList();
            final filteredOrders = orders
                .where(
                  (o) =>
                      q.isEmpty ||
                      o.orderNumber.toLowerCase().contains(q) ||
                      o.address.recipientName.toLowerCase().contains(q),
                )
                .toList();

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 6),
                Text(
                  'Lampirkan ke Chat',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 14),
                CapsuleSegmentedControl<bool>(
                  options: const [
                    SegmentOption(value: false, label: 'Produk'),
                    SegmentOption(value: true, label: 'Pesanan'),
                  ],
                  selectedValue: showOrders,
                  onChanged: (val) => setSheetState(() => showOrders = val),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: searchCtrl,
                  decoration: InputDecoration(
                    hintText: showOrders
                        ? 'Cari nomor pesanan atau nama...'
                        : 'Cari nama atau kategori produk...',
                    prefixIcon: const Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 18,
                    ),
                    isDense: true,
                  ),
                  onChanged: (val) => setSheetState(() => query = val),
                ),
                const SizedBox(height: 12),
                if (!showOrders) ...[
                  if (activeProducts.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text('Belum ada produk aktif.'),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: activeProducts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final p = activeProducts[idx];
                          return _AttachmentOptionTile(
                            imagePath: p.primaryImage,
                            title: p.name,
                            subtitle: '${p.category} · Stok ${p.stock}',
                            amount: p.price,
                            onTap: () {
                              Navigator.of(ctx).pop(
                                ChatAttachmentCard(
                                  type: ChatAttachmentType.product,
                                  targetId: p.id,
                                  title: p.name,
                                  subtitle: '${p.category} · Stok ${p.stock}',
                                  amount: p.price,
                                  imagePath: p.primaryImage,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                ] else ...[
                  if (filteredOrders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text('Belum ada pesanan.'),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 300),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: filteredOrders.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final o = filteredOrders[idx];
                          return _AttachmentOptionTile(
                            imagePath:
                                o.items.isNotEmpty ? o.items.first.image : '',
                            title: o.orderNumber,
                            subtitle:
                                '${UserAvatar.firstNameOf(o.address.recipientName)} · ${o.status.label}',
                            amount: o.total,
                            onTap: () {
                              Navigator.of(ctx).pop(
                                ChatAttachmentCard(
                                  type: ChatAttachmentType.order,
                                  targetId: o.id,
                                  title: o.orderNumber,
                                  subtitle:
                                      '${o.items.isNotEmpty ? o.items.first.name : ''} · ${o.totalItemsCount} barang',
                                  amount: o.total,
                                  imagePath: o.items.isNotEmpty
                                      ? o.items.first.image
                                      : null,
                                  statusLabel: o.status.label,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              ],
            );
          },
        );
      },
    );

    searchCtrl.dispose();
    if (chosen != null && mounted) {
      setState(() => _pendingAttachment = chosen);
    }
  }

  Future<void> _sendMessage({String? overrideText}) async {
    final text = (overrideText ?? _messageController.text).trim();
    if (text.isEmpty &&
        _pendingImagePath == null &&
        _pendingAttachment == null) {
      return;
    }
    if (_isSending) return;

    _adminTypingIdleTimer?.cancel();
    _adminTypingIdleTimer = null;
    _sendAdminTypingSignal(false);

    setState(() => _isSending = true);
    try {
      await ref.read(chatActionsProvider).sendMessage(
            threadId: widget.threadId,
            text: text,
            imagePath: overrideText == null ? _pendingImagePath : null,
            attachment: overrideText == null ? _pendingAttachment : null,
          );
      if (mounted) {
        if (overrideText == null) {
          _messageController.clear();
          _pendingImagePath = null;
          _pendingAttachment = null;
        }
        setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal mengirim pesan: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  String _formatDateHeader(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(local.year, local.month, local.day);
    final diff = today.difference(date).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return DateFormat('d MMM yyyy', 'id_ID').format(local);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(chatRealtimeSyncProvider);
    ref.watch(allProductsCountProvider);
    ref.watch(allOrdersProvider);
    final isCustomerTyping = ref.watch(
      typingThreadIdsProvider.select((s) => s.contains(widget.threadId)),
    );
    if (isCustomerTyping && !_wasCustomerTyping) {
      _scrollToBottom();
    }
    _wasCustomerTyping = isCustomerTyping;
    final threadAsync = ref.watch(chatThreadDetailProvider(widget.threadId));

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: threadAsync.when(
            loading: () => const Column(
              children: [
                GungPageHeader(title: 'Ruang Chat', showBack: true),
                Expanded(
                  child: LoadingStateView(
                    message: 'Memuat percakapan...',
                    variant: LoadingSkeletonVariant.chat,
                  ),
                ),
              ],
            ),
            error: (error, _) => Column(
              children: [
                const GungPageHeader(title: 'Ruang Chat', showBack: true),
                Expanded(
                  child: ErrorStateView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(
                      chatThreadDetailProvider(widget.threadId),
                    ),
                  ),
                ),
              ],
            ),
            data: (thread) {
              if (thread == null) {
                return Column(
                  children: [
                    const GungPageHeader(title: 'Ruang Chat', showBack: true),
                    Expanded(
                      child: EmptyStateView(
                        icon: PhosphorIconsRegular.chatCircleDots,
                        title: 'Percakapan tidak ditemukan',
                        description: 'Utas chat pelanggan tidak tersedia.',
                      ),
                    ),
                  ],
                );
              }

              _markThreadReadIfNeeded(thread);
              if (_lastRenderedMessageCount >= 0 &&
                  thread.messages.length > _lastRenderedMessageCount) {
                _scrollToBottom();
              }
              _lastRenderedMessageCount = thread.messages.length;

              return Column(
                children: [
                  // Header ruang chat
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        CircleIconButton(
                          key: const Key('chat_room_back_button'),
                          icon: PhosphorIconsRegular.arrowLeft,
                          tooltip: 'Kembali',
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => context.push(
                              '/pelanggan/${thread.customerId}',
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  UserAvatar(
                                    name: thread.customerName,
                                    avatarUrl: thread.customerAvatarUrl,
                                    size: 40,
                                    showCobaltRing: true,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          thread.customerName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        Text(
                                          isCustomerTyping
                                              ? 'Sedang mengetik...'
                                              : 'Ketuk untuk profil pelanggan',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 11.5,
                                                color: isCustomerTyping
                                                    ? AppColors.cobalt
                                                    : AppColors.textSecondary,
                                                fontWeight: isCustomerTyping
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Daftar pesan + pemisah tanggal + indikator mengetik
                  Expanded(
                    child: (thread.messages.isEmpty && !isCustomerTyping)
                        ? Center(
                            child: EmptyStateView(
                              icon: PhosphorIconsRegular.chatCircleDots,
                              title: 'Mulai percakapan',
                              description:
                                  'Kirim pesan atau gunakan balasan cepat di bawah.',
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            itemCount: thread.messages.length +
                                (isCustomerTyping ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (isCustomerTyping &&
                                  index == thread.messages.length) {
                                return _TypingIndicatorBubble(
                                  customerName: thread.customerName,
                                );
                              }
                              final msg = thread.messages[index];
                              final showDateHeader = index == 0 ||
                                  !_isSameDay(
                                    thread.messages[index - 1].createdAt,
                                    msg.createdAt,
                                  );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showDateHeader) ...[
                                    if (index > 0) const SizedBox(height: 10),
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          border: Border.all(
                                            color: AppColors.cardBorder,
                                          ),
                                        ),
                                        child: Text(
                                          _formatDateHeader(msg.createdAt),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  _MessageBubble(
                                    message: msg,
                                    onTapAttachment: (att) {
                                      if (att.type ==
                                          ChatAttachmentType.product) {
                                        context.push(
                                          '/produk/${att.targetId}/edit',
                                        );
                                      } else {
                                        context.push(
                                          '/pesanan/${att.targetId}',
                                        );
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              );
                            },
                          ),
                  ),

                  // Balasan cepat + lampiran tertunda + composer
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      border: const Border(
                        top: BorderSide(color: Colors.white, width: 1.2),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 18,
                          offset: Offset(0, -6),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Balasan cepat
                          SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _quickReplies.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final reply = _quickReplies[idx];
                                return ActionChip(
                                  key: Key('chat_quick_reply_$idx'),
                                  label: Text(
                                    reply,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.cobalt,
                                    ),
                                  ),
                                  backgroundColor: AppColors.cobaltSoft,
                                  side: const BorderSide(
                                    color: AppColors.cobaltBorder,
                                  ),
                                  shape: const StadiumBorder(),
                                  onPressed: _isSending
                                      ? null
                                      : () => _sendMessage(overrideText: reply),
                                );
                              },
                            ),
                          ),

                          if (_pendingImagePath != null ||
                              _pendingAttachment != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.cobaltSoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  if (_pendingImagePath != null)
                                    ProductImage(
                                      source: _pendingImagePath!,
                                      width: 40,
                                      height: 40,
                                      borderRadius: 10,
                                      cacheWidth: 140,
                                    )
                                  else if (_pendingAttachment?.imagePath !=
                                      null)
                                    ProductImage(
                                      source: _pendingAttachment!.imagePath!,
                                      width: 40,
                                      height: 40,
                                      borderRadius: 10,
                                      cacheWidth: 140,
                                    ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _pendingAttachment != null
                                          ? _pendingAttachment!.title
                                          : 'Foto siap dikirim',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.cobalt,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus lampiran',
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _pendingImagePath = null;
                                        _pendingAttachment = null;
                                      });
                                    },
                                    icon: Icon(
                                      PhosphorIconsRegular.x,
                                      size: 16,
                                      color: AppColors.cobalt,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 8),
                          Row(
                            children: [
                              CircleIconButton(
                                key: const Key('chat_attach_photo_button'),
                                icon: PhosphorIconsRegular.image,
                                tooltip: 'Kirim foto',
                                onPressed: _isSending ? null : _pickPhoto,
                              ),
                              const SizedBox(width: 6),
                              CircleIconButton(
                                key: const Key('chat_attach_card_button'),
                                icon: PhosphorIconsRegular.paperclip,
                                tooltip: 'Lampirkan produk/pesanan',
                                onPressed:
                                    _isSending ? null : _showAttachmentPicker,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  key: const Key('chat_message_input'),
                                  controller: _messageController,
                                  textInputAction: TextInputAction.send,
                                  onChanged: _handleAdminTextChanged,
                                  onSubmitted: (_) => _sendMessage(),
                                  decoration: InputDecoration(
                                    hintText: 'Tulis pesan...',
                                    fillColor: AppColors.background,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: AppColors.cobalt,
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Material(
                                color: AppColors.cobalt,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  key: const Key('chat_send_button'),
                                  customBorder: const CircleBorder(),
                                  onTap: _isSending ? null : _sendMessage,
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: _isSending
                                        ? const Center(
                                            child: InlineShimmerPill(
                                              width: 18,
                                              height: 10,
                                            ),
                                          )
                                        : Icon(
                                            PhosphorIconsRegular.paperPlaneTilt,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onTapAttachment,
  });

  final ChatMessage message;
  final ValueChanged<ChatAttachmentCard> onTapAttachment;

  @override
  Widget build(BuildContext context) {
    final isAdmin = message.sender == ChatMessageSender.admin;
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.78;
    final timeText = DateFormat('HH:mm').format(message.createdAt.toLocal());

    return Align(
      alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isAdmin
                ? AppColors.cobalt
                : Colors.white.withValues(alpha: 0.90),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(20),
              topRight: const Radius.circular(20),
              bottomLeft: Radius.circular(isAdmin ? 20 : 6),
              bottomRight: Radius.circular(isAdmin ? 6 : 20),
            ),
            border: isAdmin
                ? null
                : Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: isAdmin
                    ? AppColors.cobaltShadow
                    : AppColors.cardShadow,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.attachment != null) ...[
                _EmbeddedAttachmentCard(
                  attachment: message.attachment!,
                  onDark: isAdmin,
                  onTap: () => onTapAttachment(message.attachment!),
                ),
                if (message.text.isNotEmpty || message.imagePath != null)
                  const SizedBox(height: 8),
              ],
              if (message.imagePath != null &&
                  message.imagePath!.isNotEmpty) ...[
                ProductImage(
                  source: message.imagePath!,
                  width: double.infinity,
                  height: 150,
                  borderRadius: 14,
                  cacheWidth: 420,
                ),
                if (message.text.isNotEmpty) const SizedBox(height: 8),
              ],
              if (message.text.isNotEmpty)
                Text(
                  message.text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isAdmin ? Colors.white : AppColors.textPrimary,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                ),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeText,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isAdmin
                          ? Colors.white.withValues(alpha: 0.78)
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 5),
                    Icon(
                      message.status == ChatMessageStatus.read
                          ? PhosphorIconsRegular.checks
                          : PhosphorIconsRegular.check,
                      size: 13,
                      color: message.status == ChatMessageStatus.read
                          ? AppColors.cobaltSoft
                          : Colors.white.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      message.status.label,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmbeddedAttachmentCard extends StatelessWidget {
  const _EmbeddedAttachmentCard({
    required this.attachment,
    required this.onDark,
    required this.onTap,
  });

  final ChatAttachmentCard attachment;
  final bool onDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: onDark
          ? Colors.white.withValues(alpha: 0.16)
          : AppColors.cobaltSoft.withValues(alpha: 0.75),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              if (attachment.imagePath != null &&
                  attachment.imagePath!.isNotEmpty) ...[
                ProductImage(
                  source: attachment.imagePath!,
                  width: 44,
                  height: 44,
                  borderRadius: 10,
                  cacheWidth: 150,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: onDark ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      attachment.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: onDark
                            ? Colors.white.withValues(alpha: 0.82)
                            : AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatRupiah(attachment.amount),
                      style: TextStyle(
                        color: onDark ? Colors.white : AppColors.cobalt,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.arrowRight,
                size: 14,
                color: onDark ? Colors.white : AppColors.cobalt,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentOptionTile extends StatelessWidget {
  const _AttachmentOptionTile({
    required this.imagePath,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.onTap,
  });

  final String imagePath;
  final String title;
  final String subtitle;
  final int amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GungBlueGlassCard(
      padding: const EdgeInsets.all(10),
      radius: 18,
      onTap: onTap,
      child: Row(
        children: [
          ProductImage(
            source: imagePath,
            width: 44,
            height: 44,
            borderRadius: 12,
            cacheWidth: 140,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatRupiah(amount),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.cobalt,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatefulWidget {
  const _TypingIndicatorBubble({required this.customerName});

  final String customerName;

  @override
  State<_TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<_TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firstName = UserAvatar.firstNameOf(widget.customerName);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(6),
          ),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final phase = (_controller.value * 3 - index) % 3;
                    final opacity = phase >= 0 && phase < 1
                        ? 1.0
                        : 0.35;
                    return Padding(
                      padding: EdgeInsets.only(right: index < 2 ? 4 : 0),
                      child: Opacity(
                        opacity: opacity,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.cobalt,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(width: 8),
            Text(
              '$firstName sedang mengetik...',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.cobalt,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
