// วางไฟล์นี้ที่: lib/features/notifications/data/notification_model.dart

/// แจ้งเตือน 1 รายการ (แถวของตาราง notifications + ชื่อผู้กระทำที่ join มา)
class AppNotification {
  final String id;
  final String type; // 'reaction' | 'comment' | 'follow' | 'friend_request'
  final String? actorName;
  final String? refId; // post id ที่เกี่ยวข้อง (follow = null)
  final String? commentId; // เฉพาะแจ้งเตือนชนิด comment: คอมเมนต์ที่เกิดขึ้น
  final String? actorId; // ผู้กระทำ — ใช้เปิดโปรไฟล์ตอนแตะแจ้งเตือน "ติดตาม"
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.actorName,
    this.refId,
    this.commentId,
    this.actorId,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    // join profiles อาจมาเป็น Map หรือ List จึงรองรับทั้งสองแบบ (เหมือน Post)
    final p = json['profiles'];
    final profile = p is List ? (p.isEmpty ? null : p.first) : p;
    return AppNotification(
      id: json['id'] as String,
      type: json['type'] as String,
      actorName: profile is Map ? profile['display_name'] as String? : null,
      refId: json['ref_id'] as String?,
      commentId: json['comment_id'] as String?,
      actorId: json['actor_id'] as String?,
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  /// ข้อความที่แสดงให้ผู้ใช้อ่าน สร้างจากชนิดแจ้งเตือน
  String get message {
    final who = actorName ?? 'ผู้ใช้';
    switch (type) {
      case 'reaction':
        return '$who แสดงความรู้สึกต่อโพสต์ของคุณ';
      case 'comment':
        return '$who แสดงความคิดเห็นในโพสต์ของคุณ';
      case 'follow':
        return '$who เริ่มติดตามคุณ';
      case 'friend_request':
        return '$who ส่งคำขอเป็นเพื่อนให้คุณ';
      default:
        return '$who มีกิจกรรมใหม่';
    }
  }
}
