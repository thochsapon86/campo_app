// วางไฟล์นี้ที่: lib/features/search/presentation/user_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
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
  bool _searchTags = false;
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
      setState(() {
        _results = [];
        _postResults = [];
        _searched = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final found = _searchTags
          ? <Profile>[]
          : await ref.read(profileRepositoryProvider).searchProfiles(q);
      final posts = _searchTags
          ? await ref.read(postRepositoryProvider).searchPostsByTag(q)
          : <Post>[];
      if (!mounted) return;
      setState(() {
        _results = found;
        _postResults = posts;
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
      appBar: AppBar(title: const Text('ค้นหา')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('ผู้ใช้')),
                    ButtonSegment(value: true, label: Text('แท็กโพสต์')),
                  ],
                  selected: {_searchTags},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _searchTags = selection.first;
                      _results = [];
                      _postResults = [];
                      _searched = false;
                    });
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  autofocus: true,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: _searchTags ? 'ค้นหาแท็ก เช่น #campuslife' : 'ค้นหาชื่อหรือ username',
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
              child: Text(
                _searchTags ? 'ไม่พบโพสต์ที่มีแท็กนี้' : 'ไม่พบผู้ใช้ที่ค้นหา',
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _searchTags ? _postResults.length : _results.length,
              itemBuilder: (context, i) {
                if (_searchTags) {
                  final post = _postResults[i];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.tag)),
                    title: Text(
                      post.content?.isNotEmpty == true
                          ? post.content!
                          : 'โพสต์รูปภาพ',
                    ),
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
