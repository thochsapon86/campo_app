// วางไฟล์นี้ที่: lib/features/post/data/post_model.dart

/// โมเดลแทนโพสต์ 1 โพสต์ ใช้แปลงข้อมูลที่ได้จาก Supabase (Map<String, dynamic>)
/// ให้เป็น object ที่ใช้งานใน Dart ได้สะดวก แทนที่จะเข้าถึงด้วย key string
/// ตรงๆ ทุกครั้ง (json['content']) ซึ่งเสี่ยง typo และไม่มี type checking
class Post {
  final String id;
  final String authorId;
  final String? authorDisplayName; // มาจากตาราง profiles ที่ join มาด้วย
  final String? authorAvatarUrl; // รูปโปรไฟล์ผู้โพสต์ (join มาพร้อมชื่อ)
  final String? groupId; // null = โพสต์อยู่ในฟีดหลัก ไม่ใช่ในกลุ่ม
  final String type; // 'text' หรือ 'image' ตาม post_type enum ใน schema
  final String visibility; // 'public', 'friends' หรือ 'private'
  final String? content;
  final List<String> mediaUrls;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;
  // reaction ที่ผู้ใช้คนนี้เคยกดไว้กับโพสต์นี้ (เช่น 'like', 'love',
  // 'haha', 'wow', 'sad', 'angry', 'dislike') หรือ null ถ้ายังไม่เคยกด
  // ไม่ได้มาจากคอลัมน์ไหนในตาราง posts โดยตรง แต่คำนวณเพิ่มใน
  // PostRepository หลังเทียบกับตาราง reactions อีกที (ดูที่ fetchFeed())
  final String? myReaction;

  const Post({
    required this.id,
    required this.authorId,
    required this.authorDisplayName,
    required this.groupId,
    required this.type,
    required this.visibility,
    required this.content,
    required this.mediaUrls,
    required this.likeCount,
    required this.commentCount,
    required this.createdAt,
    this.myReaction,
    this.authorAvatarUrl,
  });

  /// สร้าง Post ใหม่จากของเดิม เปลี่ยนแค่ myReaction — ใช้ตอน PostRepository
  /// คำนวณเสร็จแล้วว่าโพสต์นี้ user กด reaction อะไรไว้ (หรือยังไม่ได้กด)
  Post copyWith({String? myReaction}) {
    return Post(
      id: id,
      authorId: authorId,
      authorDisplayName: authorDisplayName,
      authorAvatarUrl: authorAvatarUrl,
      groupId: groupId,
      type: type,
      visibility: visibility,
      content: content,
      mediaUrls: mediaUrls,
      likeCount: likeCount,
      commentCount: commentCount,
      createdAt: createdAt,
      myReaction: myReaction,
    );
  }

  /// แปลง Map ที่ได้จาก Supabase (1 แถวของตาราง posts ที่ join profiles มาด้วย)
  /// ให้เป็น Post object
  ///
  /// หมายเหตุเรื่อง join: ตอนยิง query แบบ
  /// .select('*, profiles(display_name)') Supabase จะใส่ข้อมูลโปรไฟล์มาใน
  /// key 'profiles' โดยรูปแบบอาจเป็น Map ตรงๆ (ความสัมพันธ์แบบ 1 ต่อ 1)
  /// หรือ List ที่มี 1 element ก็ได้ขึ้นกับเวอร์ชัน client เลยต้องเช็คทั้ง
  /// สองแบบกันไว้ ไม่ให้แอป crash เพราะข้อมูลหน้าตาไม่ตรงที่คาดไว้
  factory Post.fromJson(Map<String, dynamic> json) {
    final profileData = json['profiles'];
    String? displayName;
    String? avatarUrl;
    if (profileData is Map<String, dynamic>) {
      displayName = profileData['display_name'] as String?;
      avatarUrl = profileData['avatar_url'] as String?;
    } else if (profileData is List && profileData.isNotEmpty) {
      displayName = profileData.first['display_name'] as String?;
      avatarUrl = profileData.first['avatar_url'] as String?;
    }

    return Post(
      id: json['id'] as String,
      authorId: json['author_id'] as String,
      authorDisplayName: displayName,
      authorAvatarUrl: avatarUrl,
      groupId: json['group_id'] as String?,
      type: json['type'] as String? ?? 'text',
      visibility: json['visibility'] as String? ?? 'public',
      content: json['content'] as String?,
      // media_urls เก็บเป็น text[] ใน Postgres ฝั่ง Dart จะได้มาเป็น List
      // dynamic เลยต้อง map แปลงแต่ละตัวให้เป็น String ชัดเจน
      mediaUrls:
          (json['media_urls'] as List?)?.map((e) => e as String).toList() ?? [],
      likeCount: json['like_count'] as int? ?? 0,
      commentCount: json['comment_count'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
