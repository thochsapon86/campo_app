// วางไฟล์นี้ที่: lib/features/auth/presentation/auth_gate.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../application/auth_controller.dart';
import 'login_screen.dart';
import 'update_password_screen.dart';
import '../../shell/main_shell.dart';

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

        if (snapshot.hasData &&
            snapshot.data!.event == AuthChangeEvent.passwordRecovery) {
          return const UpdatePasswordScreen();
        }

        // currentUser จะ "ไม่ null" ถ้ามี session ที่ login ค้างอยู่
        // (ไม่ว่าจะเพิ่ง login หรือเป็น session เก่าที่ Supabase จำได้)
        final isLoggedIn = authRepository.currentUser != null;

        if (isLoggedIn) {
          // ตอนนี้มีหน้าฟีดจริงแล้ว เปลี่ยนจาก placeholder เดิมมาเป็น
          // MainShell ที่มี bottom navigation + ฟีดจริงที่ดึงจาก Supabase
          return const MainShell();
        }

        return const LoginScreen();
      },
    );
  }
}
