// วางไฟล์นี้ที่: lib/features/auth/data/auth_repository.dart
import 'package:flutter/foundation.dart';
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

  Future<bool> isUsernameAvailable(String username) async {
    final row = await _client
        .from('profiles')
        .select('id')
        .eq('username', username.trim())
        .maybeSingle();
    return row == null;
  }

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
      data: {
        'display_name': displayName,
        'username': studentCode,
        'faculty': faculty,
        'department': department,
      },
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
    try {
      await _insertProfile(
        userId: user.id,
        email: email,
        displayName: displayName,
        username: studentCode,
        faculty: faculty,
        department: department,
      );
    } catch (_) {
      // เมื่อเปิด Confirm email เอาไว้ signUp จะยังไม่มี session จึงอาจติด
      // RLS ตอนสร้าง profiles การสร้างซ้ำจะทำหลังผู้ใช้ยืนยันอีเมลและ login
      // ผ่าน ensureProfile() แทน
      if (response.session != null) rethrow;
    }
  }

  /// เข้าสู่ระบบด้วย email/password
  /// throw AuthException ถ้า email หรือรหัสผ่านไม่ถูกต้อง
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
    await ensureProfile();
  }

  Future<void> ensureProfile() async {
    final user = currentUser;
    if (user == null) return;

    final existing = await _client
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();
    if (existing != null) return;

    final metadata = user.userMetadata ?? <String, dynamic>{};
    final email = user.email ?? '';
    final fallbackUsername = 'user_${user.id.substring(0, 8)}';
    final preferredUsername =
        (metadata['username'] as String?)?.trim().isNotEmpty == true
        ? (metadata['username'] as String).trim()
        : fallbackUsername;
    final displayName =
        (metadata['display_name'] as String?)?.trim().isNotEmpty == true
        ? (metadata['display_name'] as String).trim()
        : (email.split('@').first.isEmpty ? 'ผู้ใช้' : email.split('@').first);
    try {
      await _insertProfile(
        userId: user.id,
        email: email,
        username: preferredUsername,
        displayName: displayName,
        faculty: (metadata['faculty'] as String?) ?? 'ไม่ระบุ',
        department: (metadata['department'] as String?) ?? 'ไม่ระบุ',
      );
    } on PostgrestException catch (e) {
      if (e.code != '23505' || preferredUsername == fallbackUsername) rethrow;
      await _insertProfile(
        userId: user.id,
        email: email,
        username: fallbackUsername,
        displayName: displayName,
        faculty: (metadata['faculty'] as String?) ?? 'ไม่ระบุ',
        department: (metadata['department'] as String?) ?? 'ไม่ระบุ',
      );
    }
  }

  Future<void> _insertProfile({
    required String userId,
    required String email,
    required String username,
    required String displayName,
    required String faculty,
    required String department,
  }) async {
    await _client.from('profiles').insert({
      'id': userId,
      'email': email,
      'username': username,
      'display_name': displayName,
      'faculty': faculty,
      'department': department,
      'role': 'student',
    });
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    // Browser users must return to a real Flutter Web URL. Mobile builds keep
    // using the custom scheme configured in Android/iOS.
    final redirectTo = kIsWeb
        ? Uri.base
              .replace(
                path: '/reset-password',
                queryParameters: const <String, String>{},
                fragment: '',
              )
              .toString()
        : 'campo://reset-password';

    await _client.auth.resetPasswordForEmail(email, redirectTo: redirectTo);
  }

  Future<void> updatePassword({required String password}) async {
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  /// Requests an email change for the currently authenticated user.
  ///
  /// Supabase may require the user to click a confirmation link sent to the
  /// new address before that address becomes the login email. The repository
  /// deliberately keeps this method free of UI logic so every screen can use
  /// the same authentication behavior.
  Future<void> updateEmail({required String email}) async {
    await _client.auth.updateUser(UserAttributes(email: email));
  }

  /// ออกจากระบบ — Supabase จะล้าง session ที่เก็บไว้ในเครื่องให้อัตโนมัติ
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
