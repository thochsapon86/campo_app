// วางไฟล์นี้ที่: lib/features/post/presentation/comments_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/post_providers.dart';
import '../data/comment_model.dart';

/// Bottom sheet แสดงคอมเมนต์ทั้งหมดของโพสต์ พร้อมช่องพิมพ์คอมเมนต์ใหม่
/// เปิดจากการแตะไอคอนคอมเมนต์ใน feed_screen.dart
///
/// ใช้ ConsumerStatefulWidget (ไม่ใช่ ConsumerWidget เฉยๆ) เพราะต้องเก็บ
/// state ของตัวเอง 2 อย่าง: Future ของรายการ comment (โหลดครั้งเดียวตอน
/// เปิด sheet แล้ว refresh เองตอนส่ง comment ใหม่) และสถานะกำลังส่งอยู่ไหม
class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({super.key, required this.postId});

  final String postId;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _controller = TextEditingController();
  bool _isSending = false;
  late Future<List<Comment>> _commentsFuture;

  @override
  void initState() {
    super.initState();
    _commentsFuture = _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<List<Comment>> _loadComments() {
    return ref.read(postRepositoryProvider).fetchComments(widget.postId);
  }

  /// สั่งโหลด comment ใหม่ แล้ว setState เพื่อให้ FutureBuilder รู้ว่ามี
  /// Future ใหม่ให้รอ (คนละตัวกับของเดิม ถึงจะ trigger rebuild จริง)
  Future<void> _refreshComments() async {
    setState(() => _commentsFuture = _loadComments());
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);
    try {
      await ref
          .read(postRepositoryProvider)
          .addComment(postId: widget.postId, content: text);
      _controller.clear();
      await _refreshComments();
      // รีเฟรชฟีดหลักด้วย เพื่อให้ตัวเลข comment_count ใต้โพสต์ในฟีด
      // อัปเดตตามทันที แม้ว่าหน้าฟีดจะยังเปิดอยู่ข้างหลัง sheet นี้
      ref.invalidate(feedProvider);
    } catch (e) {
      // DEBUG ชั่วคราว: โชว์ error.toString() ตรงๆ เพื่อหาสาเหตุที่คอมเมนต์
      // โพสต์คนอื่นไม่ได้ — ลบกลับเป็นข้อความทั่วไปก่อนส่งงานจริง
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('คอมเมนต์ไม่สำเร็จ: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'เมื่อสักครู่';
    if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inHours < 24) return '${diff.inHours} ชม.';
    return '${diff.inDays} วัน';
  }

  @override
  Widget build(BuildContext context) {
    // DraggableScrollableSheet ให้ผู้ใช้ลากขยาย/ย่อความสูงของ sheet เองได้
    // เหมือนแอป social ทั่วไป (initialChildSize 0.6 = เปิดมาสูงครึ่งค่อนจอ)
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          // ดัน padding ด้านล่างขึ้นตามความสูงคีย์บอร์ดที่เด้งขึ้นมา
          // ไม่งั้นช่องพิมพ์คอมเมนต์จะโดนคีย์บอร์ดบังตอนพิมพ์
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              // เส้นขีดเล็กๆ ด้านบน sheet เป็นสัญลักษณ์บอกว่าลากได้
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'คอมเมนต์',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Divider(height: 24),
              Expanded(
                child: FutureBuilder<List<Comment>>(
                  future: _commentsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text('โหลดคอมเมนต์ไม่สำเร็จ'));
                    }
                    final comments = snapshot.data ?? [];
                    if (comments.isEmpty) {
                      return const Center(
                        child: Text('ยังไม่มีคอมเมนต์ เป็นคนแรกเลย!'),
                      );
                    }
                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.2),
                                child: Text(
                                  (comment.authorDisplayName?.isNotEmpty ??
                                          false)
                                      ? comment.authorDisplayName![0]
                                      : '?',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      comment.authorDisplayName ?? 'ผู้ใช้',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(comment.content),
                                    const SizedBox(height: 2),
                                    Text(
                                      _timeAgo(comment.createdAt),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: const InputDecoration(
                          hintText: 'แสดงความคิดเห็น...',
                          border: InputBorder.none,
                        ),
                        // กด enter ที่คีย์บอร์ดก็ส่ง comment ได้เลย ไม่ต้อง
                        // กดปุ่มส่งเสมอไป สะดวกกว่าตอนพิมพ์ด้วยคีย์บอร์ดจริง
                        onSubmitted: (_) => _isSending ? null : _send(),
                      ),
                    ),
                    IconButton(
                      onPressed: _isSending ? null : _send,
                      icon: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
