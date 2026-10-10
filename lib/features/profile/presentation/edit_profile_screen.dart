// วางไฟล์นี้ที่: lib/features/profile/presentation/edit_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../post/application/post_providers.dart';
import '../application/profile_providers.dart';
import '../data/profile_model.dart';

/// หน้าแก้ไขโปรไฟล์ตัวเอง: ชื่อที่แสดง, username, bio, คณะ, สาขา
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, required this.profile});

  final Profile profile;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(
    text: widget.profile.displayName,
  );
  late final _usernameCtrl = TextEditingController(
    text: widget.profile.username,
  );
  late final _bioCtrl = TextEditingController(text: widget.profile.bio ?? '');
  late final _facultyCtrl = TextEditingController(
    text: widget.profile.faculty ?? '',
  );
  late final _departmentCtrl = TextEditingController(
    text: widget.profile.department ?? '',
  );

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _facultyCtrl.dispose();
    _departmentCtrl.dispose();
    super.dispose();
  }

  /// ข้อความว่างให้เก็บเป็น null ในฐานข้อมูล (ไม่เก็บสตริงว่าง)
  String? _nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

  Future<void> _save() async {
    // validator ของทุกช่องผ่านก่อนค่อยยิง request
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            displayName: _nameCtrl.text.trim(),
            username: _usernameCtrl.text.trim().toLowerCase(),
            bio: _nullIfEmpty(_bioCtrl.text),
            faculty: _nullIfEmpty(_facultyCtrl.text),
            department: _nullIfEmpty(_departmentCtrl.text),
          );
      final myId = Supabase.instance.client.auth.currentUser!.id;
      ref.invalidate(profileProvider(myId));
      // ชื่อที่แสดงเปลี่ยน -> ฟีด/โพสต์ต้องโหลดใหม่เพื่อให้ชื่อใหม่โชว์
      ref.invalidate(feedProvider);
      if (mounted) Navigator.of(context).pop();
    } on PostgrestException catch (e) {
      // 23505 = unique_violation: username ซ้ำกับคนอื่น
      setState(
        () => _error = e.code == '23505'
            ? 'username นี้ถูกใช้แล้ว กรุณาเลือกชื่ออื่น'
            // TODO(cleanup): ก่อนส่งงานเปลี่ยนเป็นข้อความทั่วไป
            : 'บันทึกไม่สำเร็จ: ${e.message}',
      );
    } catch (e) {
      setState(() => _error = 'บันทึกไม่สำเร็จ กรุณาลองใหม่');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขโปรไฟล์'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('บันทึก'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              maxLength: 50,
              decoration: const InputDecoration(labelText: 'ชื่อที่แสดง'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อ' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _usernameCtrl,
              maxLength: 30,
              decoration: const InputDecoration(
                labelText: 'username',
                prefixText: '@',
                helperText: 'ใช้ตัวอักษร a-z ตัวเลข _ และ . (3–30 ตัว)',
              ),
              // จำกัดรูปแบบ username กันตัวอักษรแปลกที่ทำให้ค้นหา/แสดงผลพัง
              validator: (v) {
                final s = (v ?? '').trim();
                if (!RegExp(r'^[a-zA-Z0-9_.]{3,30}$').hasMatch(s)) {
                  return 'รูปแบบไม่ถูกต้อง (a-z 0-9 _ . ความยาว 3–30)';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _bioCtrl,
              maxLength: 150,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'แนะนำตัว (bio)'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _facultyCtrl,
              decoration: const InputDecoration(labelText: 'คณะ'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _departmentCtrl,
              decoration: const InputDecoration(labelText: 'สาขา / ภาควิชา'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
