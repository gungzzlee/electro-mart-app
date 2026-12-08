/// Pengirim pesan pada ruang chat admin.
enum ChatMessageSender { admin, customer }

/// Status keterbacaan pesan yang dikirim admin.
enum ChatMessageStatus {
  sent('Terkirim'),
  read('Dibaca');

  const ChatMessageStatus(this.label);
  final String label;
}

/// Jenis kartu lampiran di dalam gelembung chat.
enum ChatAttachmentType { product, order }

/// Kartu ringkas produk atau pesanan yang disematkan dalam pesan chat.
class ChatAttachmentCard {
  const ChatAttachmentCard({
    required this.type,
    required this.targetId,
    required this.title,
    required this.subtitle,
    required this.amount,
    this.imagePath,
    this.statusLabel,
  });

  final ChatAttachmentType type;
  final String targetId;
  final String title;
  final String subtitle;
  final int amount;
  final String? imagePath;
  final String? statusLabel;
}

/// Satu gelembung pesan di ruang chat.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.sender,
    required this.text,
    required this.createdAt,
    this.imagePath,
    this.attachment,
    this.status = ChatMessageStatus.read,
  });

  final String id;
  final String threadId;
  final ChatMessageSender sender;
  final String text;
  final DateTime createdAt;
  final String? imagePath;
  final ChatAttachmentCard? attachment;
  final ChatMessageStatus status;

  ChatMessage copyWith({
    String? id,
    String? threadId,
    ChatMessageSender? sender,
    String? text,
    DateTime? createdAt,
    String? imagePath,
    ChatAttachmentCard? attachment,
    ChatMessageStatus? status,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      imagePath: imagePath ?? this.imagePath,
      attachment: attachment ?? this.attachment,
      status: status ?? this.status,
    );
  }
}

/// Utas percakapan antara admin dan satu pelanggan.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.customerId,
    required this.customerName,
    this.customerAvatarUrl,
    required this.unreadCount,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.messages,
  });

  final String id;
  final String customerId;
  final String customerName;
  final String? customerAvatarUrl;
  final int unreadCount;
  final String lastMessage;
  final DateTime lastMessageAt;
  final List<ChatMessage> messages;

  ChatThread copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerAvatarUrl,
    int? unreadCount,
    String? lastMessage,
    DateTime? lastMessageAt,
    List<ChatMessage>? messages,
  }) {
    return ChatThread(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerAvatarUrl: customerAvatarUrl ?? this.customerAvatarUrl,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      messages: messages ?? this.messages,
    );
  }
}
