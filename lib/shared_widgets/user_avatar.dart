// วางไฟล์นี้ที่: lib/shared_widgets/user_avatar.dart
import 'package:flutter/material.dart';

/// รูปโปรไฟล์วงกลมที่ใช้ซ้ำทั้งแอป (ฟีด โปรไฟล์ รายชื่อ ค้นหา)
///
/// - มี url -> โชว์รูปจากอินเทอร์เน็ต
/// - ไม่มี url หรือโหลดรูปไม่สำเร็จ -> โชว์ตัวอักษรแรกของชื่อแทน (fallback)
/// ทำเป็น widget กลางที่เดียว เพื่อให้ทุกหน้าแสดงอวาตาร์เหมือนกัน และแก้
/// หน้าตาครั้งเดียวได้ทั้งแอป
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.url, this.radius = 20});

  final String name; // ใช้ดึงตัวอักษรแรกเป็น fallback
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final hasUrl = url != null && url!.isNotEmpty;

    // Semantics: อ่านว่า "รูปโปรไฟล์ของ <ชื่อ>" แทนที่จะอ่านตัวอักษรแรกที่เป็น fallback
    return Semantics(
      image: true,
      label: name.isEmpty ? 'รูปโปรไฟล์' : 'รูปโปรไฟล์ของ $name',
      excludeSemantics: true,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: primary.withOpacity(0.15),
        // foregroundImage วาดทับ child — ถ้าโหลดรูปไม่ได้จะไม่วาด
        // ตัวอักษร fallback ด้านล่างจึงโผล่ขึ้นมาเอง
        foregroundImage: hasUrl ? NetworkImage(url!) : null,
        onForegroundImageError: hasUrl ? (_, __) {} : null,
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: TextStyle(fontSize: radius * 0.8, color: primary),
        ),
      ),
    );
  }
}
