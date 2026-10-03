// วางไฟล์นี้ที่: lib/features/feed/presentation/feed_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../post/application/post_providers.dart';
import '../../post/data/post_model.dart';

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

    return Scaffold(
      appBar: AppBar(title: const Text('Campo')),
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
              itemBuilder: (context, index) => _PostCard(post: posts[index]),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          // แสดง error ให้ผู้ใช้เห็นจริง พร้อมปุ่มลองใหม่ แทนที่จะปล่อยจอขาว
          // หรือ crash เงียบๆ (เช่น ตอน network หลุดระหว่างโหลดฟีด)
          //
          // DEBUG ชั่วคราว: โชว์ error.toString() ตรงๆ บนจอ เพื่อหาสาเหตุ
          // ตอนกำลังพัฒนา — ต้องลบ/ซ่อนออกก่อนส่งงานจริง เพราะไม่ควรโชว์
          // รายละเอียด exception ดิบๆ ให้ผู้ใช้ทั่วไปเห็น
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
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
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
/// จะทำในรอบถัดไป)
class _PostCard extends StatelessWidget {
  const _PostCard({required this.post});

  final Post post;

  /// แปลงเวลาเป็นข้อความแบบอ่านง่าย เช่น "5 นาทีที่แล้ว", "2 ชม.", "3 วัน"
  /// แทนการโชว์ timestamp เต็มรูปแบบที่อ่านยากและไม่เป็นธรรมชาติ
  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'เมื่อสักครู่';
    if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inHours < 24) return '${diff.inHours} ชม.';
    return '${diff.inDays} วัน';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary
                      .withOpacity(0.2),
                  child: Text(
                    // เอาตัวอักษรแรกของชื่อมาโชว์แทนรูปโปรไฟล์ไปก่อน
                    // (ยังไม่ทำระบบอัปโหลดรูปโปรไฟล์ในรอบนี้)
                    (post.authorDisplayName?.isNotEmpty ?? false)
                        ? post.authorDisplayName![0]
                        : '?',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.authorDisplayName ?? 'ผู้ใช้',
                        style: const TextStyle(fontWeight: FontWeight.bold),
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
            const SizedBox(height: 12),
            if (post.content != null && post.content!.isNotEmpty)
              Text(post.content!),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.favorite_border,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 4),
                Text('${post.likeCount}'),
                const SizedBox(width: 20),
                const Icon(Icons.mode_comment_outlined, size: 18),
                const SizedBox(width: 4),
                Text('${post.commentCount}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
