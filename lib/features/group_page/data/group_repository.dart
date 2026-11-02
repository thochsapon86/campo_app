// วางไฟล์นี้ที่: lib/features/group_page/data/group_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'group_model.dart';

/// ชั้นข้อมูลของกลุ่ม: ค้นหา/สร้าง/เข้าร่วม/ออก/ลบ/ดูสมาชิก
/// สิทธิ์ทั้งหมดบังคับที่ฝั่งฐานข้อมูลด้วย RLS + trigger อยู่แล้ว
/// (เช่น owner ออกจากกลุ่มตัวเองไม่ได้, โพสต์ในกลุ่มได้เฉพาะสมาชิก)
/// โค้ดตรงนี้จึงไม่ต้องเช็คสิทธิ์ซ้ำ แค่ส่งคำสั่งแล้วให้ DB ตัดสิน
class GroupRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String get _myId => _client.auth.currentUser!.id;

  /// id ของกลุ่มทั้งหมดที่เราเป็นสมาชิก (ใช้เทียบเพื่อรู้ว่ากลุ่มไหนเข้าร่วมแล้ว)
  Future<Set<String>> _myGroupIds() async {
    final rows = await _client
        .from('group_members')
        .select('group_id')
        .eq('user_id', _myId);
    return rows.map((r) => r['group_id'] as String).toSet();
  }

  /// กลุ่มที่เราเป็นสมาชิก เรียงตามเวลาที่เข้าร่วมล่าสุดก่อน
  /// groups(*) = ดึงแถวกลุ่มมาด้วยในครั้งเดียว (join ผ่าน FK group_id)
  Future<List<Group>> fetchMyGroups() async {
    final rows = await _client
        .from('group_members')
        .select('joined_at, groups(*)')
        .eq('user_id', _myId)
        .order('joined_at', ascending: false);
    return rows
        .where((r) => r['groups'] != null)
        .map(
          (r) => Group.fromJson(
            r['groups'] as Map<String, dynamic>,
            isMember: true,
          ),
        )
        .toList();
  }

  /// ค้นหากลุ่มจากชื่อ (query ว่าง = แสดงกลุ่มยอดนิยมตามจำนวนสมาชิก)
  Future<List<Group>> searchGroups(String query) async {
    final q = query.trim();
    var builder = _client.from('groups').select();
    if (q.isNotEmpty) {
      // escape อักขระพิเศษของ LIKE เพื่อให้ค้น "100%" หรือ "a_b" ตรงตัวอักษร
      final safe = q
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      builder = builder.ilike('name', '%$safe%');
    }
    final rows = await builder
        .order('member_count', ascending: false)
        .order('created_at', ascending: false)
        .limit(30);
    final mine = await _myGroupIds();
    return rows
        .map((r) => Group.fromJson(r, isMember: mine.contains(r['id'])))
        .toList();
  }

  /// ข้อมูลกลุ่มเดียว (null = ไม่พบ เช่น ถูกลบไปแล้ว)
  Future<Group?> fetchGroup(String groupId) async {
    final row = await _client
        .from('groups')
        .select()
        .eq('id', groupId)
        .maybeSingle();
    if (row == null) return null;
    final member = await _client
        .from('group_members')
        .select('user_id')
        .eq('group_id', groupId)
        .eq('user_id', _myId)
        .maybeSingle();
    return Group.fromJson(row, isMember: member != null);
  }

  /// สร้างกลุ่มใหม่ — trigger ใน DB จะเพิ่มเราเป็นสมาชิก (owner) ให้เอง
  Future<Group> createGroup({required String name, String? description}) async {
    final desc = description?.trim();
    final row = await _client
        .from('groups')
        .insert({
          'name': name.trim(),
          'description': (desc == null || desc.isEmpty) ? null : desc,
          'owner_id': _myId,
        })
        .select()
        .single();
    return Group.fromJson(row, isMember: true);
  }

  Future<void> updateGroup({
    required String groupId,
    required String name,
    String? description,
  }) async {
    await _client
        .from('groups')
        .update({
          'name': name.trim(),
          'description': description?.trim().isEmpty == true
              ? null
              : description?.trim(),
        })
        .eq('id', groupId);
  }

  Future<void> joinGroup(String groupId) async {
    await _client.from('group_members').insert({
      'group_id': groupId,
      'user_id': _myId,
      'role': 'member',
    });
  }

  Future<void> leaveGroup(String groupId) async {
    await _client
        .from('group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', _myId);
  }

  /// ลบกลุ่ม (เฉพาะ owner ตาม RLS) — โพสต์/สมาชิกในกลุ่มถูกลบตามด้วย cascade
  Future<void> deleteGroup(String groupId) async {
    await _client.from('groups').delete().eq('id', groupId);
  }

  /// สมาชิกทั้งหมด owner มาก่อน (enum member_role เรียง owner < member)
  Future<List<GroupMember>> fetchMembers(String groupId) async {
    final rows = await _client
        .from('group_members')
        .select(
          'user_id, role, profiles!group_members_user_id_fkey(display_name, avatar_url)',
        )
        .eq('group_id', groupId)
        .order('role')
        .order('joined_at');
    return rows.map(GroupMember.fromJson).toList();
  }

  /// owner เตะสมาชิกออกจากกลุ่ม (RLS ไม่ให้เตะตัวเองหรือเตะถ้าไม่ใช่ owner)
  Future<void> removeMember(String groupId, String userId) async {
    await _client
        .from('group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('user_id', userId);
  }
}
