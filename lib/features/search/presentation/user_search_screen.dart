// วางไฟล์นี้ที่: lib/features/search/presentation/user_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../../shared_widgets/hashtag_text.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/data/profile_model.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../post/application/post_providers.dart';
import '../../post/data/post_model.dart';
import '../../post/presentation/post_detail_screen.dart';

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
  int _searchGeneration = 0;
  List<Post> _postResults = [];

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
      _searchGeneration++;
      setState(() {
        _results = [];
        _postResults = [];
        _searched = false;
        _error = null;
        _loading = false;
      });
      return;
    }
    final generation = ++_searchGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        ref.read(profileRepositoryProvider).searchProfiles(q),
        ref.read(postRepositoryProvider).searchPostsByTag(q),
      ]);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _results = results[0] as List<Profile>;
        _postResults = results[1] as List<Post>;
        _searched = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() => _error = 'ค้นหาไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted && generation == _searchGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ค้นหา')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  autofocus: true,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: 'ค้นหาผู้ใช้ หรือแท็กโพสต์ เช่น #campuslife',
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          if (_searched && _results.isEmpty && _postResults.isEmpty && !_loading)
            Padding(
              padding: const EdgeInsets.all(24),
              child: const Text('ไม่พบผู้ใช้หรือโพสต์ที่ตรงกับคำค้นหา'),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length + _postResults.length,
              itemBuilder: (context, i) {
                if (i >= _results.length) {
                  final post = _postResults[i - _results.length];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.tag)),
                    title: post.content?.isNotEmpty == true
                        ? HashtagText(post.content!)
                        : const Text('โพสต์รูปภาพ'),
                    subtitle: Text(
                      '${post.authorDisplayName ?? 'ผู้ใช้'} · ${post.tags.map((tag) => '#$tag').join(' ')}',
                    ),
                    isThreeLine: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PostDetailScreen(postId: post.id),
                      ),
                    ),
                  );
                }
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
