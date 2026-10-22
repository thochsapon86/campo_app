// วางไฟล์นี้ที่: lib/features/auth/data/auth_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

/// รวมฟังก์ชันที่คุยกับ Supabase Auth + ตาราง profiles ไว้ที่เดียว
/// เพื่อให้หน้าจอ (UI) ไม่ต้องรู้รายละเอียดการเรียก Supabase โดยตรง —
/// ถ้าวันหนึ่งต้องเปลี่ยนวิธีเชื่อม backend ก็แก้แค่ไฟล์นี้ไฟล์เดียว
/// ไม่ต้องไล่แก้ทุกหน้าจอที่เรียกใช้
class AuthRepository {
  final SupabaseClient _client = Supabase.instance.client;

  /// user ที่ login อยู่ตอนนี้ (เป็น null ถ้ายังไม่ได้ login)
  User? get currentUser => _client.auth.currentUser;

  /// stream ที่ยิง event ทุกครั้งที่สถานะ login เปลี่ยน (login/logout/token
  /// หมดอายุแล้ว refresh ให้อัตโนมัติ) ใช้ฟังใน main.dart เพื่อสลับหน้า
  /// Login <-> หน้า Feed ให้อัตโนมัติโดยไม่ต้องเช็คเองทุกจุด
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// สมัครสมาชิกใหม่ แล้วสร้างแถวในตาราง profiles ต่อทันทีในฟังก์ชันเดียว
  /// เพื่อให้ user ที่สมัครเสร็จมีโปรไฟล์พร้อมใช้งานเลย ไม่ต้องมีขั้นตอน
  /// "ตั้งค่าโปรไฟล์" แยกต่างหากอีกรอบ
  ///
  /// จะ throw AuthException ถ้า Supabase ปฏิเสธ (เช่น email ซ้ำ,
  /// รหัสผ่านสั้นเกินไป) ให้ตัวเรียก (controller) เป็นคน catch แล้วแปลง
  /// เป็นข้อความที่ผู้ใช้อ่านเข้าใจ
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
    required String studentCode,
    required String faculty,
    required String department,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      // ปกติไม่ควรเกิดขึ้นถ้า signUp ไม่ throw มาก่อน แต่กันไว้เผื่อ edge case
      throw const AuthException('สมัครสมาชิกไม่สำเร็จ กรุณาลองใหม่');
    }

    // สร้างโปรไฟล์ทันทีหลังสมัครสำเร็จ โดยใช้ user.id เป็น primary key
    // เดียวกับที่ตาราง profiles ผูกไว้กับ auth.users ผ่าน foreign key
    //
    // หมายเหตุ: role ตั้ง default เป็น 'student' ไปก่อน เพราะฟอร์มสมัคร
    // ปัจจุบัน (ตาม mockup) ใช้ช่อง "รหัสนักศึกษา/อาจารย์" ร่วมกัน ยังไม่มี
    // ตัวเลือกแยกว่าเป็นนักศึกษาหรืออาจารย์ — ถ้าต้องแยกจริงในอนาคต
    // ค่อยเพิ่ม dropdown เลือก role ในฟอร์มสมัครทีหลังได้
    await _client.from('profiles').insert({
      'id': user.id,
      'email': email,
      'username': studentCode,
      'display_name': displayName,
      'faculty': faculty,
      'department': department,
      'role': 'student',
    });
  }

  /// เข้าสู่ระบบด้วย email/password
  /// throw AuthException ถ้า email หรือรหัสผ่านไม่ถูกต้อง
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'campo://reset-password',
    );
  }

  Future<void> updatePassword({required String password}) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  /// ออกจากระบบ — Supabase จะล้าง session ที่เก็บไว้ในเครื่องให้อัตโนมัติ
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
