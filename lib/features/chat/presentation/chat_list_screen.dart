// วางไฟล์นี้ที่: lib/features/chat/presentation/chat_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../application/chat_providers.dart';
import '../data/chat_models.dart';
import 'chat_screen.dart';
import 'new_chat_screen.dart';

/// หน้ารายการห้องแชท เปิดจากไอคอนแชทบน AppBar ของฟีด
class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  /// กด "แชทใหม่": เลือกผู้ใช้ -> ขอห้องจาก RPC -> เปิดห้อง
  Future<void> _startNewChat(BuildContext context, WidgetRef ref) async {
    final user = await Navigator.of(
      context,
    ).push<ChatUser>(MaterialPageRoute(builder: (_) => const NewChatScreen()));
    if (user == null || !context.mounted) return; // ผู้ใช้กดย้อนกลับเฉยๆ

    try {
      final convId = await ref
          .read(chatRepositoryProvider)
          .getOrCreateConversation(user.id);
      if (!context.mounted) return;
      await _openRoom(
        context,
        ref,
        convId,
        user.id,
        user.displayName,
        user.avatarUrl,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เปิดแชทไม่สำเร็จ: ${friendlyError(e)}')),
      );
    }
  }

  /// เปิดห้อง แล้วรีเฟรชรายการเมื่อกลับมา (ข้อความล่าสุด/สถานะอ่านจะอัปเดต)
  Future<void> _openRoom(
    BuildContext context,
    WidgetRef ref,
    String conversationId,
    String otherUserId,
    String title,
    String? avatarUrl, {
    String? nickname,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          conversationId: conversationId,
          otherUserId: otherUserId,
          title: title,
          avatarUrl: avatarUrl,
          nickname: nickname,
        ),
      ),
    );
    ref.invalidate(conversationsProvider);
    // กลับมาจากห้องแชท (อ่านแล้ว) -> อัปเดตเลขบนไอคอนแชทของฟีดด้วย
    ref.invalidate(chatUnreadCountProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(conversationsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('แชท')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startNewChat(context, ref),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('แชทใหม่'),
      ),
      // convs เป็น AsyncValue: .when แยกจัดการ 3 สถานะ โหลด/พลาด/สำเร็จ
      body: convs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'โหลดแชทไม่สำเร็จ\n${friendlyError(e)}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text('ยังไม่มีแชท กด "แชทใหม่" เพื่อเริ่มคุย'),
            );
          }
          // ลากลงเพื่อรีเฟรชรายการ (รายการยังไม่ live-update เอง)
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(conversationsProvider);
              await ref.read(conversationsProvider.future);
            },
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final c = list[i];
                return ListTile(
                  leading: UserAvatar(name: c.title, url: c.otherAvatarUrl),
                  title: Text(
                    c.title,
                    style: TextStyle(
                      fontWeight: c.hasUnread
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    c.lastMessage == null
                        ? 'ยังไม่มีข้อความ'
                        : (c.lastMessageGifUrl != null
                              ? 'ส่ง GIF'
                              : c.lastMessage!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // จุดสีฟ้า = มีข้อความที่ยังไม่อ่าน
                  trailing: c.hasUnread
                      ? Icon(Icons.circle, size: 10, color: scheme.primary)
                      : null,
                  onTap: () => _openRoom(
                    context,
                    ref,
                    c.id,
                    c.otherUserId,
                    c.otherDisplayName,
                    c.otherAvatarUrl,
                    nickname: c.nickname,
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
