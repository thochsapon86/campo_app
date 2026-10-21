// วางไฟล์นี้ที่: lib/features/search/presentation/user_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/data/profile_model.dart';
import '../../profile/presentation/profile_screen.dart';
import 'hashtag_search_screen.dart';

/// หน้าค้นหาผู้ใช้ (ชื่อที่แสดง หรือ username) — เปิดจากไอคอนค้นหาที่ AppBar ของฟีด
/// แตะผลลัพธ์เพื่อเปิดโปรไฟล์คนนั้น
class UserSearchScreen extends ConsumerStatefulWidget {
  const UserSearchScreen({super.key});

  @override
  ConsumerState<UserSearchScreen> createState() => _UserSearchScreenState();
}

class _UserSearchScreenState extends ConsumerState<UserSearchScreen> {
  Timer? _debounce;
  List<Profile> _results = [];
  bool _loading = false;
  bool _searched =
      false; // เคยค้นหาแล้วหรือยัง (ไว้แยก "ยังไม่ได้พิมพ์" กับ "ไม่พบ")
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// debounce 350ms: รอให้หยุดพิมพ์ก่อนค่อยค้นหา ไม่ยิง query ทุกตัวอักษร
  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _results = [];
        _searched = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final found = await ref.read(profileRepositoryProvider).searchProfiles(q);
      if (!mounted) return;
      setState(() {
        _results = found;
        _searched = true;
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
      appBar: AppBar(title: const Text('ค้นหาผู้ใช้')),
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'ค้นหาแฮชแท็ก',
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const HashtagSearchScreen())),
        child: const Icon(Icons.tag),
      ),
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
          if (_searched && _results.isEmpty && !_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('ไม่พบผู้ใช้ที่ค้นหา'),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final p = _results[i];
                return ListTile(
                  leading: UserAvatar(name: p.displayName, url: p.avatarUrl),
                  title: Row(
                    children: [
                      Flexible(child: Text(p.displayName)),
                      if (p.isVerified) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified, size: 16, color: scheme.primary),
                      ],
                    ],
                  ),
                  subtitle: Text('@${p.username} · ${p.roleLabel}'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProfileScreen(userId: p.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
