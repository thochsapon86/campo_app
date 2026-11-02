// วางไฟล์นี้ที่: lib/features/search/presentation/user_search_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../feed/presentation/feed_screen.dart';
import '../../post/application/post_providers.dart';
import '../../post/data/post_model.dart';
import '../../profile/application/profile_providers.dart';
import '../../profile/data/profile_model.dart';
import '../../profile/presentation/profile_screen.dart';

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
  List<Post> _postResults = [];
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
    final query = q.trim();
    if (query.isEmpty) {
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
      final profileQuery = query.replaceFirst(RegExp(r'^#'), '').trim();
      final found = await Future.wait([
        if (profileQuery.isNotEmpty)
          ref.read(profileRepositoryProvider).searchProfiles(profileQuery)
        else
          Future.value(<Profile>[]),
        ref.read(postRepositoryProvider).searchPostsByHashtag(query),
      ]);
      if (!mounted) return;
      setState(() {
        _results = found[0] as List<Profile>;
        _postResults = found[1] as List<Post>;
        _searched = true;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error = 'ค้นหาผู้ใช้หรือแฮชแท็กไม่สำเร็จ: ${friendlyError(e)}',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('ค้นหา')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              onChanged: _onChanged,
              decoration: const InputDecoration(
                hintText: 'ค้นหาชื่อผู้ใช้, username หรือ #แฮชแท็ก',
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
          if (_searched &&
              _results.isEmpty &&
              _postResults.isEmpty &&
              !_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('ไม่พบผู้ใช้หรือโพสต์ที่ค้นหา'),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                if (_results.isNotEmpty) ...[
                  const _SearchSectionTitle(title: 'ผู้ใช้'),
                  ..._results.map(
                    (p) => ListTile(
                      leading: UserAvatar(
                        name: p.displayName,
                        url: p.avatarUrl,
                      ),
                      title: Row(
                        children: [
                          Flexible(child: Text(p.displayName)),
                          if (p.isVerified) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.verified,
                              size: 16,
                              color: scheme.primary,
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text('@${p.username} · ${p.roleLabel}'),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(userId: p.id),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_postResults.isNotEmpty) ...[
                  const _SearchSectionTitle(title: 'โพสต์จากแฮชแท็ก'),
                  ..._postResults.map(
                    (post) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: PostCard(
                        post: post,
                        isOwner: post.authorId == currentUserId,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchSectionTitle extends StatelessWidget {
  const _SearchSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
