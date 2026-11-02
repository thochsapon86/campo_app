// วางไฟล์นี้ที่: lib/features/auth/presentation/login_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

/// หน้าเข้าสู่ระบบ ตาม mockup_login.png / mockup_login_locked.png
/// (ตัดปุ่ม "เข้าสู่ระบบด้วย Microsoft" ออกแล้วตามที่ตกลงกันไว้
/// ใช้ Email/Password ธรรมดา ไม่จำกัดโดเมนอีเมล)
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  // GlobalKey ผูกกับ Form widget เพื่อเรียก validate() ทุกช่องพร้อมกันได้
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    // ต้อง dispose controller ทุกตัวเอง ไม่งั้นจะเกิด memory leak
    // เพราะ TextEditingController ไม่ได้ถูกจัดการให้อัตโนมัติ
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // validate() จะรันเช็คทุกช่องในฟอร์ม ถ้าช่องไหนไม่ผ่านจะโชว์ข้อความแดง
    // ใต้ช่องนั้นอัตโนมัติ และ validate() จะคืนค่า false ทำให้ไม่ยิง
    // request ไป Supabase ทั้งที่ข้อมูลยังไม่ครบ
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(authControllerProvider.notifier)
        .login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  /// แปลงจำนวนวินาที (int) ให้เป็นรูปแบบ "นาที:วินาที" เช่น 180 -> "3:00"
  String _formatCountdown(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '$minutes:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // ref.watch ทำให้ widget นี้ rebuild ใหม่ทุกครั้งที่ AuthState เปลี่ยน
    // เช่น ตอนกำลังโหลด, ตอน error, หรือตอนตัวเลขนับถอยหลังขยับ
    final state = ref.watch(authControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // โลโก้แอพจริง — ไฟล์อยู่ที่ assets/images/app_logo.png
                  // (เดิมวาดสี่เหลี่ยมฟ้า + ตัว "C" เองใน Container แทนไปก่อน
                  // ตอนยังไม่มีไฟล์โลโก้จริง ตอนนี้เปลี่ยนมาใช้รูปจริงแล้ว)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      width: 72,
                      height: 72,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'เข้าสู่ระบบ',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  const Text('ยินดีต้อนรับ เข้าสู่ชุมชนการเรียนรู้ของคุณ'),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'อีเมล'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'กรุณากรอกอีเมล';
                      }
                      if (!value.contains('@')) {
                        return 'รูปแบบอีเมลไม่ถูกต้อง';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: true, // ซ่อนตัวอักษรรหัสผ่านเป็นจุดๆ
                    decoration: const InputDecoration(labelText: 'รหัสผ่าน'),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'กรุณากรอกรหัสผ่าน';
                      }
                      return null;
                    },
                  ),

                  // โชว์ข้อความ error หรือข้อความ lockout ใต้ฟอร์ม
                  // ถ้า isLocked อยู่ ให้โชว์ตัวนับถอยหลังแทนข้อความ error ปกติ
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.isLocked
                            ? 'ผิดครบ $kMaxFailedAttempts ครั้ง กรุณารอ '
                                  '${_formatCountdown(state.remainingLockSeconds)} นาที'
                            : state.errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordScreen(),
                        ),
                      ),
                      child: const Text('ลืมรหัสผ่าน?'),
                    ),
                  ),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      // ปิดปุ่มระหว่างกำลังโหลด หรือระหว่างถูกล็อกอยู่
                      // กันผู้ใช้กดซ้ำรัวๆ จนยิง request ซ้อนกันหลายรอบ
                      onPressed: (state.isLoading || state.isLocked)
                          ? null
                          : _submit,
                      child: state.isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('เข้าสู่ระบบ'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('ยังไม่มีบัญชีสมาชิก? '),
                      GestureDetector(
                        onTap: () {
                          // ล้าง error เก่าก่อนสลับไปหน้า Register เพื่อไม่ให้
                          // ข้อความ error ของหน้า Login ค้างไปโผล่ที่นั่น
                          ref
                              .read(authControllerProvider.notifier)
                              .clearError();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'สมัครสมาชิก',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
