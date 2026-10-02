// วางไฟล์นี้ที่: lib/features/auth/presentation/auth_gate.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_controller.dart';
import 'login_screen.dart';

/// Widget ตัวนี้คือ "ประตู" ของแอปทั้งหมด คอยฟังสถานะ login จาก Supabase
/// ตลอดเวลา แล้วตัดสินใจเองว่าควรแสดงหน้า Login หรือหน้า Feed (แอปจริง)
///
/// ใช้แทนการเช็ค "login อยู่ไหม" ด้วยมือในหลายๆ จุดของแอป เพราะ Widget นี้
/// จะ rebuild ให้อัตโนมัติทุกครั้งที่สถานะ login เปลี่ยน (login สำเร็จ,
/// logout, หรือ session หมดอายุ) โดยไม่ต้องสั่ง Navigator.push/pop เอง
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRepository = ref.watch(authRepositoryProvider);

    return StreamBuilder<AuthState>(
      // ฟัง stream การเปลี่ยนแปลงสถานะ login จาก Supabase โดยตรง
      stream: authRepository.authStateChanges,
      builder: (context, snapshot) {
        // ระหว่างที่ stream ยังไม่ส่ง event แรกมา (เช่น ตอนเพิ่งเปิดแอป
        // แล้วกำลังเช็ค session เก่าที่เคยบันทึกไว้ในเครื่อง) ให้โชว์ loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // currentUser จะ "ไม่ null" ถ้ามี session ที่ login ค้างอยู่
        // (ไม่ว่าจะเพิ่ง login หรือเป็น session เก่าที่ Supabase จำได้)
        final isLoggedIn = authRepository.currentUser != null;

        if (isLoggedIn) {
          // TODO(week3): เปลี่ยนเป็นหน้า Feed จริงเมื่อทำ Feed เสร็จแล้ว
          // ตอนนี้ใส่ placeholder ไว้ก่อนเพื่อยืนยันว่า flow login ทำงานถูก
          return const _FeedPlaceholder();
        }

        return const LoginScreen();
      },
    );
  }
}

/// หน้าจอชั่วคราวไว้ยืนยันว่า login สำเร็จแล้วจริง — ลบทิ้งตอนทำหน้า Feed
/// จริงเสร็จ (มีปุ่ม logout ไว้ทดสอบ flow ออกจากระบบด้วยในตัว)
class _FeedPlaceholder extends ConsumerWidget {
  const _FeedPlaceholder();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(authRepositoryProvider);
    final email = repository.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Campo')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('✅ Login สำเร็จ: $email'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => repository.signOut(),
              child: const Text('ออกจากระบบ'),
            ),
          ],
        ),
      ),
    );
  }
}
