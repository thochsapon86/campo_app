// วางไฟล์นี้ที่: lib/features/chat/presentation/new_chat_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../application/chat_providers.dart';
import '../data/chat_models.dart';

/// หน้าค้นหาผู้ใช้เพื่อเริ่มแชทใหม่
/// เมื่อกดเลือกคน จะ pop คืน ChatUser ให้หน้ารายการแชทไปสร้าง/เปิดห้องต่อ
class NewChatScreen extends ConsumerStatefulWidget {
  const NewChatScreen({super.key});

  @override
  ConsumerState<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends ConsumerState<NewChatScreen> {
  Timer? _debounce;
  List<ChatUser> _results = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// debounce 350ms: รอให้ผู้ใช้หยุดพิมพ์ก่อนค่อยค้นหา
  /// ไม่ยิง query ทุกตัวอักษรที่พิมพ์ ลดภาระ server
  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _results = [];
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final users = await ref.read(chatRepositoryProvider).searchUsers(q);
      if (!mounted) return;
      setState(() {
        _results = users;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'ค้นหาไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('แชทใหม่')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              onChanged: _onChanged,
              decoration: const InputDecoration(
                hintText: 'ค้นหาชื่อหรือ username',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (_, i) {
                final u = _results[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withOpacity(0.15),
                    child: Text(
                      u.displayName.isEmpty
                          ? '?'
                          : u.displayName.characters.first.toUpperCase(),
                      style: TextStyle(color: scheme.primary),
                    ),
                  ),
                  title: Text(u.displayName),
                  subtitle: u.username == null ? null : Text('@${u.username}'),
                  onTap: () => Navigator.of(context).pop(u),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
