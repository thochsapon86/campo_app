// วางไฟล์นี้ที่: lib/features/post/presentation/post_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../feed/presentation/feed_screen.dart' show PostCard;
import '../application/post_providers.dart';
import 'comments_sheet.dart';

/// หน้าแสดงโพสต์เดียว — เปิดจากการแตะแจ้งเตือน (รีแอคชั่น/คอมเมนต์)
///
/// - openComments = true: เปิดแผงคอมเมนต์ขึ้นมาให้เลย (แจ้งเตือนชนิดคอมเมนต์)
/// - highlightCommentId: ไฮไลต์และเลื่อนไปที่คอมเมนต์นั้นในแผงคอมเมนต์
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.postId,
    this.openComments = false,
    this.highlightCommentId,
  });

  final String postId;
  final bool openComments;
  final String? highlightCommentId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openComments) {
      // รอให้หน้าวาดเสร็จก่อนค่อยเปิด bottom sheet (เปิดใน initState ตรงๆ ไม่ได้
      // เพราะ context ยังสร้างไม่เสร็จ)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => CommentsSheet(
            postId: widget.postId,
            highlightCommentId: widget.highlightCommentId,
          ),
        ).then((_) => ref.invalidate(feedProvider));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(postDetailProvider(widget.postId));
    final myId = Supabase.instance.client.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('โพสต์')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'โหลดโพสต์ไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (post) {
          // null = ไม่พบโพสต์ (เจ้าของลบไปแล้ว หรือเราเพิ่งลบเองจากหน้านี้)
          if (post == null) {
            return const Center(child: Text('โพสต์นี้ถูกลบแล้ว'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [PostCard(post: post, isOwner: post.authorId == myId)],
          );
        },
      ),
    );
  }
}
