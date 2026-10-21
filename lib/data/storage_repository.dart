// วางไฟล์นี้ที่: lib/data/storage_repository.dart
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// instance เดียวของ StorageRepository ให้ทุกหน้าจอใช้ร่วมกัน
final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => StorageRepository(),
);

/// อัปโหลดรูปขึ้น Supabase Storage แล้วคืน public URL กลับมา
///
/// ใช้ XFile (จาก image_picker) เป็นอินพุตและอัปโหลดแบบ bytes (uploadBinary)
/// ไม่ใช้ File ของ dart:io เพราะ dart:io ใช้ไม่ได้บน Flutter Web — วิธีนี้
/// ทำงานได้ทั้งมือถือและเว็บด้วยโค้ดชุดเดียว
class StorageRepository {
  final SupabaseClient _client = Supabase.instance.client;

  /// ขนาดสูงสุดต่อรูป — ตรงกับ file_size_limit ของ bucket ใน week4_storage.sql
  static const int maxBytes = 5 * 1024 * 1024;
  static const int maxVideoBytes = 50 * 1024 * 1024;

  static const _avatarBucket = 'avatars';
  static const _postBucket = 'post-media';

  /// อัปโหลดรูปโปรไฟล์ -> คืน public URL
  Future<String> uploadAvatar(XFile file) =>
      _upload(_avatarBucket, file, maxBytes: maxBytes);

  /// อัปโหลดรูปในโพสต์ 1 รูป -> คืน public URL
  Future<String> uploadPostImage(XFile file) =>
      _upload(_postBucket, file, maxBytes: maxBytes);

  /// อัปโหลดวิดีโอสั้นในโพสต์ -> คืน public URL
  Future<String> uploadPostVideo(XFile file) =>
      _upload(_postBucket, file, maxBytes: maxVideoBytes);

  /// อัปโหลดรูปหรือวิดีโอแนบในแชท/คอมเมนต์; วิดีโอรองรับขนาดได้สูงสุด 50 MB
  Future<String> uploadMessageMedia(XFile file, {required String kind}) =>
      _upload(
        _postBucket,
        file,
        maxBytes: kind == 'video' ? maxVideoBytes : maxBytes,
      );

  Future<String> _upload(
    String bucket,
    XFile file, {
    required int maxBytes,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('ยังไม่ได้เข้าสู่ระบบ กรุณาเข้าสู่ระบบใหม่');
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw Exception(
        maxBytes == maxVideoBytes
            ? 'วิดีโอใหญ่เกินไป (สูงสุด 50 MB)'
            : 'รูปใหญ่เกินไป (สูงสุด 5 MB)',
      );
    }

    final ext = _extensionOf(file);
    // path = <user-id>/<เวลา>_<เลขสุ่ม>.<นามสกุล>
    // - โฟลเดอร์แรกต้องเป็น user id ตัวเอง ไม่งั้น storage policy จะปฏิเสธ
    // - ชื่อไฟล์ไม่ซ้ำทุกครั้ง (เวลา+เลขสุ่ม) จึงไม่ต้องใช้ upsert และไม่ติด
    //   cache ของรูปเก่าเวลาเปลี่ยนรูปโปรไฟล์ (URL เปลี่ยนทุกครั้ง)
    // เลขสุ่มใช้ค่าตายตัว 1,000,000,000 ไม่ใช้ (1 << 32) เพราะบน Flutter Web
    // (JavaScript) การ shift บิตเป็นแบบ 32 บิต ทำให้ 1 << 32 ได้ 0 แล้ว
    // nextInt(0) โยน RangeError ทำให้อัปโหลดรูปบนเว็บพังทุกครั้ง
    final name =
        '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000000000)}.$ext';
    final path = '$userId/$name';

    await _client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: _contentType(ext)),
        );
    return _client.storage.from(bucket).getPublicUrl(path);
  }

  /// หานามสกุลไฟล์: ดูจากชื่อไฟล์ก่อน ถ้าไม่มี (บนเว็บชื่ออาจเป็น blob)
  /// ให้ดูจาก mimeType แทน สุดท้ายถ้าไม่รู้เลยถือเป็น jpg
  /// GIF ต้องคงนามสกุลและ MIME เป็น image/gif เพื่อให้ browser แสดงภาพเคลื่อนไหว
  /// จาก public URL ได้ (และไม่ถูกมองเป็นไฟล์ JPEG ที่มีข้อมูลไม่ตรงชนิด)
  String _extensionOf(XFile file) {
    final name = file.name.toLowerCase();
    final dot = name.lastIndexOf('.');
    if (dot != -1 && dot < name.length - 1) {
      final ext = name.substring(dot + 1);
      if (const [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'gif',
        'mp4',
        'mov',
        'm4v',
        'webm',
      ].contains(ext)) {
        return ext == 'jpeg' ? 'jpg' : ext;
      }
    }
    final mime = file.mimeType ?? '';
    if (mime.contains('png')) return 'png';
    if (mime.contains('webp')) return 'webp';
    if (mime.contains('gif')) return 'gif';
    if (mime.contains('quicktime')) return 'mov';
    if (mime.contains('webm')) return 'webm';
    if (mime.contains('mp4')) return 'mp4';
    return 'jpg';
  }

  String _contentType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'm4v':
        return 'video/x-m4v';
      case 'webm':
        return 'video/webm';
      default:
        return 'image/jpeg';
    }
  }
}
