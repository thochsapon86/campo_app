// วางไฟล์นี้ที่: lib/features/post/application/post_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/post_model.dart';
import '../data/post_repository.dart';
import '../data/reaction_model.dart';

/// instance เดียวของ PostRepository ให้ทุกหน้าจอใช้ร่วมกัน
final postRepositoryProvider = Provider<PostRepository>(
  (ref) => PostRepository(),
);

/// โพสต์ทั้งหมดของผู้ใช้คนหนึ่ง สำหรับหน้าโปรไฟล์
/// watch feedProvider ไว้เหมือน postDetailProvider: กด reaction/แก้/ลบ/โพสต์ใหม่
/// (ซึ่ง invalidate feedProvider อยู่แล้ว) แล้วรายการในโปรไฟล์โหลดใหม่ตามเอง
final userPostsProvider = FutureProvider.autoDispose.family<List<Post>, String>(
  (ref, userId) {
    ref.watch(feedProvider);
    return ref.watch(postRepositoryProvider).fetchPostsByAuthor(userId);
  },
);

/// โพสต์เดียวตาม id สำหรับหน้า PostDetailScreen
/// watch feedProvider ไว้ด้วย: เมื่อมีการกด reaction/แก้/ลบ (ซึ่งทุกที่จะ
/// invalidate feedProvider อยู่แล้ว) provider นี้จะโหลดใหม่ตามอัตโนมัติ
/// หน้ารายละเอียดจึงอัปเดตโดยไม่ต้องแก้ PostCard เลย
final postDetailProvider = FutureProvider.autoDispose.family<Post?, String>((
  ref,
  postId,
) {
  ref.watch(feedProvider);
  return ref.watch(postRepositoryProvider).fetchPost(postId);
});

/// รายชื่อคนที่กด reaction โพสต์หนึ่งๆ — .family รับ postId เป็นพารามิเตอร์
/// autoDispose ทำให้เปิด sheet ทีไรได้ข้อมูลสดใหม่ทุกครั้ง
final postReactionsProvider = FutureProvider.autoDispose
    .family<List<ReactionEntry>, String>((ref, postId) {
      return ref.watch(postRepositoryProvider).fetchReactions(postId);
    });

/// ดึงรายการโพสต์ของฟีดหลักมาแสดง
///
/// ใช้ FutureProvider.autoDispose แทน StateNotifier เพราะฟีดเป็นแค่
/// "ข้อมูลที่โหลดมาแสดง" ไม่มี state ซับซ้อนแบบฟอร์ม login/register ที่ต้อง
/// เก็บ error/loading เอง — Riverpod จัดการ loading/error ให้อัตโนมัติผ่าน
/// AsyncValue อยู่แล้วเวลาใช้ ref.watch(feedProvider) ในหน้าจอ
///
/// autoDispose ทำให้ provider นี้ถูกทิ้งเมื่อไม่มีหน้าจอไหนใช้งานอยู่แล้ว
/// (เช่น ออกจากหน้าฟีดไปนาน) พอกลับมาใหม่จะโหลดข้อมูลสดอีกครั้งเสมอ แทนที่
/// จะค้างข้อมูลเก่าไว้ตลอดอายุแอป
final feedProvider = FutureProvider.autoDispose<List<Post>>((ref) async {
  final repository = ref.watch(postRepositoryProvider);
  return repository.fetchFeed();
});
