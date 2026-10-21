// วางไฟล์นี้ที่: lib/features/auth/presentation/register_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';

/// Formatter ใส่ขีดอัตโนมัติให้ตรงรูปแบบรหัสนักศึกษาของ รมทธ.
/// เช่น "116710903023-2" (12 หลัก + ขีด + เลขตรวจสอบ 1 หลัก)
///
/// ถ้าพิมพ์มีตัวอักษรปนมา (เช่นรหัสอาจารย์แบบ T001234) จะปล่อยผ่านไม่ยุ่ง
/// กับข้อความเลย เพราะ mask นี้ออกแบบมาสำหรับรหัสนักศึกษาที่เป็นตัวเลข
/// ล้วนเท่านั้น ไม่ใช่ทุกคนในมหาลัยที่มีรหัสเป็นตัวเลข 13 หลักแบบนี้
class StudentCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;

    // เจอตัวอักษรปนอยู่ -> ถือว่าเป็นรหัสอาจารย์ ไม่ต้อง auto-format
    if (RegExp(r'[A-Za-zก-๙]').hasMatch(text)) {
      return newValue;
    }

    // ดึงเฉพาะตัวเลขออกมา (ตัดขีดที่พิมพ์เองทิ้ง จะใส่ขีดให้ใหม่เอง)
    final digitsOnly = text.replaceAll(RegExp(r'[^0-9]'), '');
    // จำกัดไม่เกิน 13 หลัก (12 หลักแรก + เลขตรวจสอบ 1 หลัก)
    final limited = digitsOnly.length > 13
        ? digitsOnly.substring(0, 13)
        : digitsOnly;

    final formatted = limited.length <= 12
        ? limited
        : '${limited.substring(0, 12)}-${limited.substring(12)}';

    return TextEditingValue(
      text: formatted,
      // วางเคอร์เซอร์ไว้ท้ายสุดเสมอ เพราะผู้ใช้พิมพ์ต่อท้ายตามปกติ
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// หน้าสมัครสมาชิก ตาม mockup_reg.png
/// (ตัดปุ่ม "สมัครด้วย Microsoft" ออกแล้ว เหลือสมัครด้วย Email/Password
/// อย่างเดียวตามที่ตกลงกันไว้)
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // แยก controller ให้ครบทุกช่องตามฟอร์มใน mockup เพื่ออ่านค่าตอนกด
  // "สร้างบัญชี" และเพื่อให้ validator ของช่องรหัสผ่านยืนยัน เทียบกับ
  // ค่าล่าสุดในช่องรหัสผ่านได้ตลอดเวลา
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _facultyController = TextEditingController();
  final _departmentController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // Checkbox ไม่มี validator ในตัวเหมือน TextFormField เลยต้องเก็บสถานะ
  // แยกเองด้วยตัวแปรธรรมดา แล้วเช็คเองตอนกดปุ่มสร้างบัญชี
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _codeController.dispose();
    _facultyController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณายอมรับข้อตกลงการใช้งานก่อน')),
      );
      return;
    }

    final success = await ref
        .read(authControllerProvider.notifier)
        .register(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          confirmPassword: _confirmController.text,
          displayName: _nameController.text.trim(),
          studentCode: _codeController.text.trim(),
          faculty: _facultyController.text.trim(),
          department: _departmentController.text.trim(),
        );

    // เช็ค mounted ก่อนใช้ context เสมอ หลัง await เพราะถ้าผู้ใช้กดปิด
    // หน้าจอนี้ไปแล้วระหว่างรอ Supabase ตอบกลับ context จะไม่ valid อีกต่อไป
    // การเรียก Navigator/ScaffoldMessenger โดยไม่เช็คจะทำให้แอป crash ได้
    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('สมัครสมาชิกสำเร็จ กรุณาเข้าสู่ระบบ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('สมัครสมาชิก')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('สมัครด้วยอีเมลกับรหัสผ่าน'),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'ชื่อ-นามสกุล'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'กรุณากรอกชื่อ-นามสกุล'
                      : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'อีเมล'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'กรุณากรอกอีเมล';
                    if (!v.contains('@')) return 'รูปแบบอีเมลไม่ถูกต้อง';
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _codeController,
                  inputFormatters: [StudentCodeFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'รหัสนักศึกษา/อาจารย์',
                    // ใส่ตัวอย่างให้เห็นชัดว่าต้องการรูปแบบไหน
                    helperText:
                        'นักศึกษา: 12 หลัก-เลขตรวจสอบ เช่น 116710903023-2',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'กรุณากรอกรหัส';
                    }
                    final value = v.trim();
                    // ถ้าเป็นตัวเลข/ขีดล้วน (ไม่มีตัวอักษรปน) ต้องตรง
                    // รูปแบบรหัสนักศึกษาเป๊ะ ถ้ามีตัวอักษรปน (รหัสอาจารย์)
                    // ไม่บังคับรูปแบบ แค่ห้ามเว้นว่างเท่านั้น
                    final isNumericOnly = RegExp(r'^[0-9-]+$').hasMatch(value);
                    if (isNumericOnly &&
                        !RegExp(r'^\d{12}-\d$').hasMatch(value)) {
                      return 'รูปแบบไม่ถูกต้อง (ตัวอย่าง: 116710903023-2)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // แยกคณะกับสาขาเป็นคนละช่อง เพราะ schema เก็บเป็นคนละ
                // คอลัมน์ (faculty, department) ใช้กรองฟีด/ค้นหาแยกกันได้
                TextFormField(
                  controller: _facultyController,
                  decoration: const InputDecoration(labelText: 'คณะ'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'กรุณากรอกคณะ' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _departmentController,
                  decoration: const InputDecoration(labelText: 'สาขา'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'กรุณากรอกสาขา' : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'รหัสผ่าน'),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'กรุณากรอกรหัสผ่าน';
                    if (v.length < 6) {
                      return 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'ยืนยันรหัสผ่าน',
                  ),
                  // เทียบกับค่าปัจจุบันใน _passwordController ตรงๆ แทนที่จะ
                  // เก็บค่าซ้ำ เพื่อให้ validate ถูกต้องเสมอแม้ผู้ใช้จะย้อน
                  // กลับไปแก้ช่องรหัสผ่านใหม่หลังพิมพ์ช่องนี้ไปแล้ว
                  validator: (v) => (v != _passwordController.text)
                      ? 'รหัสผ่านไม่ตรงกัน'
                      : null,
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Checkbox(
                      value: _acceptedTerms,
                      onChanged: (v) =>
                          setState(() => _acceptedTerms = v ?? false),
                    ),
                    const Expanded(child: Text('ยอมรับข้อตกลงการใช้งาน')),
                  ],
                ),

                if (state.errorMessage != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    state.errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: state.isLoading ? null : _submit,
                    child: state.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('สร้างบัญชี'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
