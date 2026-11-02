// วางไฟล์นี้ที่: lib/features/post/presentation/create_post_screen.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/error_message.dart';
import '../../../data/storage_repository.dart';
import '../application/post_providers.dart';

/// รูปที่เลือกไว้ 1 รูป: เก็บทั้ง XFile (ไว้อัปโหลด) และ bytes (ไว้แสดงตัวอย่าง)
/// ใช้ Image.memory กับ bytes เพราะทำงานได้ทั้งมือถือและเว็บเหมือนกัน
class _PickedImage {
  _PickedImage(this.file, this.bytes);
  final XFile file;
  final Uint8List bytes;
}

/// หน้าสร้างโพสต์ใหม่ — ข้อความ และ/หรือ รูปภาพสูงสุด 4 รูป
/// (คลิปสั้น/แท็ก ยังตัดออกจาก MVP)
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key, this.groupId, this.groupName});

  /// ถ้าส่งมา = โพสต์เข้ากลุ่มนี้ (ไม่ส่ง = ฟีดหลัก)
  final String? groupId;
  final String? groupName;

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  static const _maxImages = 4;

  final _contentController = TextEditingController();
  final _picker = ImagePicker();
  final List<_PickedImage> _images = [];
  XFile? _video;
  bool _isSubmitting = false;
  String? _errorMessage;
  String _visibility = 'public';

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  /// เปิดแกลเลอรีให้เลือกรูป (เลือกได้หลายรูปรวมกันไม่เกิน _maxImages)
  /// ไม่กำหนด maxWidth หรือ imageQuality เพราะ image_picker อาจแปลง GIF เป็น
  /// ภาพนิ่งเมื่อมีการย่อ/บีบอัด เราจึงเก็บ bytes ต้นฉบับเพื่อรักษาแอนิเมชัน
  Future<void> _pickImages() async {
    final remaining = _maxImages - _images.length;
    if (remaining <= 0) return;

    final files = await _picker.pickMultiImage();
    if (files.isEmpty) return;

    final added = <_PickedImage>[];
    for (final f in files.take(remaining)) {
      added.add(_PickedImage(f, await f.readAsBytes()));
    }
    if (!mounted) return;
    setState(() {
      _video = null;
      _images.addAll(added);
      _errorMessage = null;
    });
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;

    setState(() {
      _images.clear();
      _video = file;
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    final content = _contentController.text.trim();
    // ต้องมีอย่างน้อยข้อความหรือรูปอย่างใดอย่างหนึ่ง
    if (content.isEmpty && _images.isEmpty && _video == null) {
      setState(() => _errorMessage = 'กรุณาพิมพ์ข้อความหรือเลือกรูปก่อนโพสต์');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // 1) อัปโหลดรูปทีละรูปขึ้น Storage ได้ public URL กลับมา
      final storage = ref.read(storageRepositoryProvider);
      final urls = <String>[];
      var type = 'image';
      if (_video != null) {
        urls.add(await storage.uploadPostVideo(_video!));
        type = 'video';
      } else {
        for (final img in _images) {
          urls.add(await storage.uploadPostImage(img.file));
        }
      }

      // 2) สร้างโพสต์ โดยเก็บ URL รูปไว้ในคอลัมน์ media_urls
      await ref
          .read(postRepositoryProvider)
          .createPost(
            content: content,
            imageUrls: urls,
            groupId: widget.groupId,
            type: type,
            visibility: _visibility,
          );

      if (mounted) {
        // ส่งค่า true กลับไปบอกหน้าฟีดว่า "สร้างสำเร็จ ให้โหลดใหม่"
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'โพสต์ไม่สำเร็จ: ${friendlyError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'ปิด',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('โพสต์ใน: ${widget.groupName ?? 'ฟีดรวม'}'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _visibility,
              decoration: const InputDecoration(
                labelText: 'ผู้ที่เห็นโพสต์นี้',
                prefixIcon: Icon(Icons.visibility_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'public',
                  child: Text('สาธารณะ — ทุกคนเห็นได้'),
                ),
                DropdownMenuItem(
                  value: 'friends',
                  child: Text('เพื่อน — คนที่คุณติดตามเห็นได้'),
                ),
                DropdownMenuItem(
                  value: 'private',
                  child: Text('ส่วนตัว — เห็นเฉพาะคุณ'),
                ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) setState(() => _visibility = value);
                    },
            ),
            const SizedBox(height: 12),
            Container(
              height: 140,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _contentController,
                minLines: 4,
                maxLines: 6,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText: 'อยากแชร์อะไรวันนี้?',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
            ),
            // แถบตัวอย่างรูปที่เลือก มีปุ่ม x มุมขวาบนของแต่ละรูปไว้ลบออก
            if (_images.isNotEmpty) ...[
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _images[i].bytes,
                          width: 90,
                          height: 90,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: InkWell(
                          onTap: _isSubmitting
                              ? null
                              : () => setState(() => _images.removeAt(i)),
                          child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_video != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.video_file_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _video!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'ลบวิดีโอ',
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() => _video = null),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            // แถบเครื่องมือด้านล่าง: ปุ่มเลือกรูป + จำนวนรูปที่เลือกแล้ว
            Row(
              children: [
                TextButton.icon(
                  onPressed:
                      (_isSubmitting ||
                          _video != null ||
                          _images.length >= _maxImages)
                      ? null
                      : _pickImages,
                  icon: const Icon(Icons.image_outlined),
                  label: Text('รูปภาพ (${_images.length}/$_maxImages)'),
                ),
                TextButton.icon(
                  onPressed: _isSubmitting || _images.isNotEmpty
                      ? null
                      : _pickVideo,
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('วิดีโอสั้น'),
                ),
              ],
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
