import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/supabase_config.dart';
import '../../models/chat.dart';
import '../chat_repository.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;

  static const String _threadSelect =
      'id, customer_id, last_message, last_message_at, created_at, profiles:customer_id(id, name, avatar_url), chat_messages(id, thread_id, sender_role, text, image_url, product_id, order_id, read_at, created_at)';

  @override
  Future<List<ChatThread>> getThreads({
    String? searchQuery,
    bool unreadOnly = false,
  }) async {
    final rows = await _client
        .from('chat_threads')
        .select(_threadSelect)
        .order('last_message_at', ascending: false);

    final query = (searchQuery ?? '').trim().toLowerCase();
    final rawThreads = (rows as List<dynamic>).cast<Map<String, dynamic>>();

    final attachmentRefs = await _loadAttachmentLookup(rawThreads);
    final threads = rawThreads
        .map((row) => _mapThread(row, attachmentRefs))
        .where((thread) {
      if (unreadOnly && thread.unreadCount <= 0) return false;
      if (query.isNotEmpty) {
        final matchName = thread.customerName.toLowerCase().contains(query);
        final matchMsg = thread.lastMessage.toLowerCase().contains(query);
        return matchName || matchMsg;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

    return threads;
  }

  @override
  Future<ChatThread?> getThreadById(String threadId) async {
    final row = await _client
        .from('chat_threads')
        .select(_threadSelect)
        .eq('id', threadId)
        .maybeSingle();

    if (row == null) return null;
    final attachmentRefs = await _loadAttachmentLookup([row]);
    return _mapThread(row, attachmentRefs);
  }

  @override
  Future<ChatThread> getOrCreateThreadForCustomer({
    required String customerId,
    String? relatedOrderId,
  }) async {
    final existing = await _client
        .from('chat_threads')
        .select(_threadSelect)
        .eq('customer_id', customerId)
        .maybeSingle();

    if (existing != null) {
      final refs = await _loadAttachmentLookup([existing]);
      return _mapThread(existing, refs);
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final created = await _client
        .from('chat_threads')
        .insert({
          'customer_id': customerId,
          'last_message': 'Belum ada pesan',
          'last_message_at': nowIso,
        })
        .select(_threadSelect)
        .single();

    final refs = await _loadAttachmentLookup([created]);
    return _mapThread(created, refs);
  }

  @override
  Future<ChatMessage> sendMessage({
    required String threadId,
    required String text,
    String? imagePath,
    ChatAttachmentCard? attachment,
  }) async {
    final threadRow = await _client
        .from('chat_threads')
        .select('id, customer_id')
        .eq('id', threadId)
        .maybeSingle();

    if (threadRow == null) {
      throw StateError('Utas chat tidak ditemukan.');
    }

    final trimmed = text.trim();
    final resolvedImageUrl = await _resolveImageUrl(
      threadId: threadId,
      imagePath: imagePath,
    );

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final productId =
        attachment?.type == ChatAttachmentType.product ? attachment?.targetId : null;
    final orderId =
        attachment?.type == ChatAttachmentType.order ? attachment?.targetId : null;

    final inserted = await _client
        .from('chat_messages')
        .insert({
          'thread_id': threadId,
          'sender_role': 'seller',
          'sender_id': _client.auth.currentUser?.id,
          'text': trimmed,
          'image_url': resolvedImageUrl,
          'product_id': productId,
          'order_id': orderId,
          'created_at': nowIso,
          'read_at': null,
        })
        .select(
          'id, thread_id, sender_role, text, image_url, product_id, order_id, read_at, created_at',
        )
        .single();

    final preview = trimmed.isNotEmpty
        ? trimmed
        : (resolvedImageUrl != null
            ? 'Mengirim foto'
            : (attachment != null ? attachment.title : 'Pesan baru'));

    await _client.from('chat_threads').update({
      'last_message': preview,
      'last_message_at': nowIso,
    }).eq('id', threadId);

    // Kirim notifikasi chat baru ke pembeli di web store.
    await _client.from('notifications').insert({
      'user_id': threadRow['customer_id'].toString(),
      'audience': 'buyer',
      'type': 'CHAT_NEW',
      'title': 'Pesan baru dari GUNG MART',
      'message': preview,
      'thread_id': threadId,
      'target_route': '/chat',
    });

    return ChatMessage(
      id: inserted['id'].toString(),
      threadId: threadId,
      sender: ChatMessageSender.admin,
      text: (inserted['text'] ?? '').toString(),
      imagePath: inserted['image_url']?.toString(),
      attachment: attachment,
      createdAt:
          DateTime.tryParse((inserted['created_at'] ?? '').toString()) ??
              DateTime.now(),
      status: ChatMessageStatus.sent,
    );
  }

  @override
  Future<void> markThreadAsRead(String threadId) async {
    await _client
        .from('chat_messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('thread_id', threadId)
        .eq('sender_role', 'buyer')
        .isFilter('read_at', null);
  }

  @override
  Future<int> getTotalUnreadCount() async {
    final rows = await _client
        .from('chat_messages')
        .select('id')
        .eq('sender_role', 'buyer')
        .isFilter('read_at', null);
    return (rows as List<dynamic>).length;
  }

  Future<String?> _resolveImageUrl({
    required String threadId,
    required String? imagePath,
  }) async {
    final raw = (imagePath ?? '').trim();
    if (raw.isEmpty) return null;

    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('/products/') ||
        raw.startsWith('assets/')) {
      return raw;
    }

    if (kIsWeb) {
      throw UnsupportedError(
        'Unggah foto lokal dari Flutter Web belum didukung.',
      );
    }

    final file = File(raw);
    if (!await file.exists()) {
      throw StateError('File foto chat tidak ditemukan.');
    }

    final bytes = await file.readAsBytes();
    final lower = raw.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
            ? 'webp'
            : 'jpg';
    final mimeType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

    try {
      final objectPath =
          'chat/$threadId/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _client.storage.from(SupabaseConfig.productImagesBucket).uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: mimeType),
          );
      return _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .getPublicUrl(objectPath);
    } catch (e) {
      throw StateError('Gagal mengunggah foto chat ke storage: $e');
    }
  }

  Future<
      ({
        Map<String, Map<String, dynamic>> products,
        Map<String, Map<String, dynamic>> orders,
      })> _loadAttachmentLookup(List<Map<String, dynamic>> threads) async {
    final productIds = <String>{};
    final orderIds = <String>{};

    for (final thread in threads) {
      final msgs = (thread['chat_messages'] as List<dynamic>?) ?? const [];
      for (final m in msgs.whereType<Map<String, dynamic>>()) {
        final pid = m['product_id']?.toString();
        final oid = m['order_id']?.toString();
        if (pid != null && pid.isNotEmpty) productIds.add(pid);
        if (oid != null && oid.isNotEmpty) orderIds.add(oid);
      }
    }

    final productMap = <String, Map<String, dynamic>>{};
    if (productIds.isNotEmpty) {
      final pRows = await _client
          .from('products')
          .select('id, name, category_name, price, stock, images')
          .inFilter('id', productIds.toList());
      for (final p in (pRows as List<dynamic>).whereType<Map<String, dynamic>>()) {
        productMap[p['id'].toString()] = p;
      }
    }

    final orderMap = <String, Map<String, dynamic>>{};
    if (orderIds.isNotEmpty) {
      final oRows = await _client
          .from('orders')
          .select('id, order_number, status, total, order_items(quantity)')
          .inFilter('id', orderIds.toList());
      for (final o in (oRows as List<dynamic>).whereType<Map<String, dynamic>>()) {
        orderMap[o['id'].toString()] = o;
      }
    }

    return (products: productMap, orders: orderMap);
  }

  ChatThread _mapThread(
    Map<String, dynamic> row,
    ({
      Map<String, Map<String, dynamic>> products,
      Map<String, Map<String, dynamic>> orders,
    }) refs,
  ) {
    final profile = (row['profiles'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};
    final msgsRaw = (row['chat_messages'] as List<dynamic>?) ?? const [];

    var unreadCount = 0;
    final messages = msgsRaw.whereType<Map<String, dynamic>>().map((m) {
      final isSeller = (m['sender_role'] ?? 'buyer').toString() == 'seller';
      final readAt = m['read_at']?.toString();
      if (!isSeller && (readAt == null || readAt.isEmpty)) {
        unreadCount++;
      }

      ChatAttachmentCard? attachment;
      final pid = m['product_id']?.toString();
      final oid = m['order_id']?.toString();

      if (pid != null && refs.products.containsKey(pid)) {
        final p = refs.products[pid]!;
        final imgs = (p['images'] as List<dynamic>?) ?? const [];
        attachment = ChatAttachmentCard(
          type: ChatAttachmentType.product,
          targetId: pid,
          title: (p['name'] ?? 'Produk').toString(),
          subtitle:
              '${(p['category_name'] ?? 'Produk').toString()} · Stok ${(p['stock'] as num?)?.toInt() ?? 0}',
          amount: (p['price'] as num?)?.toInt() ?? 0,
          imagePath: imgs.isNotEmpty ? imgs.first.toString() : null,
        );
      } else if (oid != null && refs.orders.containsKey(oid)) {
        final o = refs.orders[oid]!;
        final items = (o['order_items'] as List<dynamic>?) ?? const [];
        final totalQty = items.whereType<Map<String, dynamic>>().fold<int>(
              0,
              (sum, it) => sum + ((it['quantity'] as num?)?.toInt() ?? 1),
            );
        attachment = ChatAttachmentCard(
          type: ChatAttachmentType.order,
          targetId: oid,
          title: (o['order_number'] ?? 'Pesanan').toString(),
          subtitle: '$totalQty barang · ${formatRupiah((o['total'] as num?)?.toInt() ?? 0)}',
          amount: (o['total'] as num?)?.toInt() ?? 0,
          statusLabel: (o['status'] ?? '').toString(),
        );
      }

      return ChatMessage(
        id: m['id'].toString(),
        threadId: row['id'].toString(),
        sender: isSeller ? ChatMessageSender.admin : ChatMessageSender.customer,
        text: (m['text'] ?? '').toString(),
        imagePath: m['image_url']?.toString(),
        attachment: attachment,
        createdAt:
            DateTime.tryParse((m['created_at'] ?? '').toString()) ??
                DateTime.now(),
        status: readAt != null && readAt.isNotEmpty
            ? ChatMessageStatus.read
            : ChatMessageStatus.sent,
      );
    }).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return ChatThread(
      id: row['id'].toString(),
      customerId: row['customer_id'].toString(),
      customerName: (profile['name'] ?? 'Pelanggan').toString(),
      customerAvatarUrl: profile['avatar_url']?.toString(),
      unreadCount: unreadCount,
      lastMessage: (row['last_message'] ?? '').toString(),
      lastMessageAt:
          DateTime.tryParse((row['last_message_at'] ?? '').toString()) ??
              DateTime.now(),
      messages: messages,
    );
  }
}
