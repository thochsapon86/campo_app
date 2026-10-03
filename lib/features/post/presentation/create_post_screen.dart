// วางไฟล์นี้ที่: lib/features/post/presentation/create_post_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/post_providers.dart';

/// หน้าสร้างโพสต์ใหม่ — รอบนี้รองรับแค่ข้อความล้วน (ยังไม่มีรูปภาพ)
/// ตาม mockup_post.png แต่ตัดปุ่ม "รูปภาพ", "คลิปสั้น", "แท็ก" ออกไปก่อน
/// เพราะยังไม่ได้ทำฟีเจอร์เหล่านั้น ใส่กลับมาทีหลังได้ง่ายเพราะ UI
/// โครงเดียวกัน
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _contentController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    if (content.isEmpty) {
      setState(() => _errorMessage = 'กรุณาพิมพ์ข้อความก่อนโพสต์');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(postRepositoryProvider).createTextPost(content: content);
      // เช็ค mounted ก่อนใช้ context เสมอ หลัง await เพราะผู้ใช้อาจกดปิด
      // หน้าจอนี้ไปแล้วระหว่างรอ Supabase ตอบกลับ
      if (mounted) {
        // ส่งค่า true กลับไปบอกหน้าฟีดว่า "สร้างสำเร็จ ให้โหลดใหม่"
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      // ครอบคลุม error ทุกแบบที่อาจเกิด เช่น network หลุด, RLS บล็อก
      // (ถ้า policy ยังไม่ครบแบบที่เคยพลาดตอนทำ profiles)
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'โพสต์ไม่สำเร็จ กรุณาลองใหม่';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('สร้างโพสต์'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              // ปิดปุ่มระหว่างกำลังส่งข้อมูล กันกดซ้ำจนโพสต์ซ้ำกันหลายครั้ง
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('โพสต์'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('โพสต์ใน: ฟีดรวม'),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _contentController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'อยากแชร์อะไรวันนี้?',
                  border: InputBorder.none,
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
