// วางไฟล์นี้ที่: lib/features/group_page/application/group_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../post/application/post_providers.dart';
import '../../post/data/post_model.dart';
import '../data/group_model.dart';
import '../data/group_repository.dart';

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => GroupRepository(),
);

/// กลุ่มที่ฉันเป็นสมาชิก (แท็บ "กลุ่มวิชา")
final myGroupsProvider = FutureProvider.autoDispose<List<Group>>((ref) {
  return ref.watch(groupRepositoryProvider).fetchMyGroups();
});

/// ผลค้นหากลุ่ม — .family รับข้อความค้นหา (สตริงว่าง = กลุ่มยอดนิยม)
final groupSearchProvider = FutureProvider.autoDispose
    .family<List<Group>, String>((ref, query) {
      return ref.watch(groupRepositoryProvider).searchGroups(query);
    });

/// ข้อมูลกลุ่มเดียว + สถานะสมาชิก
final groupDetailProvider = FutureProvider.autoDispose.family<Group?, String>((
  ref,
  groupId,
) {
  return ref.watch(groupRepositoryProvider).fetchGroup(groupId);
});

/// รายชื่อสมาชิกของกลุ่ม
final groupMembersProvider = FutureProvider.autoDispose
    .family<List<GroupMember>, String>((ref, groupId) {
      return ref.watch(groupRepositoryProvider).fetchMembers(groupId);
    });

/// โพสต์ในกลุ่ม watch feedProvider ไว้เหมือน userPostsProvider:
/// กด reaction/แก้/ลบโพสต์ (ซึ่ง invalidate feedProvider อยู่แล้ว)
/// ฟีดกลุ่มจึงโหลดใหม่ตามเอง โดยไม่ต้องแก้ PostCard
final groupPostsProvider = FutureProvider.autoDispose
    .family<List<Post>, String>((ref, groupId) {
      ref.watch(feedProvider);
      return ref.watch(postRepositoryProvider).fetchGroupPosts(groupId);
    });
