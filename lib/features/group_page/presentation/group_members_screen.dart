// วางไฟล์นี้ที่: lib/features/group_page/presentation/group_members_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../profile/presentation/profile_screen.dart';
import '../application/group_providers.dart';
import '../data/group_model.dart';

/// รายชื่อสมาชิกของกลุ่ม แตะเพื่อเปิดโปรไฟล์
/// ถ้าเราเป็นเจ้าของกลุ่ม จะมีปุ่มเตะสมาชิกออก (ยกเว้นเจ้าของเอง)
class GroupMembersScreen extends ConsumerWidget {
  const GroupMembersScreen({
    super.key,
    required this.groupId,
    required this.isOwner,
  });

  final String groupId;
  final bool isOwner; // เราเป็นเจ้าของกลุ่มนี้ไหม (กำหนดว่าโชว์ปุ่มเตะหรือไม่)

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    GroupMember m,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('เตะออกจากกลุ่ม?'),
        content: Text('นำ ${m.displayName} ออกจากกลุ่มนี้ใช่ไหม'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('เตะออก'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ref.read(groupRepositoryProvider).removeMember(groupId, m.userId);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ทำรายการไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      ref.invalidate(groupMembersProvider(groupId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final members = ref.watch(groupMembersProvider(groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('สมาชิกกลุ่ม')),
      body: members.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'โหลดสมาชิกไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final m = list[i];
            return ListTile(
              leading: UserAvatar(name: m.displayName, url: m.avatarUrl),
              title: Text(m.displayName),
              subtitle: m.isOwner ? const Text('เจ้าของกลุ่ม') : null,
              // ปุ่มเตะ: เฉพาะเจ้าของกลุ่ม และไม่แสดงที่แถวของเจ้าของเอง
              trailing: (isOwner && !m.isOwner)
                  ? IconButton(
                      tooltip: 'เตะออก',
                      icon: const Icon(Icons.person_remove_outlined),
                      onPressed: () => _remove(context, ref, m),
                    )
                  : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(userId: m.userId),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
