// วางไฟล์นี้ที่: lib/features/post/data/post_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'comment_model.dart';
import 'post_model.dart';
import 'reaction_model.dart';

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
        .select('*, profiles!posts_author_id_fkey(display_name, avatar_url)')
        .filter('group_id', 'is', null)
        .order('created_at', ascending: false);

    // response ที่ได้เป็น List<dynamic> ของแต่ละแถว ต้อง cast แล้วแปลง
    // ผ่าน Post.fromJson ทีละแถวให้เป็น List<Post> ที่ type-safe
    final posts = (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();

    // เช็คว่าโพสต์ไหนบ้างที่ user ปัจจุบันเคยกด reaction ไว้ และกดแบบไหน
    // เพื่อให้หน้าฟีดโชว์ไอคอนถูกต้องตั้งแต่โหลดครั้งแรก ไม่ต้องรอกดถึงจะรู้
    final myReactions = await _fetchMyReactions(
      posts.map((p) => p.id).toList(),
    );
    final visible = await _filterVisiblePosts(posts);
    return visible
        .map((p) => p.copyWith(myReaction: myReactions[p.id]))
        .toList();
  }

  /// กรองโพสต์ตามระดับการมองเห็นของเจ้าของโพสต์และรายการที่ติดตาม
  Future<List<Post>> _filterVisiblePosts(List<Post> posts) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return posts.where((post) => post.visibility == 'public').toList();
    }

    final sentFriendRows = await _client
        .from('friend_requests')
        .select('recipient_id')
        .eq('requester_id', userId)
        .eq('status', 'accepted');
    final receivedFriendRows = await _client
        .from('friend_requests')
        .select('requester_id')
        .eq('recipient_id', userId)
        .eq('status', 'accepted');
    final friendIds = <String>{
      userId,
      for (final row in sentFriendRows as List) row['recipient_id'] as String,
      for (final row in receivedFriendRows as List)
        row['requester_id'] as String,
    };

    return posts.where((post) {
      if (post.visibility == 'private') return post.authorId == userId;
      if (post.visibility == 'friends') {
        return friendIds.contains(post.authorId);
      }
      return true;
    }).toList();
  }

  /// ดึง reaction ของ user ปัจจุบันสำหรับแต่ละโพสต์ใน postIds ที่ส่งเข้ามา
  /// คืนค่าเป็น Map<postId, reactionType> (มีเฉพาะโพสต์ที่เคยกดไว้เท่านั้น
  /// โพสต์ไหนไม่อยู่ใน map แปลว่ายังไม่เคยกด)
  Future<Map<String, String>> _fetchMyReactions(List<String> postIds) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null || postIds.isEmpty) return {};

    final response = await _client
        .from('reactions')
        .select('post_id, type')
        .eq('user_id', userId)
        .inFilter('post_id', postIds);

    return {
      for (final row in response as List)
        row['post_id'] as String: row['type'] as String,
    };
  }

  /// ดึงโพสต์ทั้งหมดของผู้ใช้คนหนึ่ง (เฉพาะโพสต์ในฟีดหลัก ไม่รวมโพสต์ในกลุ่ม)
  /// ใหม่สุดก่อน — ใช้ในหน้าโปรไฟล์ พร้อมสถานะ reaction ของเราบนแต่ละโพสต์
  Future<List<Post>> fetchPostsByAuthor(String userId) async {
    final response = await _client
        .from('posts')
        .select('*, profiles!posts_author_id_fkey(display_name, avatar_url)')
        .eq('author_id', userId)
        .filter('group_id', 'is', null)
        .order('created_at', ascending: false);

    final posts = (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();
    final mine = await _fetchMyReactions(posts.map((p) => p.id).toList());
    final visible = await _filterVisiblePosts(posts);
    return visible.map((p) => p.copyWith(myReaction: mine[p.id])).toList();
  }

  /// ดึงโพสต์ทั้งหมดในกลุ่มหนึ่ง (ใหม่สุดก่อน) พร้อมสถานะ reaction ของเรา
  /// ใช้ในหน้ากลุ่ม — ฟีดหลักไม่แสดงโพสต์เหล่านี้ เพราะ fetchFeed กรอง
  /// group_id is null ไว้
  Future<List<Post>> fetchGroupPosts(String groupId) async {
    final response = await _client
        .from('posts')
        .select('*, profiles!posts_author_id_fkey(display_name, avatar_url)')
        .eq('group_id', groupId)
        .order('created_at', ascending: false);

    final posts = (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();
    final mine = await _fetchMyReactions(posts.map((p) => p.id).toList());
    final visible = await _filterVisiblePosts(posts);
    return visible.map((p) => p.copyWith(myReaction: mine[p.id])).toList();
  }

  Future<List<Post>> searchPostsByHashtag(String query) async {
    final tag = query.trim().replaceFirst(RegExp(r'^#'), '');
    if (tag.isEmpty) return [];

    final response = await _client
        .from('posts')
        .select('*, profiles!posts_author_id_fkey(display_name, avatar_url)')
        .ilike('content', '%#$tag%')
        .order('created_at', ascending: false)
        .limit(50);
    final posts = (response as List)
        .map((row) => Post.fromJson(row as Map<String, dynamic>))
        .toList();
    final mine = await _fetchMyReactions(posts.map((p) => p.id).toList());
    final visible = await _filterVisiblePosts(posts);
    return visible.map((p) => p.copyWith(myReaction: mine[p.id])).toList();
  }

  /// ดึงโพสต์เดียวตาม id (ใช้ในหน้ารายละเอียดโพสต์ที่เปิดจากแจ้งเตือน)
  /// คืน null ถ้าไม่พบ เช่น โพสต์ถูกลบไปแล้ว
  Future<Post?> fetchPost(String postId) async {
    final row = await _client
        .from('posts')
        .select('*, profiles!posts_author_id_fkey(display_name, avatar_url)')
        .eq('id', postId)
        .maybeSingle();
    if (row == null) return null;

    final post = Post.fromJson(row);
    final visible = await _filterVisiblePosts([post]);
    if (visible.isEmpty) return null;
    // ดึง reaction ของเราบนโพสต์นี้ด้วย ปุ่มจะได้โชว์สถานะถูกต้อง
    final mine = await _fetchMyReactions([post.id]);
    return post.copyWith(myReaction: mine[post.id]);
  }

  /// ดึงรายชื่อทุกคนที่กด reaction โพสต์นี้ (ใหม่สุดก่อน) ไว้โชว์ใน reactions_sheet
  /// RLS policy reactions_select_all อนุญาตให้ทุกคนอ่านอยู่แล้ว จึงไม่ต้องแก้ SQL
  Future<List<ReactionEntry>> fetchReactions(String postId) async {
    final response = await _client
        .from('reactions')
        .select(
          'type, created_at, profiles!reactions_user_id_fkey(display_name)',
        )
        .eq('post_id', postId)
        .order('created_at', ascending: false);
    return (response as List)
        .map((row) => ReactionEntry.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// ตั้งค่า reaction ของ user ปัจจุบันกับโพสต์นี้เป็นชนิดที่ระบุ
  /// (เช่น 'like', 'love', 'haha', 'wow', 'sad', 'angry', 'dislike')
  ///
  /// 1 คนมีได้แค่ 1 reaction ต่อ 1 โพสต์เท่านั้น (unique constraint
  /// user_id+post_id ในตาราง reactions) ฟังก์ชันนี้เลยต้องลบของเดิมออก
  /// ก่อนเสมอ (ถ้ามี) แล้วค่อย insert แถวใหม่ แทนที่จะ insert ซ้อนตรงๆ
  /// ซึ่งจะชน unique constraint ทันที
  ///
  /// ไม่ต้องอัปเดต like_count เองในนี้ เพราะมี trigger
  /// trg_reactions_like_count คอยอัปเดตให้อัตโนมัติทุกครั้งที่ insert/delete
  /// แถวใน reactions อยู่แล้ว (นับรวมทุก type ไม่ใช่แค่ 'like' — column
  /// like_count จึงทำหน้าที่เป็น "จำนวน reaction รวมทุกแบบ" ของโพสต์นั้น)
  Future<void> setReaction({
    required String postId,
    required String type,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    await _client.from('reactions').delete().match({
      'user_id': userId,
      'post_id': postId,
    });
    await _client.from('reactions').insert({
      'user_id': userId,
      'post_id': postId,
      'type': type,
    });
  }

  /// ยกเลิก reaction ของ user ปัจจุบันกับโพสต์นี้ทั้งหมด (ไม่เหลือ
  /// reaction ใดๆ เลย) — ใช้ตอนกดที่ reaction ที่เลือกไว้อยู่แล้วซ้ำ
  /// เพื่อ "เอาออก" แทนที่จะเปลี่ยนเป็นชนิดอื่น
  Future<void> removeReaction(String postId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    await _client.from('reactions').delete().match({
      'user_id': userId,
      'post_id': postId,
    });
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
    required String visibility,
  }) async {
    await _client
        .from('posts')
        .update({
          'content': content,
          'visibility': visibility,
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

  /// สร้างโพสต์ใหม่ในฟีดหลัก ข้อความและ/หรือรูป
  /// imageUrls คือ public URL ที่อัปโหลดขึ้น Storage เสร็จแล้ว (ดู StorageRepository)
  /// มีรูป -> type = 'image' / ไม่มีรูป -> 'text' (ตาม post_type enum)
  ///
  /// groupId: ส่งมาเมื่อโพสต์ในกลุ่ม (null = ฟีดหลัก) — RLS ใน DB ตรวจให้ว่า
  /// ต้องเป็นสมาชิกกลุ่มนั้นจริงถึงจะโพสต์ได้
  Future<void> createPost({
    required String content,
    List<String> imageUrls = const [],
    String? groupId,
    String type = 'image',
    String visibility = 'public',
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }
    await _client.from('posts').insert({
      'author_id': userId,
      'type': imageUrls.isEmpty ? 'text' : type,
      // โพสต์รูปล้วนอาจไม่มีข้อความ เก็บเป็น null แทนสตริงว่าง
      'content': content.isEmpty ? null : content,
      'media_urls': imageUrls,
      'group_id': groupId, // null = ฟีดหลัก
      'visibility': visibility,
    });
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
        .select('*, profiles!comments_author_id_fkey(display_name, avatar_url)')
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

  /// แก้ไขคอมเมนต์ของตัวเอง
  /// เช่นเดียวกับ updatePost — ไม่ต้องเช็คในโค้ดว่าเป็นเจ้าของคอมเมนต์
  /// ไหม เพราะ RLS policy "comments_update_own" (auth.uid() = author_id)
  /// ป้องกันไว้อยู่แล้วที่ฝั่งฐานข้อมูล
  Future<void> updateComment({
    required String commentId,
    required String content,
  }) async {
    await _client
        .from('comments')
        .update({
          'content': content,
          'is_edited': true,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', commentId);
  }

  /// ลบคอมเมนต์ของตัวเอง — RLS policy "comments_delete_own" เป็นตัว
  /// ป้องกันหลักไม่ให้ลบคอมเมนต์ของคนอื่นได้
  Future<void> deleteComment(String commentId) async {
    await _client.from('comments').delete().eq('id', commentId);
  }
}
