import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/error_message.dart';
import '../application/auth_controller.dart';

/// หน้าฟอร์มสำหรับขอเปลี่ยนอีเมลที่ใช้เข้าสู่ระบบผ่าน Supabase Auth
///
/// หน้านี้ตรวจสอบข้อมูลเบื้องต้นก่อน แล้วส่งงานเปลี่ยนอีเมลให้
/// [AuthRepository] ผ่าน Riverpod โดยไม่แก้ตาราง profiles เพราะอีเมลล็อกอิน
/// เป็นข้อมูลของ Supabase Auth แยกจากข้อมูลโปรไฟล์
class ChangeEmailScreen extends ConsumerStatefulWidget {
  const ChangeEmailScreen({required this.currentEmail, super.key});

  final String currentEmail;

  @override
  ConsumerState<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends ConsumerState<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.currentEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// ตรวจสอบอีเมลใหม่และส่งคำขอเปลี่ยนไปยัง Supabase
  ///
  /// แม้คำขอจะสำเร็จ แต่อาจยังต้องยืนยันอีเมลก่อนใช้งานจริง
  /// ดังนั้นข้อความสำเร็จจะแจ้งให้ผู้ใช้ตรวจสอบกล่องจดหมายของอีเมลใหม่
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim().toLowerCase();
    if (email == widget.currentEmail.trim().toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('อีเมลใหม่ต้องแตกต่างจากอีเมลเดิม')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(authRepositoryProvider).updateEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'ส่งคำขอเปลี่ยนอีเมลแล้ว กรุณาตรวจสอบอีเมลใหม่และกดยืนยันก่อนใช้งาน',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('เปลี่ยนอีเมลไม่สำเร็จ: ${friendlyError(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('เปลี่ยนอีเมลสำหรับเข้าสู่ระบบ')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.mark_email_unread_outlined, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'กรอกอีเมลใหม่ที่ต้องการใช้เข้าสู่ระบบ หากเปิดการยืนยันอีเมล ระบบจะส่งลิงก์ไปยังอีเมลใหม่',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    labelText: 'อีเมลใหม่',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    if (email.isEmpty) return 'กรุณากรอกอีเมล';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(email)) {
                      return 'กรุณากรอกอีเมลให้ถูกต้อง';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('บันทึกอีเมลใหม่'),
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
