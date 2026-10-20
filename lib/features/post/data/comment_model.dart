// วางไฟล์นี้ที่: lib/features/post/data/comment_model.dart

/// โมเดลแทนคอมเมนต์ 1 ข้อความ เหมือนกับที่ post_model.dart ทำไว้กับโพสต์
class Comment {
  final String id;
  final String postId;
  final String authorId;
  final String? authorDisplayName; // มาจากตาราง profiles ที่ join มาด้วย
  final String?
  authorAvatarUrl; // รูปโปรไฟล์ผู้คอมเมนต์ (null = ใช้ตัวอักษรแทน)
  final String content;
  final DateTime createdAt;

  /// คอมเมนต์ที่มีเฉพาะลิงก์ GIF จาก GIPHY จะแสดงเป็นภาพเคลื่อนไหว
  /// ข้อความคอมเมนต์เดิมยังคงเป็นข้อความตามปกติ
  String? get gifUrl {
    final uri = Uri.tryParse(content);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.host.endsWith('.giphy.com') ||
        !uri.path.toLowerCase().endsWith('.gif')) {
      return null;
    }
    return content;
  }

  const Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.authorDisplayName,
    this.authorAvatarUrl,
    required this.content,
    required this.createdAt,
  });

  /// แปลง Map ที่ได้จาก Supabase ให้เป็น Comment object
  /// (รูปแบบการ join เดียวกับที่ Post.fromJson ใช้กับตาราง profiles)
  factory Comment.fromJson(Map<String, dynamic> json) {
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

    return Comment(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      authorId: json['author_id'] as String,
      authorDisplayName: displayName,
      authorAvatarUrl: avatarUrl,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
