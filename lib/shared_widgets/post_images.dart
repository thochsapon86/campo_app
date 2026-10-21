// วางไฟล์นี้ที่: lib/shared_widgets/post_images.dart
import 'package:flutter/material.dart';

/// แสดงรูปในโพสต์: 1 รูป = ภาพใหญ่เต็มความกว้าง, หลายรูป = กริด 2 คอลัมน์
/// แตะรูปเพื่อดูแบบเต็มจอ (ซูมได้)
class PostImages extends StatelessWidget {
  const PostImages({super.key, required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    if (urls.isEmpty) return const SizedBox.shrink();

    if (urls.length == 1) {
      return _tile(context, urls.first, 1, 1, height: 240);
    }

    // หลายรูป: GridView ที่ไม่ scroll เอง (อยู่ใน ListView ของฟีดอยู่แล้ว)
    // shrinkWrap ให้ความสูงพอดีเนื้อหา, NeverScrollable กันแย่งการเลื่อนกับฟีด
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: urls.length,
      itemBuilder: (context, i) => _tile(context, urls[i], i + 1, urls.length),
    );
  }

  Widget _tile(
    BuildContext context,
    String url,
    int index,
    int total, {
    double? height,
  }) {
    // Semantics: screen reader อ่านว่า "รูปในโพสต์ 2 จาก 4 ปุ่ม แตะเพื่อดูเต็มจอ"
    return Semantics(
      button: true,
      image: true,
      label: total == 1 ? 'รูปในโพสต์' : 'รูปในโพสต์ $index จาก $total',
      hint: 'แตะเพื่อดูเต็มจอ',
      excludeSemantics: true,
      onTap: () => _openViewer(context, url),
      child: GestureDetector(
        onTap: () => _openViewer(context, url),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: double.infinity,
            height: height,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              // ระหว่างโหลดโชว์วงกลมหมุน / โหลดไม่ได้โชว์ไอคอนรูปเสีย
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
              errorBuilder: (_, __, ___) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      ),
    );
  }

  /// เปิดรูปเต็มจอ: InteractiveViewer ให้บีบนิ้วซูม/ลากดูได้
  void _openViewer(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.network(url, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: SafeArea(
                child: IconButton(
                  tooltip: 'ปิดรูป',
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
