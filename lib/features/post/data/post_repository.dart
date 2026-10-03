// วางไฟล์นี้ที่: lib/features/post/data/post_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'post_model.dart';

/// รวมฟังก์ชันที่คุยกับตาราง posts ของ Supabase ไว้ที่เดียว
/// เหมือนกับแนวทางเดียวกันกับ AuthRepository — หน้าจอไม่ต้องรู้รายละเอียด
/// การเขียน query เอง แค่เรียกฟังก์ชันตรงนี้
class PostRepository {
  final SupabaseClient _client = Supabase.instance.client;

  /// ดึงโพสต์ของ "ฟีดหลัก" เท่านั้น (group_id เป็น null แปลว่าไม่ได้อยู่ใน
  /// กลุ่มวิชาไหน) เรียงจากใหม่ไปเก่าตาม created_at
  ///
  /// .select('*, profiles(display_name)') คือการ join ข้อมูลจากตาราง
  /// profiles มาด้วยในการยิง query ครั้งเดียว (ไม่ต้องวนลูปยิง query แยก
  /// ทีละโพสต์เพื่อเอาชื่อผู้โพสต์ ซึ่งจะช้ามากถ้ามีหลายสิบโพสต์)
  Future<List<Post>> fetchFeed() async {
    // ต้องระบุชื่อ foreign key constraint ตรงๆ ว่า posts_author_id_fkey
    // เพราะ Supabase หาเจอ 2 เส้นทางเชื่อมระหว่าง posts กับ profiles:
    // (1) ทางตรงผ่าน posts.author_id และ (2) ทางอ้อมผ่านตาราง saved_posts
    // (many-to-many) ถ้าไม่ระบุให้ชัด Supabase จะ throw PostgrestException
    // เพราะไม่รู้ว่าจะ join เส้นทางไหน
    final response = await _client
        .from('posts')
        .select('*, profiles!posts_author_id_fkey(display_name)')
        .filter('group_id', 'is', null)
        .order('created_at', ascending: false);

    // response ที่ได้เป็น List<dynamic> ของแต่ละแถว ต้อง cast แล้วแปลง
    // ผ่าน Post.fromJson ทีละแถวให้เป็น List<Post> ที่ type-safe
    return (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// สร้างโพสต์ข้อความใหม่ในฟีดหลัก
  /// (ยังไม่รองรับโพสต์รูปภาพในรอบนี้ — จะเพิ่มทีหลัง)
  Future<void> createTextPost({required String content}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      // ไม่ควรเกิดขึ้นจริงเพราะ AuthGate กันไว้ไม่ให้เข้าหน้านี้ถ้ายังไม่
      // login อยู่แล้ว แต่กันไว้เผื่อ edge case เช่น session หมดอายุกลาง
      // ทางที่ยังไม่ทันถูกเด้งออกไปหน้า Login
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    await _client.from('posts').insert({
      'author_id': userId,
      'type': 'text',
      'content': content,
      // ไม่ใส่ group_id เลย -> เป็น null โดย default -> ไปอยู่ฟีดหลัก
      // ตามที่ schema ออกแบบไว้ (group_id null = โพสต์นอกกลุ่ม)
    });
  }
}
