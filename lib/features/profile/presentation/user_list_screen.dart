// วางไฟล์นี้ที่: lib/features/profile/presentation/user_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/profile_providers.dart';
import '../data/profile_model.dart';
import 'profile_screen.dart';

/// รายชื่อผู้ติดตาม (showFollowers = true) หรือคนที่กำลังติดตาม (false)
/// ของผู้ใช้หนึ่งคน — แตะรายชื่อเพื่อเปิดโปรไฟล์คนนั้น
class UserListScreen extends ConsumerWidget {
  const UserListScreen({
    super.key,
    required this.userId,
    required this.showFollowers,
  });

  final String userId;
  final bool showFollowers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // เลือก provider ตามโหมด (ผู้ติดตาม / กำลังติดตาม)
    final async = showFollowers
        ? ref.watch(followersProvider(userId))
        : ref.watch(followingProvider(userId));
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(showFollowers ? 'ผู้ติดตาม' : 'กำลังติดตาม')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          // TODO(cleanup): ก่อนส่งงานเอา $e ออก
          child: Text('โหลดไม่สำเร็จ\n$e', textAlign: TextAlign.center),
        ),
        data: (List<Profile> list) {
          if (list.isEmpty) {
            return Center(
              child: Text(
                showFollowers ? 'ยังไม่มีผู้ติดตาม' : 'ยังไม่ได้ติดตามใคร',
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final p = list[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primary.withOpacity(0.15),
                  child: Text(
                    p.displayName.isEmpty
                        ? '?'
                        : p.displayName.characters.first.toUpperCase(),
                    style: TextStyle(color: scheme.primary),
                  ),
                ),
                title: Text(p.displayName),
                subtitle: Text('@${p.username}'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfileScreen(userId: p.id),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
