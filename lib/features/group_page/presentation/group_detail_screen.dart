// วางไฟล์นี้ที่: lib/features/group_page/presentation/group_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../feed/presentation/feed_screen.dart' show PostCard;
import '../../post/presentation/create_post_screen.dart';
import '../application/group_providers.dart';
import '../data/group_model.dart';
import 'group_members_screen.dart';

/// หน้ากลุ่ม: หัวข้อกลุ่ม + ปุ่มเข้าร่วม + ฟีดโพสต์ในกลุ่ม
/// - สมาชิกเห็นปุ่ม "โพสต์" เพื่อโพสต์เข้ากลุ่ม
/// - เมนู ⋮: ดูสมาชิก / ออกจากกลุ่ม (สมาชิก) / ลบกลุ่ม (เจ้าของ)
class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  bool _busy = false; // กำลังเข้า/ออก/ลบ อยู่ -> กันกดซ้ำ

  /// โหลดข้อมูลกลุ่ม + สมาชิก + โพสต์ใหม่ทั้งหมด
  void _refreshAll() {
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupMembersProvider(widget.groupId));
    ref.invalidate(groupPostsProvider(widget.groupId));
    ref.invalidate(myGroupsProvider);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      await ref.read(groupRepositoryProvider).joinGroup(widget.groupId);
      _refreshAll();
    } catch (e) {
      _toast('เข้าร่วมไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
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
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _editGroup(Group group) async {
    final nameController = TextEditingController(text: group.name);
    final descriptionController = TextEditingController(
      text: group.description ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final values = await showDialog<(String, String)?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('แก้ไขกลุ่ม'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'ชื่อกลุ่ม'),
                validator: (value) {
                  if ((value?.trim().length ?? 0) < 3) {
                    return 'ชื่อกลุ่มต้องมีอย่างน้อย 3 ตัวอักษร';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: descriptionController,
                maxLength: 300,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'คำอธิบายกลุ่ม'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop((
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                ));
              }
            },
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
    nameController.dispose();
    descriptionController.dispose();

    if (values == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(groupRepositoryProvider)
          .updateGroup(
            groupId: group.id,
            name: values.$1,
            description: values.$2,
          );
      _refreshAll();
    } catch (e) {
      _toast('แก้ไขกลุ่มไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave(Group g) async {
    if (!await _confirm(
      'ออกจากกลุ่ม?',
      'ออกจากกลุ่ม "${g.name}" ใช่ไหม',
      'ออกจากกลุ่ม',
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(groupRepositoryProvider).leaveGroup(g.id);
      _refreshAll();
    } catch (e) {
      _toast('ออกจากกลุ่มไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Group g) async {
    if (!await _confirm(
      'ลบกลุ่มนี้?',
      'โพสต์และสมาชิกทั้งหมดในกลุ่ม "${g.name}" จะถูกลบ และกู้คืนไม่ได้',
      'ลบกลุ่ม',
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(groupRepositoryProvider).deleteGroup(g.id);
      ref.invalidate(myGroupsProvider);
      if (mounted)
        Navigator.of(context).pop(); // กลุ่มไม่มีแล้ว กลับหน้าก่อนหน้า
    } catch (e) {
      _toast('ลบกลุ่มไม่สำเร็จ: ${friendlyError(e)}');
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _post(Group g) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreatePostScreen(groupId: g.id, groupName: g.name),
      ),
    );
    if (created == true) {
      ref.invalidate(groupPostsProvider(widget.groupId));
    }
  }

  void _openMembers(Group g, bool isOwner) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => GroupMembersScreen(groupId: g.id, isOwner: isOwner),
          ),
        )
        // เจ้าของอาจเตะสมาชิก -> จำนวนสมาชิกเปลี่ยน โหลดข้อมูลกลุ่มใหม่
        .then((_) => ref.invalidate(groupDetailProvider(widget.groupId)));
  }

  @override
  Widget build(BuildContext context) {
    final groupAsync = ref.watch(groupDetailProvider(widget.groupId));
    final postsAsync = ref.watch(groupPostsProvider(widget.groupId));
    final myId = Supabase.instance.client.auth.currentUser?.id;

    final group = groupAsync.value;
    final isOwner = group != null && group.ownerId == myId;

    return Scaffold(
      appBar: AppBar(
        title: Text(group?.name ?? 'กลุ่ม'),
        actions: [
          if (group != null)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'members') _openMembers(group, isOwner);
                if (v == 'edit') _editGroup(group);
                if (v == 'leave') _leave(group);
                if (v == 'delete') _delete(group);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'members', child: Text('สมาชิก')),
                if (isOwner)
                  const PopupMenuItem(value: 'edit', child: Text('แก้ไขกลุ่ม')),
                if (group.isMember && !isOwner)
                  const PopupMenuItem(
                    value: 'leave',
                    child: Text('ออกจากกลุ่ม'),
                  ),
                if (isOwner)
                  const PopupMenuItem(value: 'delete', child: Text('ลบกลุ่ม')),
              ],
            ),
        ],
      ),
      // เฉพาะสมาชิกถึงโพสต์เข้ากลุ่มได้ (DB ก็บังคับด้วย RLS อีกชั้น)
      floatingActionButton: (group != null && group.isMember)
          ? FloatingActionButton.extended(
              onPressed: () => _post(group),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('โพสต์'),
            )
          : null,
      body: groupAsync.when(
        // reload (เข้า/ออกกลุ่ม ลากรีเฟรช) ให้คงหน้าเดิมไว้ ไม่กระพริบเป็นวงหมุน
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'โหลดกลุ่มไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (g) {
          if (g == null) {
            return const Center(child: Text('ไม่พบกลุ่มนี้ (อาจถูกลบไปแล้ว)'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              _refreshAll();
              await ref.read(groupPostsProvider(widget.groupId).future);
            },
            child: ListView(
              // เว้นล่างให้ปุ่ม FAB ไม่บังโพสต์สุดท้าย
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                _GroupHeader(
                  group: g,
                  isOwner: isOwner,
                  busy: _busy,
                  onJoin: _join,
                  onMembers: () => _openMembers(g, isOwner),
                ),
                const SizedBox(height: 16),
                ...postsAsync.when(
                  skipLoadingOnReload: true,
                  loading: () => const [
                    Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  error: (e, _) => [
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'โหลดโพสต์ไม่สำเร็จ\n${friendlyError(e)}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  data: (posts) {
                    if (posts.isEmpty) {
                      return [
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(child: Text('ยังไม่มีโพสต์ในกลุ่มนี้')),
                        ),
                      ];
                    }
                    return [
                      for (final p in posts) ...[
                        PostCard(post: p, isOwner: p.authorId == myId),
                        const SizedBox(height: 12),
                      ],
                    ];
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// ส่วนหัวของหน้ากลุ่ม: ชื่อ คำอธิบาย จำนวนสมาชิก และปุ่มเข้าร่วม/สถานะ
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.group,
    required this.isOwner,
    required this.busy,
    required this.onJoin,
    required this.onMembers,
  });

  final Group group;
  final bool isOwner;
  final bool busy;
  final VoidCallback onJoin;
  final VoidCallback onMembers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(group.name, style: Theme.of(context).textTheme.titleLarge),
          if (group.description != null && group.description!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(group.description!),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              // แตะจำนวนสมาชิกเพื่อดูรายชื่อ
              InkWell(
                onTap: onMembers,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${group.memberCount} สมาชิก',
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              if (isOwner)
                const Chip(label: Text('เจ้าของกลุ่ม'))
              else if (group.isMember)
                const Chip(label: Text('เข้าร่วมแล้ว'))
              else
                FilledButton(
                  onPressed: busy ? null : onJoin,
                  child: const Text('เข้าร่วมกลุ่ม'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
