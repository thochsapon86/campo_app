// วางไฟล์นี้ที่: lib/features/post/presentation/comments_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../../core/utils/media_message_content.dart';
import '../../../data/storage_repository.dart';
import '../../../shared_widgets/media_attachments.dart';
import '../../../shared_widgets/giphy_picker_sheet.dart';
import '../../../shared_widgets/remote_media_view.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../profile/presentation/profile_screen.dart';
import '../application/post_providers.dart';
import '../data/comment_model.dart';

/// Bottom sheet แสดงคอมเมนต์ทั้งหมดของโพสต์ พร้อมช่องพิมพ์คอมเมนต์ใหม่
/// เปิดจากการแตะไอคอนคอมเมนต์ใน feed_screen.dart
///
/// ใช้ ConsumerStatefulWidget (ไม่ใช่ ConsumerWidget เฉยๆ) เพราะต้องเก็บ
/// state ของตัวเอง 2 อย่าง: Future ของรายการ comment (โหลดครั้งเดียวตอน
/// เปิด sheet แล้ว refresh เองตอนส่ง comment ใหม่) และสถานะกำลังส่งอยู่ไหม
class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({
    super.key,
    required this.postId,
    this.highlightCommentId,
  });

  final String postId;

  /// ถ้าระบุ (มาจากการแตะแจ้งเตือนคอมเมนต์) จะเลื่อนไปที่คอมเมนต์นี้
  /// และไฮไลต์พื้นหลังให้เห็นชัดว่าเป็นอันไหน
  final String? highlightCommentId;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  static const _commonEmojis = [
    '😀',
    '😂',
    '😍',
    '🥰',
    '😎',
    '😭',
    '😡',
    '👍',
    '👎',
    '👏',
    '🙏',
    '🔥',
    '❤️',
    '🎉',
    '✨',
    '💯',
    '🤣',
    '😊',
    '🤔',
    '😮',
    '😢',
    '😴',
    '🤗',
    '🙌',
  ];
  final _controller = TextEditingController();
  final _inputFocusNode = FocusNode();
  final List<PickedMedia> _pendingMedia = [];
  bool _isSending = false;
  late Future<List<Comment>> _commentsFuture;

  /// key ติดไว้ที่คอมเมนต์ที่ต้องไฮไลต์ เพื่อสั่ง Scrollable.ensureVisible ไปหามัน
  final _highlightKey = GlobalKey();

  /// เลื่อนไปหาคอมเมนต์ที่ไฮไลต์แค่ครั้งเดียวพอ (กันเลื่อนซ้ำทุกครั้งที่ rebuild)
  bool _didScrollToHighlight = false;

  @override
  void initState() {
    super.initState();
    _commentsFuture = _loadComments();
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocusNode.dispose();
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

  Future<void> _sendContent(
    String content, {
    bool clearComposer = false,
    List<PickedMedia> attachments = const [],
  }) async {
    if (_isSending || (content.trim().isEmpty && attachments.isEmpty)) return;
    setState(() => _isSending = true);
    try {
      final uploaded = <MessageAttachment>[];
      final storage = ref.read(storageRepositoryProvider);
      for (final item in attachments) {
        final url = await storage.uploadMessageMedia(
          item.file,
          kind: item.kind,
        );
        uploaded.add(MessageAttachment(url: url, kind: item.kind));
      }
      final commentContent = MessageContent.encode(
        text: content.trim(),
        attachments: uploaded,
      );
      await ref
          .read(postRepositoryProvider)
          .addComment(postId: widget.postId, content: commentContent);
      // การส่งข้อความปกติล้างช่องพิมพ์ แต่เลือก GIF ส่งแยกทันทีและเก็บ
      // ข้อความร่างที่ผู้ใช้อาจกำลังพิมพ์ไว้ในช่องคอมเมนต์
      if (clearComposer) {
        _controller.clear();
        setState(() => _pendingMedia.clear());
      }
      await _refreshComments();
      // รีเฟรชฟีดหลักด้วย เพื่อให้ตัวเลข comment_count ใต้โพสต์ในฟีด
      // อัปเดตตามทันที แม้ว่าหน้าฟีดจะยังเปิดอยู่ข้างหลัง sheet นี้
      ref.invalidate(feedProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('คอมเมนต์ไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _send() => _sendContent(
    _controller.text.trim(),
    clearComposer: true,
    attachments: List.of(_pendingMedia),
  );

  /// ส่ง GIF จาก GIPHY โดยบันทึก URL ใน content รูปแบบเดิมที่รองรับอยู่แล้ว
  Future<void> _pickGif() async {
    final gifUrl = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const GiphyPickerSheet(),
    );
    if (gifUrl != null && mounted) await _sendContent(gifUrl);
  }

  /// เลือกรูปหรือวิดีโอจากคลังเครื่อง (แนบได้ไม่เกิน 4 ไฟล์ต่อคอมเมนต์)
  Future<void> _pickMedia() async {
    try {
      final picked = await pickMessageMedia(
        remaining: 4 - _pendingMedia.length,
      );
      if (!mounted || picked.isEmpty) return;
      setState(() => _pendingMedia.addAll(picked));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เลือกรูป/วิดีโอไม่สำเร็จ: ${friendlyError(e)}'),
        ),
      );
    }
  }

  /// เปิดตัวเลือก emoji ในแอป เพื่อให้ใช้งานได้สม่ำเสมอบน Android จริง
  Future<void> _openEmojiPicker() async {
    final emoji = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.all(16),
          shrinkWrap: true,
          itemCount: _commonEmojis.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemBuilder: (context, index) => InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).pop(_commonEmojis[index]),
            child: Center(
              child: Text(
                _commonEmojis[index],
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || emoji == null) return;
    final selection = _controller.selection;
    final start = selection.start < 0
        ? _controller.text.length
        : selection.start;
    final end = selection.end < 0 ? start : selection.end;
    _controller.value = _controller.value.copyWith(
      text: _controller.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
    _inputFocusNode.requestFocus();
  }

  /// เปิด dialog แก้ไขคอมเมนต์ มี TextField เติมข้อความเดิมไว้ให้แล้ว
  /// (รูปแบบเดียวกับ _editPost ใน feed_screen.dart)
  Future<void> _editComment(Comment comment) async {
    final parsedContent = comment.parsedContent;
    final controller = TextEditingController(text: parsedContent.text);

    final newContent = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('แก้ไขคอมเมนต์'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('บันทึก'),
          ),
        ],
      ),
    );

    if (newContent == null || newContent.isEmpty) return;

    try {
      await ref
          .read(postRepositoryProvider)
          .updateComment(
            commentId: comment.id,
            content: MessageContent.encode(
              text: newContent,
              attachments: parsedContent.attachments,
            ),
          );
      await _refreshComments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('แก้ไขคอมเมนต์ไม่สำเร็จ กรุณาลองใหม่')),
        );
      }
    }
  }

  /// ถามยืนยันก่อนลบเสมอ เพราะการลบคอมเมนต์กู้คืนไม่ได้
  Future<void> _deleteComment(Comment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบคอมเมนต์นี้?'),
        content: const Text('ลบแล้วไม่สามารถกู้คืนได้'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(postRepositoryProvider).deleteComment(comment.id);
      await _refreshComments();
      // comment_count ใต้โพสต์ในฟีดต้องลดลงด้วย เลยต้อง invalidate feedProvider
      // เหมือนตอนเพิ่มคอมเมนต์ใหม่
      ref.invalidate(feedProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบคอมเมนต์ไม่สำเร็จ กรุณาลองใหม่')),
        );
      }
    }
  }

  /// เปิดโปรไฟล์ของผู้คอมเมนต์ (ปิดแผงคอมเมนต์ไม่ได้ปิด กดย้อนกลับแล้วกลับมาที่คอมเมนต์เดิม)
  void _openProfile(BuildContext context, String userId) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ProfileScreen(userId: userId)));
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
                    final currentUserId =
                        Supabase.instance.client.auth.currentUser?.id;
                    // หลังวาดรายการเสร็จ เลื่อนไปที่คอมเมนต์ที่ต้องไฮไลต์ (ครั้งเดียว)
                    if (widget.highlightCommentId != null &&
                        !_didScrollToHighlight) {
                      _didScrollToHighlight = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        final ctx = _highlightKey.currentContext;
                        if (ctx != null) {
                          Scrollable.ensureVisible(
                            ctx,
                            duration: const Duration(milliseconds: 300),
                            alignment: 0.3,
                          );
                        }
                      });
                    }
                    return ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      // cacheExtent ใหญ่ = สร้างรายการนอกจอไว้ล่วงหน้า เพื่อให้
                      // คอมเมนต์ที่ไฮไลต์ (แม้อยู่ไกล) มี context ให้เลื่อนไปหาได้
                      // (ListView.builder ปกติสร้างเฉพาะที่อยู่ในจอ)
                      cacheExtent: 10000,
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        final isOwner = comment.authorId == currentUserId;
                        final isHighlighted =
                            comment.id == widget.highlightCommentId;
                        return Container(
                          key: isHighlighted ? _highlightKey : null,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          // คอมเมนต์ที่มาจากแจ้งเตือนพื้นหลังอ่อนสีหลัก
                          decoration: BoxDecoration(
                            color: isHighlighted
                                ? Theme.of(context).colorScheme.primary
                                      .withOpacity(0.12)
                                : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // รูปโปรไฟล์ผู้คอมเมนต์ (ไม่มีรูป -> ตัวอักษรแรกของชื่อ)
                              InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () =>
                                    _openProfile(context, comment.authorId),
                                child: UserAvatar(
                                  name: comment.authorDisplayName ?? '',
                                  url: comment.authorAvatarUrl,
                                  radius: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // แตะชื่อ = เปิดโปรไฟล์ผู้คอมเมนต์เช่นกัน
                                    InkWell(
                                      onTap: () => _openProfile(
                                        context,
                                        comment.authorId,
                                      ),
                                      child: Text(
                                        comment.authorDisplayName ?? 'ผู้ใช้',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    if (comment.parsedContent.text.isNotEmpty)
                                      Text(comment.parsedContent.text),
                                    for (final attachment
                                        in comment
                                            .parsedContent
                                            .attachments) ...[
                                      const SizedBox(height: 4),
                                      RemoteMediaView(attachment: attachment),
                                      if (attachment.kind == 'gif')
                                        const Text(
                                          'GIPHY',
                                          style: TextStyle(fontSize: 10),
                                        ),
                                    ],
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
                              // เมนู ⋮ โชว์เฉพาะคอมเมนต์ของตัวเอง
                              // (รูปแบบเดียวกับที่ทำไว้ใน feed_screen.dart
                              // สำหรับโพสต์)
                              if (isOwner)
                                PopupMenuButton<String>(
                                  iconSize: 18,
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _editComment(comment);
                                    } else if (value == 'delete') {
                                      _deleteComment(comment);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('แก้ไข'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('ลบ'),
                                    ),
                                  ],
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PendingMediaStrip(
                      media: _pendingMedia,
                      enabled: !_isSending,
                      onRemove: (index) =>
                          setState(() => _pendingMedia.removeAt(index)),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'ใช้อิโมจิ',
                          onPressed: _isSending ? null : _openEmojiPicker,
                          icon: const Icon(Icons.emoji_emotions_outlined),
                        ),
                        IconButton(
                          tooltip: 'เลือก GIF จาก GIPHY',
                          onPressed: _isSending ? null : _pickGif,
                          icon: const Icon(Icons.gif_box_outlined),
                        ),
                        IconButton(
                          tooltip: 'แนบรูปหรือวิดีโอสั้น',
                          onPressed: _isSending || _pendingMedia.length >= 4
                              ? null
                              : _pickMedia,
                          icon: const Icon(Icons.attach_file),
                        ),
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 112),
                            child: TextField(
                              controller: _controller,
                              focusNode: _inputFocusNode,
                              minLines: 1,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'แสดงความคิดเห็น...',
                                filled: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(20),
                                  ),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              ),
                              // กด enter ที่คีย์บอร์ดก็ส่ง comment ได้เลย ไม่ต้อง
                              // กดปุ่มส่งเสมอไป สะดวกกว่าตอนพิมพ์ด้วยคีย์บอร์ดจริง
                              onSubmitted: (_) => _isSending ? null : _send(),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _isSending ? null : _send,
                          icon: _isSending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send),
                        ),
                      ],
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
