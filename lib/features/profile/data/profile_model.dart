// วางไฟล์นี้ที่: lib/features/profile/data/profile_model.dart

/// โปรไฟล์ผู้ใช้ 1 คน (แถวของตาราง profiles)
class Profile {
  final String id;
  final String username;
  final String displayName;
  final String?
  avatarUrl; // public URL รูปโปรไฟล์ใน Storage (null = ยังไม่ตั้งรูป)
  final String? bio;
  final String? faculty; // คณะ
  final String? department; // สาขา/ภาควิชา
  final String role; // student / teacher / staff / admin
  final bool isVerified; // badge ยืนยันตัวตน (เช่น อาจารย์)
  final int followerCount;
  final int followingCount;

  const Profile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.isVerified,
    required this.followerCount,
    required this.followingCount,
    this.avatarUrl,
    this.bio,
    this.faculty,
    this.department,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      username: (json['username'] as String?) ?? '',
      displayName: (json['display_name'] as String?) ?? 'ผู้ใช้',
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      faculty: json['faculty'] as String?,
      department: json['department'] as String?,
      role: (json['role'] as String?) ?? 'student',
      isVerified: (json['is_verified'] as bool?) ?? false,
      followerCount: (json['follower_count'] as int?) ?? 0,
      followingCount: (json['following_count'] as int?) ?? 0,
    );
  }

  /// ชื่อบทบาทภาษาไทยไว้โชว์เป็นป้ายใต้ชื่อ
  String get roleLabel {
    switch (role) {
      case 'teacher':
        return 'อาจารย์';
      case 'staff':
        return 'บุคลากร';
      case 'admin':
        return 'ผู้ดูแลระบบ';
      default:
        return 'นักศึกษา';
    }
  }
}

class FriendRequest {
  final String id;
  final String requesterId;
  final DateTime createdAt;
  final Profile requester;

  const FriendRequest({
    required this.id,
    required this.requesterId,
    required this.createdAt,
    required this.requester,
  });

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    final profileJson = json['requester_profile'] as Map<String, dynamic>;
    return FriendRequest(
      id: json['id'] as String,
      requesterId: json['requester_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      requester: Profile.fromJson(profileJson),
    );
  }
}
