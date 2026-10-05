// วางไฟล์นี้ที่: lib/features/post/data/comment_model.dart

/// โมเดลแทนคอมเมนต์ 1 ข้อความ เหมือนกับที่ post_model.dart ทำไว้กับโพสต์
class Comment {
  final String id;
  final String postId;
  final String authorId;
  final String? authorDisplayName; // มาจากตาราง profiles ที่ join มาด้วย
  final String content;
  final DateTime createdAt;

  const Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorDisplayName,
    required this.content,
    required this.createdAt,
  });

  /// แปลง Map ที่ได้จาก Supabase ให้เป็น Comment object
  /// (รูปแบบการ join เดียวกับที่ Post.fromJson ใช้กับตาราง profiles)
  factory Comment.fromJson(Map<String, dynamic> json) {
    final profileData = json['profiles'];
    String? displayName;
    if (profileData is Map<String, dynamic>) {
      displayName = profileData['display_name'] as String?;
    } else if (profileData is List && profileData.isNotEmpty) {
      displayName = profileData.first['display_name'] as String?;
    }

    return Comment(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      authorId: json['author_id'] as String,
      authorDisplayName: displayName,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
