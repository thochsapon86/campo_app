// วางไฟล์นี้ที่: lib/features/profile/presentation/avatar_crop_screen.dart
import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

/// หน้าครอบตัดรูปโปรไฟล์เป็นสี่เหลี่ยมจัตุรัส (โชว์กรอบวงกลมให้เห็นว่าจะออกมาหน้าตาเป็นยังไง)
///
/// รับรูปต้นฉบับเป็น bytes -> ผู้ใช้ลาก/ซูมรูปให้ตรงกรอบ -> กด "เสร็จ"
/// -> pop คืน bytes ของรูปที่ครอบแล้ว (หรือ null ถ้ากดยกเลิก)
/// ใช้แพ็กเกจ crop_your_image ซึ่งเป็น Dart ล้วน จึงทำงานได้ทั้งมือถือและเว็บ
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.imageBytes});

  final Uint8List imageBytes;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  final _controller = CropController();
  bool _cropping = false; // กำลังประมวลผลครอบรูปอยู่ (กันกดซ้ำ)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('ครอบตัดรูป'),
        actions: [
          TextButton(
            // crop() ไม่คืนรูปทันที ผลลัพธ์จะมาทาง onCropped ด้านล่าง
            onPressed: _cropping
                ? null
                : () {
                    setState(() => _cropping = true);
                    _controller.crop();
                  },
            child: _cropping
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('เสร็จ'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Crop(
              image: widget.imageBytes,
              controller: _controller,
              // อัตราส่วน 1:1 = สี่เหลี่ยมจัตุรัส เหมาะกับรูปโปรไฟล์
              aspectRatio: 1,
              // withCircleUi แค่เปลี่ยนหน้าตากรอบเป็นวงกลม (ผลลัพธ์ยังเป็นสี่เหลี่ยม
              // ซึ่งตอนแสดงผลเราครอบเป็นวงกลมด้วย CircleAvatar อยู่แล้ว)
              withCircleUi: true,
              // interactive = ลากรูป/ซูมนิ้วบีบ (เว็บใช้ลูกกลิ้งเมาส์ซูม) ได้
              interactive: true,
              baseColor: Colors.black,
              maskColor: Colors.black.withAlpha(150),
              progressIndicator: const Center(
                child: CircularProgressIndicator(),
              ),
              onCropped: (result) {
                switch (result) {
                  // ชื่อคลาสจริงใน crop_your_image 2.x คือ CropSuccess / CropFailure
                  // (ทั้งคู่เป็นลูกของ CropResult) ไม่ใช่ CropResult.success ตาม README
                  case CropSuccess(:final croppedImage):
                    // ส่งรูปที่ครอบเสร็จกลับไปให้หน้าแก้ไขโปรไฟล์
                    Navigator.of(context).pop(croppedImage);
                  case CropFailure():
                    if (!mounted) return;
                    setState(() => _cropping = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('ครอบรูปไม่สำเร็จ กรุณาลองใหม่'),
                      ),
                    );
                }
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'ลากและซูมเพื่อจัดตำแหน่งรูป',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}
