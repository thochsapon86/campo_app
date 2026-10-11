// วางไฟล์นี้ที่: lib/features/profile/presentation/edit_profile_screen.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/storage_repository.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../post/application/post_providers.dart';
import '../application/profile_providers.dart';
import '../data/profile_model.dart';
import 'avatar_crop_screen.dart';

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

  // รูปโปรไฟล์ใหม่ที่เลือกไว้แต่ยังไม่ได้บันทึก (อัปโหลดตอนกด "บันทึก" เท่านั้น
  // ไม่ใช่ตอนเลือก เพื่อไม่ให้อัปโหลดทิ้งไว้ถ้าผู้ใช้เปลี่ยนใจกดออก)
  XFile? _newAvatar;
  Uint8List? _newAvatarBytes; // ไว้โชว์ตัวอย่างทันที

  /// เลือกรูปจากแกลเลอรี -> เปิดหน้าครอบตัด -> เก็บรูปที่ครอบแล้วไว้รออัปโหลด
  /// ย่อรูปต้นฉบับเหลือไม่เกิน 1024px ก่อนครอบ (รูปที่ครอบแล้วจะไม่ใหญ่จนเกิน
  /// ขีดจำกัด 5 MB และยังคมพอสำหรับรูปโปรไฟล์)
  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    final original = await picked.readAsBytes();
    if (!mounted) return;

    // เปิดหน้าครอบตัด — ได้ bytes ของรูปที่ครอบกลับมา (null = ผู้ใช้กดย้อนกลับ)
    final cropped = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(builder: (_) => AvatarCropScreen(imageBytes: original)),
    );
    if (cropped == null || !mounted) return;

    // รูปที่ครอบแล้วเป็น PNG หรือ JPEG ก็ได้ ดูจาก "เลขวิเศษ" ไบต์แรกของไฟล์
    // (PNG ขึ้นต้น 0x89 0x50 / JPEG ขึ้นต้น 0xFF 0xD8) เพื่อตั้งนามสกุลและ
    // content-type ให้ตรงกับเนื้อไฟล์จริงตอนอัปโหลด
    final isPng =
        cropped.length > 1 && cropped[0] == 0x89 && cropped[1] == 0x50;
    setState(() {
      _newAvatar = XFile.fromData(
        cropped,
        name: isPng ? 'avatar.png' : 'avatar.jpg',
        mimeType: isPng ? 'image/png' : 'image/jpeg',
      );
      _newAvatarBytes = cropped;
    });
  }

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
      // ถ้าเลือกรูปใหม่ไว้ อัปโหลดขึ้น Storage ก่อน ได้ URL มาเก็บลงโปรไฟล์
      String? avatarUrl;
      if (_newAvatar != null) {
        avatarUrl = await ref
            .read(storageRepositoryProvider)
            .uploadAvatar(_newAvatar!);
      }
      // ส่ง username ไปอัปเดตเฉพาะเมื่อผู้ใช้ "แก้" จริงๆ (เทียบกับค่าเดิม)
      // ถ้าไม่ได้แก้ก็ไม่แตะ username เลย (เดิมแปลงเป็นตัวพิมพ์เล็กทุกครั้ง
      // ซึ่งจะเปลี่ยน username ที่มีตัวพิมพ์ใหญ่โดยผู้ใช้ไม่รู้ตัว)
      final typedUsername = _usernameCtrl.text.trim();
      final usernameChanged = typedUsername != widget.profile.username;

      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            displayName: _nameCtrl.text.trim(),
            username: usernameChanged ? typedUsername.toLowerCase() : null,
            bio: _nullIfEmpty(_bioCtrl.text),
            faculty: _nullIfEmpty(_facultyCtrl.text),
            department: _nullIfEmpty(_departmentCtrl.text),
            avatarUrl: avatarUrl,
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
    } on StorageException catch (e) {
      // error จากการอัปโหลดรูปขึ้น Storage (เช่น ยังไม่ได้รัน week4_storage.sql
      // ทำให้ไม่มี bucket หรือ policy บล็อก, ไฟล์ใหญ่เกิน, ชนิดไฟล์ไม่ถูกต้อง)
      // TODO(cleanup): ก่อนส่งงานเปลี่ยนเป็นข้อความทั่วไป
      setState(() => _error = 'อัปโหลดรูปไม่สำเร็จ: ${e.message}');
    } catch (e) {
      // TODO(cleanup): ก่อนส่งงานเปลี่ยนเป็น 'บันทึกไม่สำเร็จ กรุณาลองใหม่'
      // (โชว์ error จริงไว้ก่อน จะได้รู้สาเหตุแทนข้อความกว้างๆ)
      setState(() => _error = 'บันทึกไม่สำเร็จ: $e');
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
            // รูปโปรไฟล์: แตะเพื่อเลือกรูปใหม่ (มีไอคอนกล้องที่มุมล่างขวาบอกว่าแตะได้)
            Center(
              child: GestureDetector(
                onTap: _saving ? null : _pickAvatar,
                child: Stack(
                  children: [
                    // เลือกรูปใหม่แล้ว -> โชว์รูปที่เลือก / ยังไม่เลือก -> รูปปัจจุบัน
                    _newAvatarBytes != null
                        ? CircleAvatar(
                            radius: 48,
                            backgroundImage: MemoryImage(_newAvatarBytes!),
                          )
                        : UserAvatar(
                            name: widget.profile.displayName,
                            url: widget.profile.avatarUrl,
                            radius: 48,
                          ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                helperText: 'ไม่จำเป็นต้องเปลี่ยน — ถ้าจะเปลี่ยนใช้ a-z 0-9 _ . (3–30 ตัว)',
              ),
              // ตรวจรูปแบบเฉพาะตอนที่ผู้ใช้ "เปลี่ยน" username เท่านั้น
              // ถ้าค่าเท่าเดิม (แม้รูปแบบเก่าจะไม่ตรงกฎใหม่) ก็ผ่านเลย
              // ไม่บังคับให้ต้องแก้เพียงเพื่อจะบันทึกช่องอื่น
              validator: (v) {
                final s = (v ?? '').trim();
                if (s == widget.profile.username) return null;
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
