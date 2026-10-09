// วางไฟล์นี้ที่: lib/features/chat/application/chat_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// สตรีมข้อความของห้องหนึ่งๆ — .family ใช้รับ conversationId เป็นพารามิเตอร์
/// แต่ละห้องจึงมี stream ของตัวเอง และปิดการเชื่อมต่ออัตโนมัติเมื่อออกจากห้อง
final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, conversationId) {
      return ref.watch(chatRepositoryProvider).watchMessages(conversationId);
    });
