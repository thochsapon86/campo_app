// วางไฟล์นี้ที่: lib/features/chat/presentation/chat_settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../profile/presentation/profile_screen.dart';
import '../application/chat_providers.dart';

/// หน้าตั้งค่าแชท เปิดจากการแตะรูป/ชื่ออีกฝ่ายในห้องแชท
/// - ตั้ง/ล้างชื่อเล่น (เห็นเฉพาะเรา)
/// - ไปดูโปรไฟล์อีกฝ่าย
///
/// pop คืนค่า String = ชื่อเล่นล่าสุด ('' = ไม่มีชื่อเล่น) ให้ห้องแชทอัปเดตชื่อบน AppBar
/// ถ้าไม่ได้แก้อะไรจะ pop เป็น null
class ChatSettingsScreen extends ConsumerStatefulWidget {
  const ChatSettingsScreen({
    super.key,
    required this.conversationId,
    required this.otherUserId,
    required this.displayName,
    this.avatarUrl,
    this.nickname,
  });

  final String conversationId;
  final String otherUserId;
  final String displayName; // ชื่อจริงที่อีกฝ่ายตั้งไว้ (ไม่ใช่ชื่อเล่น)
  final String? avatarUrl;
  final String? nickname; // ชื่อเล่นปัจจุบัน

  @override
  ConsumerState<ChatSettingsScreen> createState() => _ChatSettingsScreenState();
}

class _ChatSettingsScreenState extends ConsumerState<ChatSettingsScreen> {
  late String _nickname = widget.nickname?.trim() ?? '';
  bool _changed =
      false; // เคยบันทึกอะไรในหน้านี้ไหม (เพื่อรู้ว่าต้อง pop ค่ากลับหรือไม่)

  /// เปิด dialog กรอกชื่อเล่น แล้วบันทึกลง DB
  Future<void> _editNickname() async {
    final controller = TextEditingController(text: _nickname);
    // dialog คืนค่า: ข้อความที่บันทึก ('' = ล้าง) หรือ null = ยกเลิก
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ชื่อเล่น'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: InputDecoration(
            hintText: widget.displayName,
            helperText: 'เห็นเฉพาะคุณ อีกฝ่ายจะไม่เห็นชื่อเล่นนี้',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ยกเลิก'),
          ),
          if (_nickname.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.of(context).pop(''),
              child: const Text('ล้างชื่อเล่น'),
            ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result == _nickname) return;

    try {
      await ref
          .read(chatRepositoryProvider)
          .setNickname(widget.conversationId, result);
      if (!mounted) return;
      setState(() {
        _nickname = result;
        _changed = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('บันทึกไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shownName = _nickname.isNotEmpty ? _nickname : widget.displayName;

    // PopScope: กดย้อนกลับ (ปุ่มระบบ/AppBar) แล้วส่งชื่อเล่นล่าสุดกลับห้องแชท
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_changed ? _nickname : null);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('ตั้งค่าแชท')),
        body: ListView(
          children: [
            const SizedBox(height: 24),
            Center(
              child: UserAvatar(
                name: widget.displayName,
                url: widget.avatarUrl,
                radius: 44,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                shownName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            // ตั้งชื่อเล่นแล้ว แสดงชื่อจริงกำกับไว้ใต้ชื่อ
            if (_nickname.isNotEmpty)
              Center(
                child: Text(
                  widget.displayName,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 24),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('ชื่อเล่น'),
              subtitle: Text(_nickname.isEmpty ? 'ยังไม่ได้ตั้ง' : _nickname),
              onTap: _editNickname,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('ดูโปรไฟล์'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(userId: widget.otherUserId),
                ),
              ),
            ),
            const Divider(height: 1),
          ],
        ),
      ),
    );
  }
}
