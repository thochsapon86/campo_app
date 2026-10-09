// วางไฟล์นี้ที่: lib/features/chat/data/chat_models.dart

/// ห้องแชท 1 แถวในหน้ารายการแชท (ได้จาก RPC get_my_conversations)
class ChatConversation {
  final String id;
  final String otherUserId;
  final String otherDisplayName;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final bool hasUnread;

  const ChatConversation({
    required this.id,
    required this.otherUserId,
    required this.otherDisplayName,
    this.lastMessage,
    this.lastMessageAt,
    this.hasUnread = false,
  });

  /// แปลง JSON ที่ฟังก์ชัน SQL คืนมา (ชื่อ key ตรงกับคอลัมน์ที่ returns table)
  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['conversation_id'] as String,
      otherUserId: json['other_user_id'] as String,
      otherDisplayName: (json['other_display_name'] as String?) ?? 'ผู้ใช้',
      lastMessage: json['last_message'] as String?,
      lastMessageAt: json['last_message_at'] == null
          ? null
          : DateTime.parse(json['last_message_at'] as String).toLocal(),
      hasUnread: (json['has_unread'] as bool?) ?? false,
    );
  }
}

/// ข้อความ 1 ข้อความในห้องแชท (แถวของตาราง messages)
class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String content;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.content,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      content: (json['content'] as String?) ?? '',
      // Supabase ส่งเวลาเป็น UTC -> แปลงเป็นเวลาเครื่องก่อนแสดงผล
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}

/// ผู้ใช้ที่ค้นเจอในหน้า "แชทใหม่"
class ChatUser {
  final String id;
  final String displayName;
  final String? username;

  const ChatUser({required this.id, required this.displayName, this.username});

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? 'ผู้ใช้',
      username: json['username'] as String?,
    );
  }
}
