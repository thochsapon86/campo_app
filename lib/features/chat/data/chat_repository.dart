// วางไฟล์นี้ที่: lib/features/chat/data/chat_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_models.dart';

/// ชั้นข้อมูลของแชท: คุยกับ Supabase ทั้งหมดอยู่ที่นี่ ไม่ให้หน้าจอยิง query เอง
class ChatRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String get _myId => _client.auth.currentUser!.id;

  /// ดึงรายการห้องแชทของฉัน ผ่านฟังก์ชัน SQL get_my_conversations
  /// (ฟังก์ชันรวมชื่ออีกฝ่าย + ข้อความล่าสุด + สถานะยังไม่อ่านไว้ในรอบเดียว)
  Future<List<ChatConversation>> fetchConversations() async {
    final rows = await _client.rpc('get_my_conversations') as List<dynamic>;
    return rows
        .map((e) => ChatConversation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// ชื่อเล่นที่เราตั้งให้อีกฝ่ายในห้องนี้ (null = ยังไม่ตั้ง)
  Future<String?> fetchNickname(String conversationId) async {
    final row = await _client
        .from('conversation_participants')
        .select('partner_nickname')
        .eq('conversation_id', conversationId)
        .eq('user_id', _myId)
        .maybeSingle();
    return row?['partner_nickname'] as String?;
  }

  /// เวลาอ่านล่าสุดของอีกฝ่าย ใช้ตัดสินว่าข้อความที่เราส่งไปถูกอ่านแล้วหรือยัง
  Future<DateTime?> fetchOtherParticipantLastReadAt(
    String conversationId,
  ) async {
    final timestamp = await _client.rpc(
      'get_peer_last_read_at',
      params: {'p_conversation_id': conversationId},
    );
    if (timestamp == null) return null;
    if (timestamp is! String) {
      throw const FormatException('เวลาที่อ่านแชทมีรูปแบบไม่ถูกต้อง');
    }
    return DateTime.parse(timestamp).toLocal();
  }

  /// ตั้ง/ล้างชื่อเล่น (ส่ง null หรือข้อความว่าง = ล้าง) แก้ได้เฉพาะแถวของเราเอง
  /// (RLS participants_update_own) และชื่อเล่นเห็นเฉพาะเรา อีกฝ่ายไม่เห็น
  Future<void> setNickname(String conversationId, String? nickname) async {
    final n = nickname?.trim();
    await _client
        .from('conversation_participants')
        .update({'partner_nickname': (n == null || n.isEmpty) ? null : n})
        .eq('conversation_id', conversationId)
        .eq('user_id', _myId);
  }

  /// เปิดห้องกับอีกฝ่าย ถ้าไม่เคยคุยกันจะสร้างห้องใหม่ให้ แล้วคืน id ห้อง
  /// สร้างผ่าน RPC เท่านั้น เพราะตารางห้อง/สมาชิกไม่มี insert policy ให้ client
  Future<String> getOrCreateConversation(String otherUserId) async {
    final id = await _client.rpc(
      'get_or_create_conversation',
      params: {'other_user_id': otherUserId},
    );
    return id as String;
  }

  /// สตรีมข้อความของห้อง — Supabase Realtime จะส่งรายการใหม่ให้ทุกครั้งที่
  /// มีข้อความเข้า/เปลี่ยน ทำให้ข้อความเด้งขึ้นทันทีโดยไม่ต้อง refresh
  /// (ต้องเปิด Realtime ให้ตาราง messages แล้ว ซึ่ง migration ทำให้)
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromJson).toList());
  }

  /// ส่งข้อความตัวอักษร — RLS ตรวจให้ว่า sender_id ต้องเป็นเราและเป็นสมาชิกห้อง
  Future<void> sendMessage({
    required String conversationId,
    required String content,
  }) async {
    await _client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': _myId,
      'type': 'text',
      'content': content,
    });
  }

  /// บันทึกว่า "อ่านถึงตอนนี้แล้ว" เพื่อให้จุดยังไม่อ่านในรายการแชทหายไป
  Future<void> markAsRead(String conversationId) async {
    await _client
        .from('conversation_participants')
        .update({'last_read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .eq('user_id', _myId);
  }

  /// ค้นหาผู้ใช้จากชื่อที่แสดงหรือ username (ไม่รวมตัวเอง) ไว้เริ่มแชทใหม่
  Future<List<ChatUser>> searchUsers(String query) async {
    // ตัดอักขระพิเศษของตัวกรอง PostgREST (, ( ) % *) ออก
    // กัน input ผู้ใช้ไปแทรกเงื่อนไข .or() ที่เราไม่ได้ตั้งใจ
    final q = query.replaceAll(RegExp(r'[,()%*]'), '').trim();
    if (q.isEmpty) return [];

    final rows = await _client
        .from('profiles')
        .select('id, display_name, username, avatar_url')
        .or('display_name.ilike.%$q%,username.ilike.%$q%')
        .neq('id', _myId)
        .limit(20);
    return rows.map(ChatUser.fromJson).toList();
  }
}
