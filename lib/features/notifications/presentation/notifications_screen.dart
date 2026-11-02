// วางไฟล์นี้ที่: lib/features/notifications/presentation/notifications_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../post/presentation/post_detail_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../profile/presentation/friend_requests_screen.dart';
import '../application/notification_providers.dart';
import '../data/notification_model.dart';

/// แท็บ "แจ้งเตือน" — รายการแจ้งเตือนในแอป
/// ลบได้ 3 วิธี: ปัดรายการ (มือถือ), กดปุ่มถังขยะท้ายรายการ (ทุกแพลตฟอร์ม),
/// หรือเมนู ⋮ > ลบทั้งหมด
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'เมื่อสักครู่';
    if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
    if (diff.inHours < 24) return '${diff.inHours} ชม.';
    return '${diff.inDays} วัน';
  }

  IconData _icon(String type) {
    switch (type) {
      case 'reaction':
        return Icons.favorite;
      case 'comment':
        return Icons.mode_comment;
      case 'follow':
        return Icons.person_add;
      case 'friend_request':
        return Icons.person_add_alt_1;
      default:
        return Icons.notifications;
    }
  }

  /// แตะแจ้งเตือน: ทำเครื่องหมายว่าอ่านแล้ว แล้วถ้าเป็นคอมเมนต์เปิดคอมเมนต์ของโพสต์นั้น
  Future<void> _onTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    final repo = ref.read(notificationRepositoryProvider);
    if (!n.isRead) {
      await repo.markAsRead(n.id);
      ref.invalidate(notificationsProvider);
    }
    // ติดตาม -> เปิดโปรไฟล์คนที่มาติดตามเรา
    if (n.type == 'follow' && n.actorId != null && context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProfileScreen(userId: n.actorId)),
      );
      return;
    }
    if (n.type == 'friend_request' && context.mounted) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const FriendRequestsScreen()));
      return;
    }
    // รีแอคชั่น/คอมเมนต์ -> ไปหน้าโพสต์นั้น (follow ไม่มี refId จึงไม่ไปไหน)
    // คอมเมนต์: เปิดแผงคอมเมนต์ทันทีและไฮไลต์คอมเมนต์ที่เกิดขึ้น
    if ((n.type == 'reaction' || n.type == 'comment') &&
        n.refId != null &&
        context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PostDetailScreen(
            postId: n.refId!,
            openComments: n.type == 'comment',
            highlightCommentId: n.commentId,
          ),
        ),
      );
    }
  }

  /// ลบแจ้งเตือน 1 รายการ (ใช้ร่วมกันทั้งปุ่มถังขยะและการปัด)
  /// ถ้าลบไม่สำเร็จ (เช่น ยังไม่ได้รัน SQL policy delete) จะโหลดรายการใหม่
  /// เพื่อให้รายการที่ลบไม่ได้กลับมาโชว์ตามจริง พร้อมบอกผู้ใช้
  Future<void> _deleteOne(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    try {
      await ref.read(notificationRepositoryProvider).delete(n.id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ลบไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      // สำเร็จหรือไม่ก็โหลดใหม่ เพื่อให้หน้าจอตรงกับข้อมูลจริงเสมอ
      ref.invalidate(notificationsProvider);
    }
  }

  /// ลบทั้งหมด — ถามยืนยันก่อนเสมอ เพราะลบแล้วกู้คืนไม่ได้
  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบแจ้งเตือนทั้งหมด?'),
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
            child: const Text('ลบทั้งหมด'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(notificationRepositoryProvider).deleteAll();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ลบไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      ref.invalidate(notificationsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // การรีเฟรชอัตโนมัติ (Realtime + timer) ทำที่ notificationLiveSyncProvider
    // ซึ่ง MainShell ดูแลอยู่แล้ว หน้านี้แค่ watch รายการมาแสดง
    final async = ref.watch(notificationsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('แจ้งเตือน'),
        actions: [
          IconButton(
            tooltip: 'คำขอเป็นเพื่อน',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FriendRequestsScreen()),
            ),
          ),
          // เมนู ⋮ รวมคำสั่งที่ทำกับทั้งรายการ
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'read_all') {
                await ref.read(notificationRepositoryProvider).markAllAsRead();
                ref.invalidate(notificationsProvider);
              } else if (value == 'delete_all') {
                _deleteAll(context, ref);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'read_all', child: Text('อ่านทั้งหมด')),
              PopupMenuItem(value: 'delete_all', child: Text('ลบทั้งหมด')),
            ],
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'โหลดแจ้งเตือนไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            // ใช้ ListView เพื่อให้ลากรีเฟรชได้แม้รายการว่าง
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(notificationsProvider);
                await ref.read(notificationsProvider.future);
              },
              child: ListView(
                children: const [
                  SizedBox(height: 160),
                  Center(child: Text('ยังไม่มีแจ้งเตือน')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsProvider);
              await ref.read(notificationsProvider.future);
            },
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = list[i];
                // ปัดซ้าย/ขวาเพื่อลบ — พื้นหลังแดงอ่อนมีไอคอนถังขยะให้รู้ว่ากำลังลบ
                return Dismissible(
                  key: ValueKey(n.id),
                  background: Container(
                    color: scheme.error.withOpacity(0.2),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 16),
                    child: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                  secondaryBackground: Container(
                    color: scheme.error.withOpacity(0.2),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    child: Icon(Icons.delete_outline, color: scheme.error),
                  ),
                  onDismissed: (_) => _deleteOne(context, ref, n),
                  child: ListTile(
                    // แจ้งเตือนที่ยังไม่อ่านพื้นหลังอ่อนสีหลัก
                    tileColor: n.isRead
                        ? null
                        : scheme.primary.withOpacity(0.08),
                    leading: CircleAvatar(
                      backgroundColor: scheme.primary.withOpacity(0.15),
                      child: Icon(
                        _icon(n.type),
                        color: scheme.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      n.message,
                      style: TextStyle(
                        fontWeight: n.isRead
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(_timeAgo(n.createdAt)),
                    // ปุ่มถังขยะ: ทางลบที่เห็นชัดและกดได้ทุกแพลตฟอร์ม (เว็บ/เดสก์ท็อป
                    // ที่ปัดไม่สะดวก)
                    trailing: IconButton(
                      tooltip: 'ลบ',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteOne(context, ref, n),
                    ),
                    onTap: () => _onTap(context, ref, n),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
