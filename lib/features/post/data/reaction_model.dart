// วางไฟล์นี้ที่: lib/features/post/data/reaction_model.dart

/// reaction 1 อันของใครคนหนึ่งบนโพสต์ (ใช้แสดงในหน้า "ใครรีแอคบ้าง")
class ReactionEntry {
  final String type; // like/love/haha/wow/sad/angry/dislike
  final String? userDisplayName;
  final DateTime createdAt;

  const ReactionEntry({
    required this.type,
    required this.createdAt,
    this.userDisplayName,
  });

  factory ReactionEntry.fromJson(Map<String, dynamic> json) {
    // ผล join profiles อาจมาเป็น Map (ปกติ) หรือ List ขึ้นกับว่า PostgREST
    // ตีความความสัมพันธ์เป็น one-to-one หรือ one-to-many จึงรองรับทั้งสองแบบ
    final p = json['profiles'];
    final profile = p is List ? (p.isEmpty ? null : p.first) : p;
    return ReactionEntry(
      type: json['type'] as String,
      userDisplayName: profile is Map
          ? profile['display_name'] as String?
          : null,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }
}
