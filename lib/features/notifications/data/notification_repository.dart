// วางไฟล์นี้ที่: lib/features/notifications/data/notification_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'notification_model.dart';

/// ชั้นข้อมูลแจ้งเตือน — อ่าน/ทำเครื่องหมายอ่าน/ลบ (การ "สร้าง" ทำโดย trigger ใน DB)
class NotificationRepository {
  final SupabaseClient _client = Supabase.instance.client;

  String get _myId => _client.auth.currentUser!.id;

  /// ดึงแจ้งเตือนล่าสุด 50 รายการ พร้อมชื่อผู้กระทำ
  /// ระบุชื่อ FK ชัดเจนเพราะ notifications มี FK ไป profiles 2 เส้น (user_id, actor_id)
  Future<List<AppNotification>> fetchNotifications() async {
    final rows = await _client
        .from('notifications')
        .select('*, profiles!notifications_actor_id_fkey(display_name)')
        .eq('user_id', _myId)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(AppNotification.fromJson).toList();
  }

  /// สตรีมจำนวนแจ้งเตือนที่ยังไม่อ่าน (Realtime) ใช้ทำป้ายตัวเลขบนแท็บ
  /// และใช้เป็นสัญญาณให้หน้ารายการโหลดใหม่เมื่อมีแจ้งเตือนเข้า
  Stream<int> watchUnreadCount() {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _myId)
        .map((rows) => rows.where((r) => r['is_read'] == false).length);
  }

  Future<void> markAsRead(String id) async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
  }

  Future<void> markAllAsRead() async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _myId)
        .eq('is_read', false);
  }

  Future<void> delete(String id) async {
    await _client.from('notifications').delete().eq('id', id);
  }

  /// ลบแจ้งเตือนทั้งหมดของตัวเอง — RLS (notifications_delete_own) กันไว้อยู่แล้ว
  /// ว่าลบได้เฉพาะแถวที่ user_id เป็นเรา แต่ใส่ .eq('user_id') ซ้ำให้ชัดเจนด้วย
  Future<void> deleteAll() async {
    await _client.from('notifications').delete().eq('user_id', _myId);
  }
}
