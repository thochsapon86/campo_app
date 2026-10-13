// วางไฟล์นี้ที่: lib/features/group_page/presentation/groups_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../application/group_providers.dart';
import '../data/group_model.dart';
import 'create_group_screen.dart';
import 'group_detail_screen.dart';
import 'group_search_screen.dart';

/// แท็บ "กลุ่มวิชา": รายการกลุ่มที่เราเป็นสมาชิก
/// ปุ่มบน AppBar: ค้นหากลุ่มเพื่อเข้าร่วม / สร้างกลุ่มใหม่
class GroupsScreen extends ConsumerWidget {
  const GroupsScreen({super.key});

  /// เปิดหน้ากลุ่ม แล้วรีเฟรชรายการเมื่อกลับมา (อาจเข้า/ออก/ลบกลุ่มมา)
  Future<void> _openGroup(
    BuildContext context,
    WidgetRef ref,
    String groupId,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GroupDetailScreen(groupId: groupId)),
    );
    ref.invalidate(myGroupsProvider);
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    // หน้าสร้างกลุ่มคืน Group ที่สร้างสำเร็จ -> เปิดหน้ากลุ่มนั้นต่อทันที
    final group = await Navigator.of(
      context,
    ).push<Group>(MaterialPageRoute(builder: (_) => const CreateGroupScreen()));
    if (group == null || !context.mounted) return;
    ref.invalidate(myGroupsProvider);
    await _openGroup(context, ref, group.id);
  }

  Future<void> _search(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const GroupSearchScreen()));
    // เข้าร่วมกลุ่มจากหน้าค้นหามา -> รายการของฉันต้องอัปเดต
    ref.invalidate(myGroupsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(myGroupsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('กลุ่มวิชา'),
        actions: [
          IconButton(
            tooltip: 'ค้นหากลุ่ม',
            icon: const Icon(Icons.search),
            onPressed: () => _search(context, ref),
          ),
          IconButton(
            tooltip: 'สร้างกลุ่ม',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => _create(context, ref),
          ),
        ],
      ),
      body: groups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'โหลดกลุ่มไม่สำเร็จ\n${friendlyError(e)}',
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () => ref.invalidate(myGroupsProvider),
                  child: const Text('ลองใหม่'),
                ),
              ],
            ),
          ),
        ),
        data: (list) {
          // ใช้ ListView ทั้งกรณีว่างและมีข้อมูล เพื่อให้ลากลงรีเฟรชได้เสมอ
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(myGroupsProvider);
              await ref.read(myGroupsProvider.future);
            },
            child: list.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 80),
                      Icon(
                        Icons.groups_outlined,
                        size: 56,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 12),
                      const Center(child: Text('ยังไม่ได้เข้าร่วมกลุ่มไหน')),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _search(context, ref),
                            icon: const Icon(Icons.search),
                            label: const Text('ค้นหากลุ่ม'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () => _create(context, ref),
                            icon: const Icon(Icons.add),
                            label: const Text('สร้างกลุ่ม'),
                          ),
                        ],
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) => GroupTile(
                      group: list[i],
                      onTap: () => _openGroup(context, ref, list[i].id),
                    ),
                  ),
          );
        },
      ),
    );
  }
}

/// แถวกลุ่ม 1 กลุ่ม (ใช้ซ้ำทั้งรายการของฉันและผลค้นหา)
class GroupTile extends StatelessWidget {
  const GroupTile({
    super.key,
    required this.group,
    required this.onTap,
    this.trailing,
  });

  final Group group;
  final VoidCallback onTap;

  /// วิดเจ็ตท้ายแถว เช่น ปุ่มเข้าร่วม (ไม่ส่ง = ไม่มี)
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primary.withOpacity(0.15),
        child: Icon(Icons.groups, color: scheme.primary),
      ),
      title: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        // มีคำอธิบายโชว์ต่อท้ายจำนวนสมาชิก 1 บรรทัด
        group.description == null || group.description!.isEmpty
            ? '${group.memberCount} สมาชิก'
            : '${group.memberCount} สมาชิก · ${group.description}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
