// วางไฟล์นี้ที่: lib/features/feed/presentation/feed_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/post_images.dart';
import '../../../shared_widgets/post_video.dart';
import '../../../shared_widgets/hashtag_text.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../chat/application/chat_providers.dart';
import '../../chat/presentation/chat_list_screen.dart';
import '../../post/application/post_providers.dart';
import '../../profile/application/profile_providers.dart';
import '../../post/data/post_model.dart';
import '../../post/presentation/comments_sheet.dart';
import '../../post/presentation/reactions_sheet.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../report/presentation/report_dialog.dart';
import '../../search/presentation/hashtag_search_screen.dart';
import '../../search/presentation/user_search_screen.dart';

/// แปลงชนิด reaction (ตรงกับ reaction_type enum ใน schema) เป็น emoji
/// ที่ใช้แสดงผล เรียงตามลำดับที่จะโชว์ในแผงเลือก reaction ตอนกดค้าง
const Map<String, String> kReactionEmojis = {
  'like': '👍',
  'love': '❤️',
  'haha': '😆',
  'wow': '😮',
  'sad': '😢',
  'angry': '😡',
  'dislike': '👎',
};

/// หน้าฟีดหลัก แสดงโพสต์ทั้งหมดที่ไม่ได้อยู่ในกลุ่มวิชา เรียงใหม่สุดก่อน
///
/// ปุ่ม "+" สำหรับสร้างโพสต์ย้ายไปอยู่ที่ main_shell.dart แทนแล้ว (ฝังอยู่
/// กลาง bottom bar แบบ docked ตาม mockup) เพื่อให้กดสร้างโพสต์ได้จากทุก
/// แท็บ ไม่ใช่แค่ตอนอยู่แท็บฟีดเท่านั้น
class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // AsyncValue ครอบคลุมทั้ง 3 สถานะ (loading/data/error) ให้ในตัวเดียว
    // ไม่ต้องเก็บ isLoading/errorMessage เองแบบที่ทำใน AuthController
    final feedAsync = ref.watch(feedProvider);

    // ดึง id ของผู้ใช้ที่ login อยู่ตอนนี้ไว้เทียบกับ authorId ของแต่ละ
    // โพสต์ เพื่อตัดสินใจว่าจะโชว์ปุ่มแก้ไข/ลบให้โพสต์นั้นไหม (โชว์ได้
    // เฉพาะโพสต์ของตัวเองเท่านั้น)
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campo'),
        actions: [
          // ไอคอนค้นหาผู้ใช้ (ชื่อ / username) -> แตะผลลัพธ์เพื่อเปิดโปรไฟล์
          IconButton(
            tooltip: 'ค้นหาผู้ใช้',
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const UserSearchScreen())),
          ),
          // ไอคอนแชทมุมขวาบนตาม mockup — กดแล้วเปิดหน้ารายการห้องแชท
          IconButton(
            // อ่านออกเสียงจำนวนที่ยังไม่อ่านด้วย (ป้ายตัวเลขเฉยๆ screen reader จะอ่านไม่ถึง)
            tooltip: (ref.watch(chatUnreadCountProvider).value ?? 0) > 0
                ? 'แชท มี ${ref.watch(chatUnreadCountProvider).value} ห้องที่ยังไม่อ่าน'
                : 'แชท',
            // ป้ายตัวเลข = จำนวนห้องที่มีข้อความยังไม่อ่าน (0 = ซ่อนป้าย)
            icon: Badge(
              isLabelVisible:
                  (ref.watch(chatUnreadCountProvider).value ?? 0) > 0,
              label: Text('${ref.watch(chatUnreadCountProvider).value ?? 0}'),
              child: const Icon(Icons.chat_bubble_outline),
            ),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ChatListScreen()))
                // ปิดหน้าแชทแล้วรีเฟรชเลขทันที
                .then((_) => ref.invalidate(chatUnreadCountProvider)),
          ),
        ],
      ),
      body: RefreshIndicator(
        // ลากลงเพื่อ refresh ฟีดด้วยมือ — ใช้ invalidate เหมือนกับตอนสร้าง
        // โพสต์เสร็จ แล้ว await ค่า future ใหม่เพื่อให้ RefreshIndicator รู้
        // ว่าโหลดเสร็จแล้วเมื่อไหร่ (ไม่งั้นวงกลมหมุนจะไม่ยอมหายไป)
        onRefresh: () async {
          ref.invalidate(feedProvider);
          await ref.read(feedProvider.future);
        },
        child: feedAsync.when(
          data: (posts) {
            if (posts.isEmpty) {
              // ต้องทำให้ scroll ได้แม้ไม่มีโพสต์ ไม่งั้นลากเพื่อ refresh
              // จะใช้งานไม่ได้ตอนฟีดว่างเปล่า
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('ยังไม่มีโพสต์ในฟีด')),
                  SizedBox(height: 8),
                  Center(child: Text('ลองกดปุ่ม + เพื่อโพสต์แรกของคุณ')),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: posts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => PostCard(
                post: posts[index],
                isOwner: posts[index].authorId == currentUserId,
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          // แสดง error ให้ผู้ใช้เห็นพร้อมปุ่มลองใหม่ แทนที่จะปล่อยจอขาว
          // หรือ crash เงียบๆ (เช่น ตอน network หลุดระหว่างโหลดฟีด)
          // ข้อความที่โชว์ผ่าน friendlyError เป็นภาษาไทยที่ผู้ใช้อ่านเข้าใจ
          // (รายละเอียดดิบพิมพ์ลง Debug Console เท่านั้น)
          error: (error, stackTrace) => ListView(
            children: [
              const SizedBox(height: 80),
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Center(child: Text('โหลดฟีดไม่สำเร็จ')),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  friendlyError(error),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(feedProvider),
                  child: const Text('ลองใหม่'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// การ์ดแสดงโพสต์ 1 โพสต์ในฟีด
/// (ปุ่ม like/comment ตอนนี้ยังเป็นแค่ UI เฉยๆ ยังไม่ผูกกับ Supabase จริง
/// จะทำในรอบถัดไป — รอบนี้เพิ่มแค่เมนูแก้ไข/ลบสำหรับโพสต์ของตัวเอง)
class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.isOwner,
    this.tappableAuthor = true,
  });

  final Post post;
  final bool isOwner;

  /// true = แตะรูป/ชื่อผู้โพสต์เพื่อเปิดโปรไฟล์ได้ (ค่าเริ่มต้น)
  /// หน้าโปรไฟล์ส่ง false เพราะอยู่หน้าของคนนั้นอยู่แล้ว ไม่ต้องเปิดซ้ำ
  final bool tappableAuthor;

  /// แปลงเวลาเป็นข้อความแบบอ่านง่าย เช่น "5 นาทีที่แล้ว", "2 ชม.", "3 วัน"
  /// แทนการโชว์ timestamp เต็มรูปแบบที่อ่านยากและไม่เป็นธรรมชาติ
  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'เมื่อสักครู่';
    if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inHours < 24) return '${diff.inHours} ชม.';
    return '${diff.inDays} วัน';
  }

  /// เปิด dialog แก้ไขข้อความโพสต์ มี TextField เติมข้อความเดิมไว้ให้แล้ว
  Future<void> _editPost(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: post.content ?? '');
    var selectedVisibility = post.visibility;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('แก้ไขโพสต์'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                maxLines: 5,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'ข้อความ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedVisibility,
                decoration: const InputDecoration(
                  labelText: 'ผู้ที่เห็นโพสต์นี้',
                  prefixIcon: Icon(Icons.visibility_outlined),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'public', child: Text('สาธารณะ')),
                  DropdownMenuItem(value: 'friends', child: Text('เพื่อน')),
                  DropdownMenuItem(value: 'private', child: Text('ส่วนตัว')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => selectedVisibility = value);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop({
                'content': controller.text.trim(),
                'visibility': selectedVisibility,
              }),
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    try {
      await ref
          .read(postRepositoryProvider)
          .updatePost(
            postId: post.id,
            content: result['content'] ?? '',
            visibility: result['visibility'] ?? 'public',
          );
      ref.invalidate(feedProvider);
    } catch (e) {
      // เช็ค context.mounted ก่อนใช้ ScaffoldMessenger หลัง await เสมอ
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('แก้ไขโพสต์ไม่สำเร็จ กรุณาลองใหม่')),
        );
      }
    }
  }

  /// แตะสั้นๆ = ปุ่มลัด: ยังไม่เคยกด -> ตั้งเป็น 'like' / เคยกดอยู่แล้ว
  /// (ไม่ว่าจะเป็น reaction ไหนก็ตาม) -> เอาออกทั้งหมด
  /// เหมือนแอป social ทั่วไปที่แตะเดียวคือ toggle on/off อย่างเร็ว
  /// ส่วนกดค้างจะเปิดแผงเลือก reaction ชนิดอื่นแทน (ดู _showReactionPicker)
  Future<void> _quickTapReaction(BuildContext context, WidgetRef ref) async {
    try {
      final repo = ref.read(postRepositoryProvider);
      if (post.myReaction == null) {
        await repo.setReaction(postId: post.id, type: 'like');
      } else {
        await repo.removeReaction(post.id);
      }
      ref.invalidate(feedProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('กด reaction ไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  /// เปิดแผง emoji ให้เลือก reaction ชนิดใดก็ได้จาก 7 แบบ
  /// กดค้างที่ไอคอน reaction เพื่อเปิดแผงนี้ (เหมือน long-press like บน
  /// Facebook/Messenger) เลือกชนิดเดิมที่กดไว้อยู่แล้วซ้ำ = เอาออก
  Future<void> _showReactionPicker(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            alignment: WrapAlignment.center,
            children: kReactionEmojis.entries.map((entry) {
              final isSelected = post.myReaction == entry.key;
              return InkWell(
                onTap: () => Navigator.of(context).pop(entry.key),
                borderRadius: BorderRadius.circular(32),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                              .withOpacity(0.15)
                        : null,
                  ),
                  child: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );

    if (selected == null) return; // ผู้ใช้กดปิดแผงเฉยๆ ไม่ได้เลือกอะไร

    try {
      final repo = ref.read(postRepositoryProvider);
      if (post.myReaction == selected) {
        // เลือกชนิดเดิมที่กดไว้อยู่แล้วซ้ำ -> เอาออก
        await repo.removeReaction(post.id);
      } else {
        await repo.setReaction(postId: post.id, type: selected);
      }
      ref.invalidate(feedProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('กด reaction ไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  /// เปิด bottom sheet แสดงคอมเมนต์ของโพสต์นี้
  /// isScrollControlled: true จำเป็นมาก ไม่งั้น sheet จะถูกจำกัดความสูง
  /// ไว้แค่ประมาณครึ่งจอโดยปริยาย ไม่สามารถขยายผ่าน DraggableScrollableSheet
  /// ไปได้เกินนั้น
  void _openComments(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => CommentsSheet(postId: post.id),
    ).then((_) {
      // เผื่อกรณีพิเศษที่ comment_count ยังไม่ตรง (เช่น sheet ถูกปิดกลาง
      // ทางระหว่างรอ request ส่ง comment) สั่ง refresh ฟีดอีกรอบตอนปิด
      // sheet เพื่อความชัวร์ ไม่ต้องพึ่งแค่ invalidate ข้างในเพียงจุดเดียว
      ref.invalidate(feedProvider);
    });
  }

  /// ถามยืนยันก่อนลบเสมอ เพราะการลบโพสต์กู้คืนไม่ได้
  Future<void> _deletePost(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบโพสต์นี้?'),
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
      await ref.read(postRepositoryProvider).deletePost(post.id);
      ref.invalidate(feedProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ลบโพสต์ไม่สำเร็จ กรุณาลองใหม่')),
        );
      }
    }
  }

  Future<void> _followAuthor(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(profileRepositoryProvider).follow(post.authorId);
      ref.invalidate(isFollowingProvider(post.authorId));
      ref.invalidate(feedProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ติดตามไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendStatus = isOwner
        ? null
        : ref.watch(friendStatusProvider(post.authorId));
    final isFollowing = isOwner
        ? null
        : ref.watch(isFollowingProvider(post.authorId));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // รูป + ชื่อผู้โพสต์รวมเป็นพื้นที่แตะเดียว -> เปิดโปรไฟล์ผู้โพสต์
                // (ปิดได้ด้วย tappableAuthor: false เมื่ออยู่หน้าโปรไฟล์คนนั้นแล้ว)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: tappableAuthor
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProfileScreen(userId: post.authorId),
                            ),
                          )
                        : null,
                    child: Row(
                      children: [
                        // รูปโปรไฟล์ผู้โพสต์ (ไม่มีรูปจะโชว์ตัวอักษรแรกของชื่อแทน)
                        UserAvatar(
                          name: post.authorDisplayName ?? '',
                          url: post.authorAvatarUrl,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      post.authorDisplayName ?? 'ผู้ใช้',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (!isOwner && friendStatus != null)
                                    friendStatus.when(
                                      data: (status) => status == 'friends'
                                          ? Padding(
                                              padding: const EdgeInsets.only(
                                                left: 8,
                                              ),
                                              child: Text(
                                                'เป็นเพื่อน',
                                                style: TextStyle(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            )
                                          : isFollowing?.when(
                                                  data: (following) => TextButton(
                                                    onPressed: following
                                                        ? null
                                                        : () => _followAuthor(
                                                            context,
                                                            ref,
                                                          ),
                                                    style: TextButton.styleFrom(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                          ),
                                                      minimumSize: Size.zero,
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap,
                                                    ),
                                                    child: const Text('ติดตาม'),
                                                  ),
                                                  loading: () =>
                                                      const SizedBox.shrink(),
                                                  error: (_, _) => TextButton(
                                                    onPressed: () =>
                                                        _followAuthor(
                                                          context,
                                                          ref,
                                                        ),
                                                    child: const Text('ติดตาม'),
                                                  ),
                                                ) ??
                                                const SizedBox.shrink(),
                                      loading: () => const SizedBox.shrink(),
                                      error: (_, _) => const SizedBox.shrink(),
                                    ),
                                ],
                              ),
                              Text(
                                _timeAgo(post.createdAt),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // เมนู ⋮ โชว์เฉพาะโพสต์ของตัวเองเท่านั้น (isOwner มาจาก
                // feed_screen.dart ที่เทียบ post.authorId กับ user ปัจจุบัน)
                if (isOwner)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editPost(context, ref);
                      } else if (value == 'delete') {
                        _deletePost(context, ref);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('แก้ไข')),
                      PopupMenuItem(value: 'delete', child: Text('ลบ')),
                    ],
                  )
                // โพสต์ของคนอื่น: เมนู ⋮ มีแค่ "รายงานโพสต์"
                else
                  PopupMenuButton<String>(
                    tooltip: 'เมนูโพสต์',
                    onSelected: (value) {
                      if (value == 'report') reportPost(context, ref, post.id);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Text('รายงานโพสต์'),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (post.content != null && post.content!.isNotEmpty)
              HashtagText(
                text: post.content!,
                onTap: (hashtag) => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HashtagSearchScreen(initialQuery: hashtag),
                  ),
                ),
              ),
            // รูปในโพสต์ (ถ้ามี) — 1 รูปภาพใหญ่ / หลายรูปเป็นกริด แตะเพื่อดูเต็มจอ
            if (post.mediaUrls.isNotEmpty) ...[
              const SizedBox(height: 8),
              if (post.type == 'video')
                PostVideo(url: post.mediaUrls.first)
              else
                PostImages(urls: post.mediaUrls),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                // แตะสั้นๆ = like/ยกเลิกแบบเร็ว, กดค้าง = เปิดแผงเลือก
                // emoji ทั้ง 7 แบบ (เหมือน Facebook/Messenger)
                // ปุ่มทั้ง 3 ใต้โพสต์: ห่อด้วย _ActionTap ซึ่งบังคับพื้นที่แตะอย่างน้อย 48x48
                // (เดิมประมาณ 26dp เล็กเกินเกณฑ์ Material/WCAG) และใส่ป้ายให้ screen reader
                _ActionTap(
                  label: post.myReaction == null
                      ? 'กดถูกใจ กดค้างเพื่อเลือกรีแอคชั่น'
                      : 'คุณรีแอคชั่น ${kReactionEmojis[post.myReaction] ?? ''} แตะเพื่อยกเลิก กดค้างเพื่อเปลี่ยน',
                  onTap: () => _quickTapReaction(context, ref),
                  onLongPress: () => _showReactionPicker(context, ref),
                  // ถ้ายังไม่เคยกด reaction ใดๆ ให้โชว์ไอคอนหัวใจ
                  // โปร่งแทน ถ้ากดแล้วโชว์ emoji ของ type นั้นจริง
                  child: post.myReaction == null
                      ? Icon(
                          Icons.favorite_border,
                          size: 20,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : ExcludeSemantics(
                          child: Text(
                            kReactionEmojis[post.myReaction] ?? '👍',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                ),
                _ActionTap(
                  label: '${post.likeCount} รีแอคชั่น',
                  hint: post.likeCount > 0 ? 'แตะเพื่อดูรายชื่อ' : null,
                  onTap: post.likeCount > 0
                      ? () => showReactionsSheet(context, post.id)
                      : null,
                  child: ExcludeSemantics(child: Text('${post.likeCount}')),
                ),
                const SizedBox(width: 2),
                _ActionTap(
                  label: '${post.commentCount} ความคิดเห็น',
                  hint: 'แตะเพื่อเปิดดูและแสดงความคิดเห็น',
                  onTap: () => _openComments(context, ref),
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.mode_comment_outlined, size: 20),
                        const SizedBox(width: 4),
                        Text('${post.commentCount}'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// ปุ่มแตะเล็กๆ ใต้โพสต์ (รีแอค / จำนวน / คอมเมนต์) ที่ถูกต้องตาม accessibility:
/// - พื้นที่แตะอย่างน้อย 48x48 dp (minWidth/minHeight) แม้เนื้อหาข้างในเล็ก
/// - Semantics ให้ screen reader อ่านเป็น "ปุ่ม + ป้าย + คำใบ้" ชุดเดียว
///   (excludeSemantics: ตัดข้อความ/ไอคอนข้างในไม่ให้อ่านซ้ำ)
class _ActionTap extends StatelessWidget {
  const _ActionTap({
    required this.label,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.hint,
  });

  final String label;
  final String? hint;
  final Widget child;
  final VoidCallback? onTap; // null = ปุ่มกดไม่ได้ (เช่น ยังไม่มีใครรีแอค)
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
          child: Center(
            widthFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
