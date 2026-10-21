// วางไฟล์นี้ที่: lib/features/profile/application/profile_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/profile_model.dart';
import '../data/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(),
);

/// โปรไฟล์ของผู้ใช้ตาม id — .family รับ userId, autoDispose ให้ข้อมูลสดทุกครั้งที่เปิด
final profileProvider = FutureProvider.autoDispose.family<Profile?, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).fetchProfile(userId);
});

/// เราติดตามคนนี้อยู่ไหม (ใช้สลับปุ่ม ติดตาม / กำลังติดตาม)
final isFollowingProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).isFollowing(userId);
});

final friendStatusProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  userId,
) {
  return ref.watch(profileRepositoryProvider).friendStatus(userId);
});

final incomingFriendRequestsProvider =
    FutureProvider.autoDispose<List<FriendRequest>>((ref) {
      return ref.watch(profileRepositoryProvider).fetchIncomingFriendRequests();
    });

/// รายชื่อผู้ติดตาม / กำลังติดตาม ของผู้ใช้คนหนึ่ง
final followersProvider = FutureProvider.autoDispose
    .family<List<Profile>, String>((ref, userId) {
      return ref.watch(profileRepositoryProvider).fetchFollowers(userId);
    });

final followingProvider = FutureProvider.autoDispose
    .family<List<Profile>, String>((ref, userId) {
      return ref.watch(profileRepositoryProvider).fetchFollowing(userId);
    });
