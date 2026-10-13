// วางไฟล์นี้ที่: lib/features/group_page/presentation/group_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../application/group_providers.dart';
import '../data/group_model.dart';
import 'group_detail_screen.dart';
import 'groups_screen.dart' show GroupTile;

/// ค้นหากลุ่มจากชื่อ + ปุ่มเข้าร่วมในแถว
/// ช่องค้นหาว่าง = แสดงกลุ่มยอดนิยม (สมาชิกเยอะสุดก่อน)
class GroupSearchScreen extends ConsumerStatefulWidget {
  const GroupSearchScreen({super.key});

  @override
  ConsumerState<GroupSearchScreen> createState() => _GroupSearchScreenState();
}

class _GroupSearchScreenState extends ConsumerState<GroupSearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  // กลุ่มที่เพิ่งกดเข้าร่วมในหน้านี้ — เปลี่ยนปุ่มทันทีโดยไม่ต้องรอโหลดใหม่
  final Set<String> _joined = {};
  final Set<String> _joining = {}; // กลุ่มที่กำลังส่งคำขอ กันกดซ้ำ

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// debounce 400 ms: ยิง query หลังหยุดพิมพ์ ไม่ยิงทุกตัวอักษร
  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  Future<void> _join(Group g) async {
    if (_joining.contains(g.id)) return;
    setState(() => _joining.add(g.id));
    try {
      await ref.read(groupRepositoryProvider).joinGroup(g.id);
      if (!mounted) return;
      setState(() => _joined.add(g.id));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เข้าร่วมไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _joining.remove(g.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(groupSearchProvider(_query));

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'ค้นหาชื่อกลุ่ม',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
      body: results.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'ค้นหาไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Text(
                _query.isEmpty
                    ? 'ยังไม่มีกลุ่มในระบบ'
                    : 'ไม่พบกลุ่มที่ชื่อ "$_query"',
              ),
            );
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final g = list[i];
              final isMember = g.isMember || _joined.contains(g.id);
              return GroupTile(
                group: g,
                // แตะแถว = ดูหน้ากลุ่มก่อนตัดสินใจเข้าร่วม
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GroupDetailScreen(groupId: g.id),
                    ),
                  );
                  // กลับมาแล้วโหลดสถานะสมาชิกใหม่ (อาจเข้า/ออกจากหน้ากลุ่ม)
                  _joined.remove(g.id);
                  ref.invalidate(groupSearchProvider(_query));
                },
                trailing: isMember
                    ? const Chip(label: Text('เข้าร่วมแล้ว'))
                    : FilledButton(
                        onPressed: _joining.contains(g.id)
                            ? null
                            : () => _join(g),
                        child: const Text('เข้าร่วม'),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
