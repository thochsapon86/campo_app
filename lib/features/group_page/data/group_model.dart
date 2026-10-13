// วางไฟล์นี้ที่: lib/features/group_page/data/group_model.dart

/// กลุ่ม 1 กลุ่ม (แถวของตาราง groups)
/// isMember ไม่ได้มาจากตาราง groups โดยตรง แต่ repository คำนวณเพิ่มว่า
/// "ผู้ใช้ปัจจุบันเป็นสมาชิกกลุ่มนี้ไหม" เพื่อให้ปุ่มเข้าร่วม/ออกแสดงถูกต้อง
class Group {
  final String id;
  final String name;
  final String? description;
  final String ownerId;
  final int memberCount;
  final DateTime createdAt;
  final bool isMember;

  const Group({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerId,
    required this.memberCount,
    required this.createdAt,
    this.isMember = false,
  });

  /// สร้างสำเนาที่เปลี่ยนแค่สถานะสมาชิก
  Group copyWith({bool? isMember}) => Group(
    id: id,
    name: name,
    description: description,
    ownerId: ownerId,
    memberCount: memberCount,
    createdAt: createdAt,
    isMember: isMember ?? this.isMember,
  );

  factory Group.fromJson(Map<String, dynamic> json, {bool isMember = false}) {
    return Group(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      ownerId: json['owner_id'] as String,
      memberCount: (json['member_count'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      isMember: isMember,
    );
  }
}

/// สมาชิก 1 คนในกลุ่ม (join ชื่อ/รูปจากตาราง profiles มาด้วย)
class GroupMember {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final bool isOwner;

  const GroupMember({
    required this.userId,
    required this.displayName,
    required this.avatarUrl,
    required this.isOwner,
  });

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    // profiles เป็น Map (หรือ List 1 ตัวในบางเวอร์ชัน client) เช็คทั้งสองแบบ
    final p = json['profiles'];
    final profile = p is List ? (p.isEmpty ? null : p.first) : p;
    return GroupMember(
      userId: json['user_id'] as String,
      displayName: (profile?['display_name'] as String?) ?? 'ผู้ใช้',
      avatarUrl: profile?['avatar_url'] as String?,
      isOwner: json['role'] == 'owner',
    );
  }
}
