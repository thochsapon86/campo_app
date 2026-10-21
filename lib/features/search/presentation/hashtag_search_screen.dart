import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../feed/presentation/feed_screen.dart';
import '../../post/application/post_providers.dart';
import '../../post/data/post_model.dart';

class HashtagSearchScreen extends ConsumerStatefulWidget {
  const HashtagSearchScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  ConsumerState<HashtagSearchScreen> createState() =>
      _HashtagSearchScreenState();
}

class _HashtagSearchScreenState extends ConsumerState<HashtagSearchScreen> {
  final _controller = TextEditingController();
  List<Post> _results = [];
  bool _loading = false;
  bool _searched = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initialQuery = widget.initialQuery;
    if (initialQuery != null && initialQuery.trim().isNotEmpty) {
      _controller.text = initialQuery;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() {
        _results = [];
        _searched = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await ref
          .read(postRepositoryProvider)
          .searchPostsByHashtag(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _searched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'ค้นหาแฮชแท็กไม่สำเร็จ: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('ค้นหาแฮชแท็ก')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: 'เช่น #กิจกรรม หรือ กิจกรรม',
                prefixIcon: const Icon(Icons.tag),
                suffixIcon: IconButton(
                  tooltip: 'ค้นหา',
                  onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.search),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_searched && _results.isEmpty && !_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('ไม่พบโพสต์ที่มีแฮชแท็กนี้'),
            ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: _results.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final post = _results[index];
                return PostCard(
                  post: post,
                  isOwner: post.authorId == currentUserId,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
