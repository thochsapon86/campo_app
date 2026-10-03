// วางไฟล์นี้ที่: lib/features/post/application/post_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/post_model.dart';
import '../data/post_repository.dart';

/// instance เดียวของ PostRepository ให้ทุกหน้าจอใช้ร่วมกัน
final postRepositoryProvider = Provider<PostRepository>(
  (ref) => PostRepository(),
);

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
