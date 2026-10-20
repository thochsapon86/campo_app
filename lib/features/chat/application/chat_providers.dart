// วางไฟล์นี้ที่: lib/features/chat/application/chat_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/chat_models.dart';
import '../data/chat_repository.dart';

/// instance เดียวของ ChatRepository ให้ทุกหน้าใช้ร่วมกัน
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepository(),
);

/// รายการห้องแชทของฉัน (โหลดครั้งเดียว ต้อง ref.invalidate เพื่อรีเฟรช)
/// autoDispose: ออกจากหน้ารายการแล้วทิ้ง พอกลับมาจะโหลดสดใหม่เสมอ
final conversationsProvider =
    FutureProvider.autoDispose<List<ChatConversation>>((ref) {
      return ref.watch(chatRepositoryProvider).fetchConversations();
    });

/// จำนวนห้องแชทที่มีข้อความยังไม่อ่าน ใช้ทำป้ายเลขบนไอคอนแชทที่ AppBar ของฟีด
/// ไม่ใช้ autoDispose เพราะต้องมีค่าอยู่ตลอดตอนอยู่หน้าฟีด
final chatUnreadCountProvider = FutureProvider<int>((ref) async {
  final list = await ref.watch(chatRepositoryProvider).fetchConversations();
  return list.where((c) => c.hasUnread).length;
});

/// ตัวซิงก์แชทให้สด — MainShell ref.watch ไว้ตัวเดียว
/// ฟัง Realtime ตาราง messages (RLS ทำให้เห็นเฉพาะห้องที่เราอยู่) + timer สำรอง 20 วิ
/// มีข้อความเข้า -> โหลดจำนวนยังไม่อ่านและรายการห้องใหม่
final chatLiveSyncProvider = Provider<void>((ref) {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return;

  void refresh() {
    ref.invalidate(chatUnreadCountProvider);
    ref.invalidate(conversationsProvider);
  }

  final channel = client
      .channel('chat-unread')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'messages',
        callback: (_) => refresh(),
      )
      .subscribe();

  final timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh());

  ref.onDispose(() {
    timer.cancel();
    client.removeChannel(channel);
  });
});

/// สตรีมข้อความของห้องหนึ่งๆ — .family ใช้รับ conversationId เป็นพารามิเตอร์
/// แต่ละห้องจึงมี stream ของตัวเอง และปิดการเชื่อมต่ออัตโนมัติเมื่อออกจากห้อง
final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, conversationId) {
      return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
    });

/// เวลาอ่านล่าสุดของอีกฝ่าย แยกจากสตรีมข้อความเพราะเก็บใน participant row
final peerLastReadAtProvider = FutureProvider.autoDispose
    .family<DateTime?, String>((ref, conversationId) {
      return ref
          .watch(chatRepositoryProvider)
          .fetchOtherParticipantLastReadAt(conversationId);
    });
