// วางไฟล์นี้ที่: lib/features/chat/data/chat_models.dart

import '../../../core/utils/media_message_content.dart';

/// ห้องแชท 1 แถวในหน้ารายการแชท (ได้จาก RPC get_my_conversations)
class ChatConversation {
  final String id;
  final String otherUserId;
  final String otherDisplayName;
  final String? otherAvatarUrl; // รูปโปรไฟล์อีกฝ่าย (null = ใช้ตัวอักษรแทน)
  final String? nickname; // ชื่อเล่นที่เราตั้งให้อีกฝ่าย (null = ยังไม่ตั้ง)
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final bool hasUnread;

  const ChatConversation({
    required this.id,
    required this.otherUserId,
    required this.otherDisplayName,
    this.otherAvatarUrl,
    this.nickname,
    this.lastMessage,
    this.lastMessageAt,
    this.hasUnread = false,
  });

  /// ชื่อที่ใช้แสดง: ชื่อเล่นถ้าตั้งไว้ ไม่งั้นใช้ชื่อจริงที่อีกฝ่ายตั้ง
  String get title => (nickname != null && nickname!.trim().isNotEmpty)
      ? nickname!
      : otherDisplayName;

  String get lastMessagePreview {
    if (lastMessage == null) return 'ยังไม่มีข้อความ';
    final parsed = MessageContent.parse(lastMessage!);
    if (parsed.attachments.isNotEmpty) {
      final hasVideo = parsed.attachments.any((item) => item.kind == 'video');
      final hasGif = parsed.attachments.any((item) => item.kind == 'gif');
      final hasImage = parsed.attachments.any((item) => item.kind == 'image');
      if (hasVideo && hasImage) return 'ส่งรูปและวิดีโอ';
      if (hasVideo) return 'ส่งวิดีโอ';
      if (hasImage && hasGif) return 'ส่งรูปและ GIF';
      if (hasImage) return 'ส่งรูป';
      return 'ส่ง GIF';
    }
    return parsed.text;
  }


  /// แปลง JSON ที่ฟังก์ชัน SQL คืนมา (ชื่อ key ตรงกับคอลัมน์ที่ returns table)
  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['conversation_id'] as String,
      otherUserId: json['other_user_id'] as String,
      otherDisplayName: (json['other_display_name'] as String?) ?? 'ผู้ใช้',
      otherAvatarUrl: json['other_avatar_url'] as String?,
      nickname: json['partner_nickname'] as String?,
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

  MessageContent get parsedContent => MessageContent.parse(content);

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
  final String? avatarUrl;

  const ChatUser({
    required this.id,
    required this.displayName,
    this.username,
    this.avatarUrl,
  });

  factory ChatUser.fromJson(Map<String, dynamic> json) {
    return ChatUser(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? 'ผู้ใช้',
      username: json['username'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
