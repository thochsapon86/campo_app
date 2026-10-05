// วางไฟล์นี้ที่: lib/features/post/data/post_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'comment_model.dart';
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
    final posts = (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();

    // เช็คว่าโพสต์ไหนบ้างที่ user ปัจจุบัน like ไว้แล้ว เพื่อให้หน้าฟีด
    // โชว์หัวใจทึบ/กลวงได้ถูกต้องตั้งแต่โหลดครั้งแรก ไม่ต้องรอกดถึงจะรู้
    final likedIds = await _fetchLikedPostIds(posts.map((p) => p.id).toList());
    return posts
        .map((p) => p.copyWith(isLiked: likedIds.contains(p.id)))
        .toList();
  }

  /// ดึง id ของโพสต์ทั้งหมดที่ user ปัจจุบัน like ไว้แล้ว จาก postIds ที่ส่ง
  /// เข้ามา (เฉพาะโพสต์ที่กำลังจะแสดงในฟีดรอบนี้ ไม่ดึงทั้งหมดที่เคย like
  /// มาตลอดชีวิต เพื่อไม่ให้ query หนักเกินจำเป็น)
  Future<Set<String>> _fetchLikedPostIds(List<String> postIds) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || postIds.isEmpty) return {};

    final response = await _client
        .from('reactions')
        .select('post_id')
        .eq('user_id', userId)
        .eq('type', 'like')
        .inFilter('post_id', postIds);

    return (response as List).map((row) => row['post_id'] as String).toSet();
  }

  /// กด/ยกเลิก like โพสต์ 1 โพสต์
  ///
  /// ส่ง currentlyLiked เข้ามาบอกสถานะปัจจุบัน แทนที่จะให้ฟังก์ชันนี้ไป
  /// เช็คเองว่า like อยู่หรือเปล่า เพราะ UI (feed_screen.dart) รู้สถานะ
  /// นี้อยู่แล้วจาก post.isLiked ไม่ต้องยิง query เช็คซ้ำให้เสียเวลา
  ///
  /// ไม่ต้องอัปเดต like_count เองในนี้ เพราะมี trigger
  /// trg_reactions_like_count ที่ตั้งไว้ใน schema คอยอัปเดตให้อัตโนมัติ
  /// ทุกครั้งที่มีการ insert/delete แถวใน reactions อยู่แล้ว
  Future<void> toggleLike({
    required String postId,
    required bool currentlyLiked,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    if (currentlyLiked) {
      // เคย like ไว้แล้ว -> กดอีกทีคือ "เลิก like" -> ลบแถวเดิมออก
      await _client.from('reactions').delete().match({
        'user_id': userId,
        'post_id': postId,
      });
    } else {
      // ยังไม่เคย like -> กดครั้งนี้คือ "like" -> เพิ่มแถวใหม่
      await _client.from('reactions').insert({
        'user_id': userId,
        'post_id': postId,
        'type': 'like',
      });
    }
  }

  /// แก้ไขเนื้อหาโพสต์ของตัวเอง
  ///
  /// ไม่ต้องเช็ค "เป็นเจ้าของโพสต์ไหม" ในโค้ด Dart เองเลย เพราะ RLS policy
  /// "posts_update_own" (auth.uid() = author_id) ที่ตั้งไว้ใน schema จะ
  /// ปฏิเสธการ update ให้อัตโนมัติถ้าไม่ใช่เจ้าของโพสต์จริง — ถ้า UI มี
  /// บั๊กปล่อยให้กดแก้ไขโพสต์คนอื่นได้ Supabase ก็จะบล็อกไว้อยู่ดี
  Future<void> updatePost({
    required String postId,
    required String content,
  }) async {
    await _client
        .from('posts')
        .update({
          'content': content,
          // is_edited ใช้โชว์ป้าย "แก้ไขแล้ว" บนโพสต์ได้ในอนาคต
          'is_edited': true,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', postId);
  }

  /// ลบโพสต์ของตัวเอง — เช่นเดียวกับ update, RLS policy "posts_delete_own"
  /// เป็นตัวป้องกันหลักไม่ให้ลบโพสต์ของคนอื่นได้
  Future<void> deletePost(String postId) async {
    await _client.from('posts').delete().eq('id', postId);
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

  /// ดึง comment ทั้งหมดของโพสต์หนึ่ง เรียงจากเก่าไปใหม่ (เหมือนแชท
  /// ข้อความแรกอยู่บนสุด ข้อความล่าสุดอยู่ล่างสุด อ่านง่ายตามลำดับเวลา)
  ///
  /// ต้องระบุชื่อ foreign key ตรงๆ (comments_author_id_fkey) เหมือนตอน
  /// fetchFeed() เพราะ comments เชื่อมกับ profiles ได้ 2 ทางเช่นกัน:
  /// ทางตรงผ่าน comments.author_id และทางอ้อมผ่านตาราง reactions
  /// (reactions.comment_id + reactions.user_id) ถ้าไม่ระบุจะเจอ
  /// PostgrestException แบบเดียวกับที่เจอตอนทำฟีด
  Future<List<Comment>> fetchComments(String postId) async {
    final response = await _client
        .from('comments')
        .select('*, profiles!comments_author_id_fkey(display_name)')
        .eq('post_id', postId)
        .order('created_at', ascending: true);

    return (response as List)
        .map((row) => Comment.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// เพิ่มคอมเมนต์ใหม่ในโพสต์
  /// ไม่ต้องอัปเดต comment_count เอง เพราะมี trigger trg_comments_count
  /// คอยอัปเดตให้อัตโนมัติทุกครั้งที่ insert/delete แถวใน comments อยู่แล้ว
  Future<void> addComment({
    required String postId,
    required String content,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    await _client.from('comments').insert({
      'post_id': postId,
      'author_id': userId,
      'content': content,
    });
  }
}
