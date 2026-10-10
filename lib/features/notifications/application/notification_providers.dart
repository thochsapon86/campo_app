// วางไฟล์นี้ที่: lib/features/notifications/application/notification_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/notification_model.dart';
import '../data/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(),
);

/// รายการแจ้งเตือน (โหลดด้วย FutureProvider แล้ว ref.invalidate เพื่อรีเฟรช)
/// ไม่ใช้ autoDispose: ป้ายตัวเลขบนแท็บต้องอ่านค่านี้ได้ตลอด แม้ผู้ใช้
/// ไม่ได้เปิดหน้าแจ้งเตือนอยู่
final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  return ref.watch(notificationRepositoryProvider).fetchNotifications();
});

/// จำนวนแจ้งเตือนที่ยังไม่อ่าน — "คำนวณจากรายการที่โหลดมาแล้ว" โดยตรง
/// (ไม่พึ่ง Realtime stream แยกอีกตัว) จึงตรงกับที่เห็นในหน้ารายการเสมอ
/// ระหว่างโหลดครั้งแรก/เกิด error คืน 0 (ไม่โชว์ป้าย)
final unreadCountProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).value;
  if (list == null) return 0;
  return list.where((n) => !n.isRead).length;
});

/// ตัวซิงก์แจ้งเตือนให้สดอยู่เสมอ — ให้ MainShell ref.watch ไว้ตัวเดียว
/// ทำ 2 อย่าง:
/// 1) ฟัง Realtime (postgres_changes) ของตาราง notifications เฉพาะของเรา
///    มีอะไรเปลี่ยนก็สั่งโหลดรายการใหม่
/// 2) Timer สำรองทุก 20 วินาที เผื่อ Realtime หลุด/ไม่ส่งมา (เช่น เน็ตสลับ)
///    ป้ายตัวเลขจะได้ไม่ค้างเก่านาน
final notificationLiveSyncProvider = Provider<void>((ref) {
  final client = Supabase.instance.client;
  final myId = client.auth.currentUser?.id;
  if (myId == null) return;

  final channel = client
      .channel('notifications-$myId')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: myId,
        ),
        callback: (_) => ref.invalidate(notificationsProvider),
      )
      .subscribe();

  final timer = Timer.periodic(
    const Duration(seconds: 20),
    (_) => ref.invalidate(notificationsProvider),
  );

  // เลิกฟัง/เลิก timer เมื่อ provider ถูกทำลาย (เช่น logout) กัน leak
  ref.onDispose(() {
    timer.cancel();
    client.removeChannel(channel);
  });
});
