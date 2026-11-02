import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// ไฟล์ที่ผู้ใช้เลือกพร้อมภาพตัวอย่างขนาดเล็ก โดยไม่โหลดข้อมูลวิดีโอทั้งหมดเข้าเมมโมรี
class PickedMedia {
  const PickedMedia({
    required this.file,
    required this.kind,
    this.previewBytes,
  });

  final XFile file;
  final String kind; // image | video | gif
  final Uint8List? previewBytes;

  static Future<PickedMedia> fromFile(XFile file) async {
    final extension = file.name.split('.').last.toLowerCase();
    final isVideo =
        (file.mimeType ?? '').startsWith('video/') ||
        const {'mp4', 'mov', 'm4v', 'webm'}.contains(extension);
    final isGif = extension == 'gif' || (file.mimeType ?? '').contains('gif');
    final maxBytes = isVideo ? 50 * 1024 * 1024 : 5 * 1024 * 1024;
    if (await file.length() > maxBytes) {
      throw FormatException(
        isVideo
            ? 'วิดีโอใหญ่เกินไป (สูงสุด 50 MB)'
            : 'รูปใหญ่เกินไป (สูงสุด 5 MB)',
      );
    }
    return PickedMedia(
      file: file,
      kind: isVideo ? 'video' : (isGif ? 'gif' : 'image'),
      previewBytes: isVideo ? null : await file.readAsBytes(),
    );
  }
}

/// เปิดตัวเลือกสื่อของระบบ และเก็บไฟล์ไว้ไม่เกินจำนวนที่ [remaining] กำหนด
Future<List<PickedMedia>> pickMessageMedia({required int remaining}) async {
  if (remaining <= 0) return [];
  final files = await ImagePicker().pickMultipleMedia();
  final picked = <PickedMedia>[];
  for (final file in files.take(remaining)) {
    picked.add(await PickedMedia.fromFile(file));
  }
  return picked;
}

/// แสดงตัวอย่างไฟล์แนบในแนวนอนเหนือช่องเขียนแชทหรือคอมเมนต์ก่อนส่ง
class PendingMediaStrip extends StatelessWidget {
  const PendingMediaStrip({
    super.key,
    required this.media,
    required this.onRemove,
    this.enabled = true,
  });

  final List<PickedMedia> media;
  final ValueChanged<int> onRemove;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = media[index];
          return Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 74,
                  height: 74,
                  child: item.kind == 'video'
                      ? ColoredBox(
                          color: Colors.black87,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.play_circle,
                                color: Colors.white,
                              ),
                              Text(
                                item.file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Image.memory(item.previewBytes!, fit: BoxFit.cover),
                ),
              ),
              Positioned(
                top: 1,
                right: 1,
                child: InkWell(
                  onTap: enabled ? () => onRemove(index) : null,
                  child: const CircleAvatar(
                    radius: 10,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.close, size: 13, color: Colors.white),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
