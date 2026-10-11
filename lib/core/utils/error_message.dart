// วางไฟล์นี้ที่: lib/core/utils/error_message.dart
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// แปลง error ที่จับได้ (exception ชนิดต่างๆ) เป็นข้อความภาษาไทยที่ผู้ใช้อ่านรู้เรื่อง
///
/// ทำไมต้องมีตัวกลางนี้: เดิมหลายหน้าโชว์ `$e` ตรงๆ ซึ่งเป็นข้อความเทคนิค
/// (เช่น PostgrestException(message: ..., code: 42501)) ผู้ใช้ทั่วไปอ่านไม่รู้เรื่อง
/// และอาจเผยรายละเอียดภายในระบบ แต่ตัวนักพัฒนาเองยังต้องเห็นสาเหตุจริงตอน debug
/// จึงแยกเป็น 2 ทาง: ผู้ใช้เห็นข้อความทั่วไป / ตัวจริงพิมพ์ลง Debug Console ผ่าน debugPrint
/// (debugPrint ไม่ทำงานในโหมด release จึงไม่รั่วไปถึงผู้ใช้จริง)
String friendlyError(Object error) {
  // พิมพ์ error จริงไว้ใน console เสมอ ไว้ให้นักพัฒนาไล่หาสาเหตุ
  debugPrint('[Campo error] ${error.runtimeType}: $error');

  // 1) ข้อความไทยที่เราโยนเองในโค้ด (เช่น "รูปใหญ่เกินไป (สูงสุด 5 MB)")
  //    ถ้าอยู่ในรูป Exception('ข้อความไทย') ให้แสดงข้อความนั้นตรงๆ ได้เลย
  //    เพราะเขียนมาให้ผู้ใช้อ่านอยู่แล้ว
  final text = error.toString();
  if (text.startsWith('Exception: ')) {
    final msg = text.substring('Exception: '.length);
    if (RegExp(r'[฀-๿]').hasMatch(msg)) return msg;
  }

  // 2) ปัญหาเครือข่าย — เช็คจากข้อความ เพราะ SocketException ของ dart:io
  //    ใช้ไม่ได้บนเว็บ (บนเว็บ error เครือข่ายจะเป็น ClientException/XMLHttpRequest)
  if (text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('XMLHttpRequest') ||
      text.contains('Failed host lookup') ||
      text.contains('Connection refused')) {
    return 'เชื่อมต่ออินเทอร์เน็ตไม่ได้ กรุณาตรวจสอบเครือข่ายแล้วลองใหม่';
  }

  // 3) error จากฐานข้อมูล แยกตามรหัสของ Postgres ที่พบบ่อย
  if (error is PostgrestException) {
    switch (error.code) {
      case '42501': // insufficient_privilege: RLS ไม่อนุญาต
        return 'คุณไม่มีสิทธิ์ทำรายการนี้';
      case '23505': // unique_violation: ข้อมูลซ้ำ
        return 'ข้อมูลนี้มีอยู่แล้ว';
      case '23503': // foreign_key_violation: อ้างถึงข้อมูลที่ไม่มี (เช่น ถูกลบไปแล้ว)
        return 'ไม่พบข้อมูลที่เกี่ยวข้อง อาจถูกลบไปแล้ว';
    }
    return 'ระบบขัดข้อง กรุณาลองใหม่อีกครั้ง';
  }

  // 4) error จากการอัปโหลดไฟล์ขึ้น Storage
  if (error is StorageException) {
    return 'อัปโหลดไฟล์ไม่สำเร็จ กรุณาลองใหม่อีกครั้ง';
  }

  // 5) error จากระบบล็อกอิน
  if (error is AuthException) {
    return 'การยืนยันตัวตนมีปัญหา กรุณาเข้าสู่ระบบใหม่';
  }

  // 6) อย่างอื่นที่ไม่รู้จัก
  return 'เกิดข้อผิดพลาด กรุณาลองใหม่อีกครั้ง';
}
