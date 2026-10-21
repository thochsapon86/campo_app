// วางไฟล์นี้ที่: lib/features/profile/data/profile_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_model.dart';

/// ชั้นข้อมูลของระบบผู้ใช้: โปรไฟล์, ติดตาม/เลิกติดตาม, ค้นหาผู้ใช้, แก้ไขโปรไฟล์
class ProfileRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String get _myId => _client.auth.currentUser!.id;

  /// ดึงโปรไฟล์ตาม id (null = ไม่พบ)
  Future<Profile?> fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  /// เราติดตามคนนี้อยู่ไหม — ถ้ามีแถว (follower=เรา, following=เขา) แปลว่าติดตามอยู่
  Future<bool> isFollowing(String userId) async {
    final row = await _client
        .from('follows')
        .select('follower_id')
        .eq('follower_id', _myId)
        .eq('following_id', userId)
        .maybeSingle();
    return row != null;
  }

  /// ติดตาม — ตัวนับ follower/following และแจ้งเตือน ทำโดย trigger ใน DB เอง
  Future<void> follow(String userId) async {
    await _client.from('follows').insert({
      'follower_id': _myId,
      'following_id': userId,
    });
  }

  Future<void> unfollow(String userId) async {
    await _client
        .from('follows')
        .delete()
        .eq('follower_id', _myId)
        .eq('following_id', userId);
  }

  /// สถานะแอดเพื่อน: none, pending_sent, pending_received หรือ friends
  Future<String> friendStatus(String userId) async {
    final sent = await _client
        .from('friend_requests')
        .select('status')
        .eq('requester_id', _myId)
        .eq('recipient_id', userId)
        .maybeSingle();
    if (sent != null) {
      return sent['status'] == 'accepted' ? 'friends' : 'pending_sent';
    }

    final received = await _client
        .from('friend_requests')
        .select('status')
        .eq('requester_id', userId)
        .eq('recipient_id', _myId)
        .maybeSingle();
    if (received != null) {
      return received['status'] == 'accepted' ? 'friends' : 'pending_received';
    }
    return 'none';
  }

  Future<void> sendFriendRequest(String userId) async {
    await _client.from('friend_requests').upsert({
      'requester_id': _myId,
      'recipient_id': userId,
      'status': 'pending',
    }, onConflict: 'requester_id,recipient_id');
  }

  Future<void> acceptFriendRequest(String userId) async {
    await _client
        .from('friend_requests')
        .update({'status': 'accepted'})
        .eq('requester_id', userId)
        .eq('recipient_id', _myId);
  }

  Future<void> removeFriend(String userId) async {
    await _client
        .from('friend_requests')
        .delete()
        .or(
          'and(requester_id.eq.$_myId,recipient_id.eq.$userId),'
          'and(requester_id.eq.$userId,recipient_id.eq.$_myId)',
        );
  }

  Future<List<FriendRequest>> fetchIncomingFriendRequests() async {
    final rows = await _client
        .from('friend_requests')
        .select(
          'id, requester_id, created_at, requester_profile:profiles!friend_requests_requester_id_fkey(*)',
        )
        .eq('recipient_id', _myId)
        .eq('status', 'pending')
        .order('created_at', ascending: false);
    return rows.map((row) => FriendRequest.fromJson(row)).toList();
  }

  /// แก้ไขโปรไฟล์ตัวเอง (RLS profiles_update_own กันไว้ว่าแก้ได้เฉพาะแถวตัวเอง)
  /// ถ้า username ซ้ำกับคนอื่น Postgres จะโยน error code 23505 ให้หน้าจอจับเอง
  Future<void> updateProfile({
    required String displayName,
    String? username, // null = ไม่เปลี่ยน username (ไม่ใส่คีย์ลงใน update เลย)
    String? bio,
    String? faculty,
    String? department,
    String? avatarUrl, // null = ไม่เปลี่ยนรูป (ไม่ใส่คีย์ลงใน update เลย)
  }) async {
    await _client
        .from('profiles')
        .update({
          'display_name': displayName,
          if (username != null) 'username': username,
          'bio': bio,
          'faculty': faculty,
          'department': department,
          if (avatarUrl != null) 'avatar_url': avatarUrl,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', _myId);
  }

  /// ค้นหาผู้ใช้จากชื่อที่แสดงหรือ username (รวมตัวเองด้วย — ให้เปิดดูโปรไฟล์ตัวเองได้)
  Future<List<Profile>> searchProfiles(String query) async {
    // ตัดอักขระพิเศษของตัวกรอง PostgREST ออก กัน input ไปแทรกเงื่อนไข .or()
    final q = query.replaceAll(RegExp(r'[,()%*]'), '').trim();
    if (q.isEmpty) return [];
    final rows = await _client
        .from('profiles')
        .select()
        .or('display_name.ilike.%$q%,username.ilike.%$q%')
        .limit(30);
    return rows.map(Profile.fromJson).toList();
  }

  /// รายชื่อคนที่ติดตาม userId (followers)
  /// ระบุชื่อ FK ชัดเจน เพราะ follows มี FK ไป profiles 2 เส้น (follower/following)
  Future<List<Profile>> fetchFollowers(String userId) async {
    final rows = await _client
        .from('follows')
        .select('profiles!follows_follower_id_fkey(*)')
        .eq('following_id', userId)
        .order('created_at', ascending: false);
    return _profilesFrom(rows);
  }

  /// รายชื่อคนที่ userId ติดตามอยู่ (following)
  Future<List<Profile>> fetchFollowing(String userId) async {
    final rows = await _client
        .from('follows')
        .select('profiles!follows_following_id_fkey(*)')
        .eq('follower_id', userId)
        .order('created_at', ascending: false);
    return _profilesFrom(rows);
  }

  /// แกะโปรไฟล์ที่ join มาในคีย์ 'profiles' (อาจเป็น Map หรือ List) ออกเป็นรายการ
  List<Profile> _profilesFrom(List<dynamic> rows) {
    final result = <Profile>[];
    for (final row in rows) {
      final p = (row as Map<String, dynamic>)['profiles'];
      final map = p is List ? (p.isEmpty ? null : p.first) : p;
      if (map is Map<String, dynamic>) result.add(Profile.fromJson(map));
    }
    return result;
  }
}
